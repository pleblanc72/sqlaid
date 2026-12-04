using System.Data;
using System.Data.Common;
using System.Diagnostics;
using Microsoft.Data.SqlClient;

namespace ClearPath;

public sealed record SearchRequest(string Query, string Method);
public sealed record BriefRequest(string Description, string Keywords);
public sealed record RetrievalRequest(string Query, string Method, string EmbeddingType, string? Keywords = null);
public sealed record CaseRecord(int CaseId, string ChiefComplaint, string Diagnosis,
    string? Symptoms = null, int? PatientAge = null, string? Gender = null,
    string? Severity = null, string? TreatmentPlan = null,
    double? VectorDistance = null, int? KeywordScore = null, double? HybridScore = null,
    double? Similarity = null);
public sealed record SearchResponse(IReadOnlyList<CaseRecord> Cases, long ElapsedMs, string Sql);
public sealed record BriefResponse(IReadOnlyList<CaseRecord> Cases, string Summary, long ElapsedMs);
public sealed class SummaryUnavailableException() : Exception("The procedure returned an empty ClinicalSummary.");

public interface ICaseSearch
{
    Task<SearchResponse> SearchAsync(SearchRequest request, CancellationToken ct);
    Task<SearchResponse> RetrieveAsync(RetrievalRequest request, CancellationToken ct);
    Task<BriefResponse> BriefAsync(BriefRequest request, CancellationToken ct);
}

public static class SearchSql
{
    public static bool IsSupported(string? method) => method is "like" or "contains" or "freetext";

    public static string For(string method) => """
        SELECT CaseID, ChiefComplaint, Symptoms, Diagnosis
        FROM dbo.ClinicalCases
        WHERE
        """ + (method switch
        {
            "like" => " ChiefComplaint LIKE @Pattern OR Symptoms LIKE @Pattern",
            "contains" => " CONTAINS((ChiefComplaint, Symptoms), @Query)",
            "freetext" => " FREETEXT((ChiefComplaint, Symptoms), @Query)",
            _ => throw new ArgumentException("Unsupported search method.", nameof(method))
        }) + "\nORDER BY CaseID;";
}

public static class RetrievalSql
{
    public static bool IsSupported(string? method) => method is "semantic" or "hybrid";
    public static bool IsEmbeddingType(string? type) => type is "SymptomsOnly" or "FullCase";
    public static string For(string method) => method switch
    {
        "semantic" => """
            EXEC dbo.usp_FindSimilarClinicalCases
                @CaseText = @Query,
                @TopK = 5,
                @EmbeddingType = @EmbeddingType;
            """,
        "hybrid" => """
            EXEC dbo.usp_RRFSearchClinicalCases
                @QueryText = @Query,
                @KeywordSearch = @Keywords,
                @TopN = 5,
                @EmbeddingType = @EmbeddingType;
            -- Lab defaults: vector weight 0.6, keyword weight 0.4, RRF K 60.
            """,
        _ => throw new ArgumentException("Unsupported retrieval method.", nameof(method))
    };
}

public sealed class SqlCaseSearch(IConfiguration configuration) : ICaseSearch
{
    private SqlConnection CreateConnection() => new(configuration.GetConnectionString("ClearPath")
        ?? throw new InvalidOperationException("ConnectionStrings:ClearPath is required."));

    public async Task<SearchResponse> SearchAsync(SearchRequest request, CancellationToken ct)
    {
        var watch = Stopwatch.StartNew();
        await using var connection = CreateConnection();
        await connection.OpenAsync(ct);
        await using var command = new SqlCommand(SearchSql.For(request.Method), connection) { CommandTimeout = 60 };
        if (request.Method == "like")
            command.Parameters.Add("@Pattern", SqlDbType.NVarChar, 4002).Value = $"%{request.Query}%";
        else
            command.Parameters.Add("@Query", SqlDbType.NVarChar, 4000).Value =
                request.Method == "contains" ? $"\"{request.Query}\"" : request.Query;
        await using var reader = await command.ExecuteReaderAsync(ct);
        var cases = new List<CaseRecord>();
        while (await reader.ReadAsync(ct))
            cases.Add(new(reader.GetInt32(0), reader.GetString(1), reader.GetString(3), reader.GetString(2)));
        return new(cases, watch.ElapsedMilliseconds, command.CommandText);
    }

    public async Task<SearchResponse> RetrieveAsync(RetrievalRequest request, CancellationToken ct)
    {
        var watch = Stopwatch.StartNew();
        await using var connection = CreateConnection();
        await connection.OpenAsync(ct);
        await using var command = CreateRetrievalCommand(request);
        command.Connection = connection;
        await using var reader = await command.ExecuteReaderAsync(ct);
        var cases = await ReadRetrievedCasesAsync(reader, request.Method, ct);
        return new(cases, watch.ElapsedMilliseconds, RetrievalSql.For(request.Method));
    }

