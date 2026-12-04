using System.Data;
using System.Net;
using System.Net.Http.Json;
using ClearPath;
using Microsoft.AspNetCore.Hosting;
using Microsoft.AspNetCore.Mvc.Testing;
using Microsoft.Extensions.DependencyInjection;
using Microsoft.Extensions.DependencyInjection.Extensions;
using Xunit;

namespace ClearPath.Tests;

public sealed class AppTests
{
    [Theory]
    [InlineData("", "like")]
    [InlineData("heart attack", "vector")]
    [InlineData("heart \"attack\"", "contains")]
    [InlineData(null, "like")]
    public async Task InvalidSearchIsRejectedBeforeDatabaseAccess(string? query, string method)
    {
        using var factory = Factory();
        using var client = factory.CreateClient();
        var response = await client.PostAsJsonAsync("/api/search", new { query, method });
        Assert.Equal(HttpStatusCode.BadRequest, response.StatusCode);
    }

    [Theory]
    [InlineData("like")]
    [InlineData("contains")]
    [InlineData("freetext")]
    public async Task OpeningReturnsCasesAndParameterizedSql(string method)
    {
        using var factory = Factory();
        using var client = factory.CreateClient();
        var response = await client.PostAsJsonAsync("/api/search", new SearchRequest("heart attack", method));
        response.EnsureSuccessStatusCode();
        var result = await response.Content.ReadFromJsonAsync<SearchResponse>();
        Assert.NotNull(result);
        Assert.Single(result.Cases);
        Assert.DoesNotContain("heart attack", result.Sql);
        Assert.Contains(method == "like" ? "@Pattern" : "@Query", result.Sql);
        Assert.Equal("no-store", response.Headers.CacheControl?.ToString());
    }

    [Theory]
    [InlineData("", "semantic", "SymptomsOnly", null)]
    [InlineData(null, "semantic", "SymptomsOnly", null)]
    [InlineData("heart attack", "vector", "SymptomsOnly", null)]
    [InlineData("heart attack", "semantic", "Unknown", null)]
    [InlineData("heart attack", "hybrid", "SymptomsOnly", null)]
    [InlineData("heart attack", "hybrid", "SymptomsOnly", " ")]
    public async Task InvalidRetrievalIsRejectedBeforeDatabaseAccess(
        string? query, string method, string embeddingType, string? keywords)
    {
        using var factory = Factory();
        using var client = factory.CreateClient();
        var response = await client.PostAsJsonAsync("/api/retrieve", new { query, method, embeddingType, keywords });
        Assert.Equal(HttpStatusCode.BadRequest, response.StatusCode);
    }

    [Fact]
    public async Task OversizedRetrievalInputsAreRejected()
    {
        using var factory = Factory();
        using var client = factory.CreateClient();
        var response = await client.PostAsJsonAsync("/api/retrieve",
            new RetrievalRequest(new string('x', 4001), "semantic", "SymptomsOnly"));
        Assert.Equal(HttpStatusCode.BadRequest, response.StatusCode);
        response = await client.PostAsJsonAsync("/api/retrieve",
            new RetrievalRequest("heart attack", "hybrid", "SymptomsOnly", new string('x', 4001)));
        Assert.Equal(HttpStatusCode.BadRequest, response.StatusCode);
    }

    [Theory]
    [InlineData("semantic", "SymptomsOnly")]
    [InlineData("semantic", "FullCase")]
    [InlineData("hybrid", "SymptomsOnly")]
    [InlineData("hybrid", "FullCase")]
    public async Task RetrievalReturnsCasesWithoutGeneratingSummary(string method, string embeddingType)
    {
        using var factory = Factory();
        using var client = factory.CreateClient();
        var response = await client.PostAsJsonAsync("/api/retrieve",
            new RetrievalRequest("heart attack", method, embeddingType, "\"heart attack\""));
        response.EnsureSuccessStatusCode();
        var result = await response.Content.ReadFromJsonAsync<SearchResponse>();
        Assert.NotNull(result);
        Assert.Single(result.Cases);
        Assert.Contains(method == "semantic" ? "usp_FindSimilarClinicalCases" : "usp_RRFSearchClinicalCases", result.Sql);
        Assert.DoesNotContain("heart attack", result.Sql);
    }

