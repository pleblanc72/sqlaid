using System.Diagnostics;
using ClearPath;
using Microsoft.Data.SqlClient;

var builder = WebApplication.CreateBuilder(args);
builder.Services.AddProblemDetails();
builder.Services.AddScoped<ICaseSearch, SqlCaseSearch>();
var app = builder.Build();

app.UseExceptionHandler(error => error.Run(async context =>
{
    var exception = context.Features.Get<Microsoft.AspNetCore.Diagnostics.IExceptionHandlerFeature>()?.Error;
    var traceId = Activity.Current?.Id ?? context.TraceIdentifier;
    app.Logger.LogError(exception, "ClearPath request failed. Trace {TraceId}", traceId);
    var detail = exception switch
    {
        SummaryUnavailableException => "SQL returned cases but no usable summary. Check the chat deployment and the Lab 7 NULL-summary troubleshooting guide. Do not treat this as a successful generation.",
        SqlException { Number: 40615 } => "Azure SQL blocked this client's IP address. Ask the lab administrator to approve network access for this presenter machine; no firewall changes are made by the app.",
        SqlException => "The SQL operation failed. Check database access, full-text readiness, and the prerequisites for the selected lab. See the local server log for details.",
        _ => "The operation could not complete. See the local server log for details."
    };
    await Results.Problem(statusCode: 502, title: "ClearPath could not complete this request",
        detail: detail, extensions: new Dictionary<string, object?> { ["traceId"] = traceId }).ExecuteAsync(context);
}));
app.Use(async (context, next) =>
{
    context.Response.Headers.CacheControl = "no-store";
    context.Response.Headers.XContentTypeOptions = "nosniff";
    context.Response.Headers.ContentSecurityPolicy = "default-src 'self'; script-src 'self'; style-src 'self'; img-src 'self'; frame-ancestors 'none'; base-uri 'none'; form-action 'self'";
    if (HttpMethods.IsPost(context.Request.Method) &&
        (!context.Request.HasJsonContentType() ||
         (context.Request.Headers.Origin.Count > 0 &&
          context.Request.Headers.Origin.ToString() != $"{context.Request.Scheme}://{context.Request.Host}")))
    {
        context.Response.StatusCode = StatusCodes.Status403Forbidden;
        return;
    }
    await next(context);
});
app.UseDefaultFiles();
app.UseStaticFiles();
app.MapGet("/api/health", () => Results.Ok(new { status = "running", mode = "Live SQL", databaseChecked = false }));
app.MapPost("/api/search", async (SearchRequest request, ICaseSearch search, CancellationToken ct) =>
{
    if (string.IsNullOrWhiteSpace(request.Query) || request.Query.Length > 4000 ||
        !SearchSql.IsSupported(request.Method))
        return Results.ValidationProblem(new Dictionary<string, string[]> {
            ["search"] = ["Enter 1-4000 characters and select like, contains, or freetext."] });
    if (request.Method == "contains" && request.Query.Contains('"'))
        return Results.ValidationProblem(new Dictionary<string, string[]> {
            ["query"] = ["Enter a phrase without double quotes. This search adds the phrase quotes for you."] });
    return Results.Ok(await search.SearchAsync(request, ct));
});
app.MapPost("/api/retrieve", async (RetrievalRequest request, ICaseSearch search, CancellationToken ct) =>
{
    if (string.IsNullOrWhiteSpace(request.Query) || request.Query.Length > 4000 ||
        !RetrievalSql.IsSupported(request.Method) || !RetrievalSql.IsEmbeddingType(request.EmbeddingType))
        return Results.ValidationProblem(new Dictionary<string, string[]> {
            ["retrieval"] = ["Enter 1-4000 characters, select semantic or hybrid, and choose SymptomsOnly or FullCase embeddings."] });
    if (request.Method == "hybrid" &&
        (string.IsNullOrWhiteSpace(request.Keywords) || request.Keywords.Length > 4000))
        return Results.ValidationProblem(new Dictionary<string, string[]> {
            ["keywords"] = ["Hybrid search requires a full-text keyword expression of 1-4000 characters."] });
    return Results.Ok(await search.RetrieveAsync(request, ct));
});
app.MapPost("/api/brief", async (BriefRequest request, ICaseSearch search, CancellationToken ct) =>
{
    if (string.IsNullOrWhiteSpace(request.Description) || request.Description.Length > 4000 ||
        string.IsNullOrWhiteSpace(request.Keywords) || request.Keywords.Length > 4000)
        return Results.ValidationProblem(new Dictionary<string, string[]> {
            ["brief"] = ["Description and full-text keyword expression must each contain 1-4000 characters."] });
    return Results.Ok(await search.BriefAsync(request, ct));
});
app.Run();

public partial class Program;