    public static SqlCommand CreateRetrievalCommand(RetrievalRequest request)
    {
        if (!RetrievalSql.IsSupported(request.Method) || !RetrievalSql.IsEmbeddingType(request.EmbeddingType))
            throw new ArgumentException("Unsupported retrieval method or embedding type.", nameof(request));
        var semantic = request.Method == "semantic";
        var command = new SqlCommand(semantic ? "dbo.usp_FindSimilarClinicalCases" : "dbo.usp_RRFSearchClinicalCases")
        {
            CommandType = CommandType.StoredProcedure,
            CommandTimeout = 120
        };
        command.Parameters.Add(semantic ? "@CaseText" : "@QueryText", SqlDbType.NVarChar, 4000).Value = request.Query;
        command.Parameters.Add(semantic ? "@TopK" : "@TopN", SqlDbType.Int).Value = 5;
        command.Parameters.Add("@EmbeddingType", SqlDbType.NVarChar, 50).Value = request.EmbeddingType;
        if (!semantic)
            command.Parameters.Add("@KeywordSearch", SqlDbType.NVarChar, 4000).Value = request.Keywords;
        return command;
    }

    public async Task<BriefResponse> BriefAsync(BriefRequest request, CancellationToken ct)
    {
        var watch = Stopwatch.StartNew();
        await using var connection = CreateConnection();
        await connection.OpenAsync(ct);
        await using var command = new SqlCommand("dbo.usp_ClearPath_RAG_Search", connection)
        {
            CommandType = CommandType.StoredProcedure,
            CommandTimeout = 300
        };
        command.Parameters.Add("@PatientDescription", SqlDbType.NVarChar, 4000).Value = request.Description;
        command.Parameters.Add("@KeywordSearch", SqlDbType.NVarChar, 4000).Value = request.Keywords;
        command.Parameters.Add("@TopN", SqlDbType.Int).Value = 5;
        await using var reader = await command.ExecuteReaderAsync(ct);
        var result = await ReadBriefAsync(reader, ct);
        return new(result.Cases, result.Summary, watch.ElapsedMilliseconds);
    }

    public static async Task<BriefResponse> ReadBriefAsync(DbDataReader reader, CancellationToken ct)
    {
        var cases = await ReadRetrievedCasesAsync(reader, "hybrid", ct);
        if (!await reader.NextResultAsync(ct) || !await reader.ReadAsync(ct))
            throw new SummaryUnavailableException();
        var summary = Text(reader, "ClinicalSummary");
        if (string.IsNullOrWhiteSpace(summary))
            throw new SummaryUnavailableException();
        return new(cases, summary, 0);
    }

    public static async Task<IReadOnlyList<CaseRecord>> ReadRetrievedCasesAsync(
        DbDataReader reader, string method, CancellationToken ct)
    {
        if (!RetrievalSql.IsSupported(method))
            throw new ArgumentException("Unsupported retrieval method.", nameof(method));
        var semantic = method == "semantic";
        var cases = new List<CaseRecord>();
        while (await reader.ReadAsync(ct))
        {
            cases.Add(new(
                reader.GetInt32(reader.GetOrdinal("CaseID")),
                reader.GetString(reader.GetOrdinal("ChiefComplaint")),
                reader.GetString(reader.GetOrdinal("Diagnosis")),
                PatientAge: reader.GetInt32(reader.GetOrdinal("PatientAge")),
                Gender: Text(reader, "Gender"),
                Severity: Text(reader, "Severity"),
                TreatmentPlan: Text(reader, "TreatmentPlan"),
                VectorDistance: semantic ? null : Number(reader, "VectorDistance"),
                KeywordScore: semantic || reader.IsDBNull(reader.GetOrdinal("KeywordScore")) ? null : reader.GetInt32(reader.GetOrdinal("KeywordScore")),
                HybridScore: semantic ? null : Number(reader, "HybridScore"),
                Similarity: semantic ? Number(reader, "Similarity") : null));
        }
        return cases;
    }

    private static string? Text(DbDataReader reader, string name) =>
        reader.IsDBNull(reader.GetOrdinal(name)) ? null : reader.GetString(reader.GetOrdinal(name));
    private static double? Number(DbDataReader reader, string name) =>
        reader.IsDBNull(reader.GetOrdinal(name)) ? null : reader.GetDouble(reader.GetOrdinal(name));
}