    [Theory]
    [InlineData("semantic")]
    [InlineData("hybrid")]
    public void RetrievalCommandsReuseLabProceduresWithTypedParameters(string method)
    {
        const string query = "heart attack'; DROP TABLE anything;--";
        using var command = SqlCaseSearch.CreateRetrievalCommand(
            new RetrievalRequest(query, method, "SymptomsOnly", "\"chest pain\""));
        var semantic = method == "semantic";
        Assert.Equal(CommandType.StoredProcedure, command.CommandType);
        Assert.Equal(semantic ? "dbo.usp_FindSimilarClinicalCases" : "dbo.usp_RRFSearchClinicalCases", command.CommandText);
        Assert.Equal(query, command.Parameters[semantic ? "@CaseText" : "@QueryText"].Value);
        Assert.Equal(SqlDbType.NVarChar, command.Parameters[semantic ? "@CaseText" : "@QueryText"].SqlDbType);
        Assert.Equal(4000, command.Parameters[semantic ? "@CaseText" : "@QueryText"].Size);
        Assert.Equal(5, command.Parameters[semantic ? "@TopK" : "@TopN"].Value);
        Assert.Equal("SymptomsOnly", command.Parameters["@EmbeddingType"].Value);
        Assert.DoesNotContain(query, command.CommandText);
        Assert.False(command.Parameters.Contains("@VectorWeight"));
        Assert.False(command.Parameters.Contains("@KeywordWeight"));
        if (!semantic) Assert.Equal("\"chest pain\"", command.Parameters["@KeywordSearch"].Value);
    }

    [Fact]
    public async Task SemanticReaderUsesSimilarityColumnNotHybridColumns()
    {
        using var data = BriefData("Unused");
        var table = data.Tables[0];
        foreach (var name in new[] { "VectorDistance", "KeywordScore", "HybridScore" })
            table.Columns.Remove(name);
        table.Columns.Add("Similarity", typeof(double));
        table.Rows[0]["Similarity"] = 0.72;
        using var reader = table.CreateDataReader();
        var cases = await SqlCaseSearch.ReadRetrievedCasesAsync(reader, "semantic", default);
        var item = Assert.Single(cases);
        Assert.Equal(0.72, item.Similarity);
        Assert.Null(item.VectorDistance);
        Assert.Null(item.KeywordScore);
        Assert.Null(item.HybridScore);
    }

    [Theory]
    [InlineData(true, false)]
    [InlineData(false, true)]
    [InlineData(true, true)]
    public async Task HybridReaderPreservesCandidatePresenceIncludingZeroScores(bool vector, bool keyword)
    {
        using var data = BriefData("Unused");
        data.Tables[0].Rows[0]["VectorDistance"] = vector ? 0.0 : DBNull.Value;
        data.Tables[0].Rows[0]["KeywordScore"] = keyword ? 0 : DBNull.Value;
        using var reader = data.Tables[0].CreateDataReader();
        var cases = await SqlCaseSearch.ReadRetrievedCasesAsync(reader, "hybrid", default);
        var item = Assert.Single(cases);
        Assert.Equal(vector, item.VectorDistance.HasValue);
        Assert.Equal(keyword, item.KeywordScore.HasValue);
        Assert.Null(item.Similarity);
    }

    [Fact]
    public async Task CapstoneReturnsBothCasesAndSummary()
    {
        using var factory = Factory();
        using var client = factory.CreateClient();
        var response = await client.PostAsJsonAsync("/api/brief", new BriefRequest("Workshop case", "\"chest pain\""));
        response.EnsureSuccessStatusCode();
        var result = await response.Content.ReadFromJsonAsync<BriefResponse>();
        Assert.NotNull(result);
        Assert.Single(result.Cases);
        Assert.Equal("Test fixture: review required.", result.Summary);
    }

    [Fact]
    public async Task MissingSummaryIsAnExplicitFailure()
    {
        using var factory = Factory(failSummary: true);
        using var client = factory.CreateClient();
        var response = await client.PostAsJsonAsync("/api/brief", new BriefRequest("Workshop case", "\"chest pain\""));
        Assert.Equal(HttpStatusCode.BadGateway, response.StatusCode);
        Assert.Contains("no usable summary", await response.Content.ReadAsStringAsync());
    }

    [Fact]
    public async Task InvalidBriefIsRejectedBeforeDatabaseAccess()
    {
        using var factory = Factory();
        using var client = factory.CreateClient();
        var response = await client.PostAsJsonAsync("/api/brief", new BriefRequest(" ", "\"chest pain\""));
        Assert.Equal(HttpStatusCode.BadRequest, response.StatusCode);
        response = await client.PostAsJsonAsync("/api/brief", new BriefRequest(new string('x', 4001), "pain"));
        Assert.Equal(HttpStatusCode.BadRequest, response.StatusCode);
    }

    [Fact]
    public async Task CrossOriginPostsAreRejected()
    {
        using var factory = Factory();
        using var client = factory.CreateClient();
        client.DefaultRequestHeaders.Add("Origin", "https://unrelated.example");
        var response = await client.PostAsJsonAsync("/api/brief", new BriefRequest("case", "pain"));
        Assert.Equal(HttpStatusCode.Forbidden, response.StatusCode);
    }

    [Fact]
    public async Task HealthDoesNotClaimDatabaseConnectivity()
    {
        using var factory = Factory();
        using var client = factory.CreateClient();
        var response = await client.GetStringAsync("/api/health");
        Assert.Contains("\"databaseChecked\":false", response);
    }

    [Fact]
    public async Task ReaderConsumesRealTwoResultSetShapeAndNullableScores()
    {
        using var data = BriefData("Review the source cases. Physician review required.");
        using var reader = data.CreateDataReader();
        var result = await SqlCaseSearch.ReadBriefAsync(reader, default);
        var item = Assert.Single(result.Cases);
        Assert.Equal(42, item.CaseId);
        Assert.Null(item.VectorDistance);
        Assert.Null(item.KeywordScore);
        Assert.Equal(0.01, item.HybridScore);
        Assert.Contains("Physician review", result.Summary);
    }

    [Theory]
    [InlineData(null)]
    [InlineData("")]
    [InlineData("   ")]
    public async Task ReaderRejectsNullOrEmptySummary(string? summary)
    {
        using var data = BriefData(summary);
        using var reader = data.CreateDataReader();
        await Assert.ThrowsAsync<SummaryUnavailableException>(() => SqlCaseSearch.ReadBriefAsync(reader, default));
    }

    [Fact]
    public async Task ReaderRejectsMissingSecondResultSet()
    {
        using var data = BriefData("Unused");
        data.Tables.RemoveAt(1);
        using var reader = data.CreateDataReader();
        await Assert.ThrowsAsync<SummaryUnavailableException>(() => SqlCaseSearch.ReadBriefAsync(reader, default));
    }

    private static DataSet BriefData(string? summary)
    {
        var data = new DataSet();
        var cases = new DataTable();
        foreach (var (name, type) in new (string, Type)[] {
            ("CaseID", typeof(int)), ("PatientAge", typeof(int)), ("Gender", typeof(string)),
            ("ChiefComplaint", typeof(string)), ("Diagnosis", typeof(string)), ("Severity", typeof(string)),
            ("TreatmentPlan", typeof(string)), ("VectorDistance", typeof(double)),
            ("KeywordScore", typeof(int)), ("HybridScore", typeof(double)) })
            cases.Columns.Add(name, type);
        cases.Rows.Add(42, 58, "Male", "Chest pain", "Recorded diagnosis", "High",
            "Historical treatment", DBNull.Value, DBNull.Value, 0.01);
        var summaries = new DataTable();
        summaries.Columns.Add("ClinicalSummary", typeof(string));
        summaries.Rows.Add(summary is null ? DBNull.Value : summary);
        data.Tables.Add(cases);
        data.Tables.Add(summaries);
        return data;
    }

    private static WebApplicationFactory<Program> Factory(bool failSummary = false) =>
        new WebApplicationFactory<Program>().WithWebHostBuilder(builder =>
            builder.ConfigureServices(services =>
            {
                services.RemoveAll<ICaseSearch>();
                services.AddSingleton<ICaseSearch>(new FixtureSearch(failSummary));
            }));

    private sealed class FixtureSearch(bool failSummary) : ICaseSearch
    {
        private static readonly CaseRecord Case = new(42, "Chest pain", "Historical diagnosis");
        public Task<SearchResponse> SearchAsync(SearchRequest request, CancellationToken ct) =>
            Task.FromResult(new SearchResponse([Case], 12, SearchSql.For(request.Method)));
        public Task<SearchResponse> RetrieveAsync(RetrievalRequest request, CancellationToken ct) =>
            Task.FromResult(new SearchResponse([Case], 15, RetrievalSql.For(request.Method)));
        public Task<BriefResponse> BriefAsync(BriefRequest request, CancellationToken ct) =>
            failSummary ? Task.FromException<BriefResponse>(new SummaryUnavailableException()) :
            Task.FromResult(new BriefResponse([Case], "Test fixture: review required.", 30));
    }
}
