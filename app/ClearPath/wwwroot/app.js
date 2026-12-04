const byId = id => document.getElementById(id);
let lastSearch = null;
let pinned = null;
let revealInitialized = false;
let revealBusy = false;

function showError(message) {
  byId("error").textContent = message;
  byId("error").hidden = false;
}

async function post(url, payload) {
  const response = await fetch(url, {
    method: "POST",
    headers: { "Content-Type": "application/json" },
    body: JSON.stringify(payload)
  });
  const result = await response.json();
  if (!response.ok) {
    const validation = result.errors ? Object.values(result.errors).flat().join(" ") : "";
    throw new Error([result.detail || result.title || "Request failed.", validation,
      result.traceId ? `Reference: ${result.traceId}` : ""].filter(Boolean).join("\n"));
  }
  return result;
}

function element(tag, className, text) {
  const node = document.createElement(tag);
  node.className = className;
  node.textContent = text;
  return node;
}

function renderCases(target, cases, { method = "hybrid", embeddingType = "FullCase" } = {}) {
  target.replaceChildren();
  target.scrollTop = 0;
  if (!cases.length) {
    const empty = element("div", "empty", "");
    empty.append(element("h3", "", "No matching cases returned."),
      element("p", "", "No matching records does not mean no relevant cases exist."));
    target.append(empty);
  }
  for (const [index, item] of cases.entries()) {
    const card = element("article", "case-card", "");
    const label = item.patientAge != null
      ? `RETRIEVED CASE ${index + 1} · DATABASE ID ${item.caseId}`
      : `CASE ${item.caseId} · HISTORICAL RECORD`;
    card.append(element("div", "case-top", label),
      element("h3", "", item.chiefComplaint));
    if (item.symptoms) card.append(element("p", "", item.symptoms));
    card.append(element("p", "recorded", `Recorded diagnosis: ${item.diagnosis}`));
    if (item.patientAge != null) {
      card.append(element("p", "", [item.patientAge + " years", item.gender, item.severity].filter(Boolean).join(" · ")));
      if (method === "hybrid") {
        const signals = element("div", "case-signals", "");
        signals.append(element("span", item.vectorDistance != null ? "signal present" : "signal", `Vector candidate: ${item.vectorDistance != null ? "yes" : "no"}`),
          element("span", item.keywordScore != null ? "signal present" : "signal", `Keyword candidate: ${item.keywordScore != null ? "yes" : "no"}`));
        card.append(signals);
      }
      const details = element("details", "", "");
      details.append(element("summary", "", "Source treatment and retrieval details"));
      if (item.treatmentPlan) details.append(element("p", "", `Recorded treatment: ${item.treatmentPlan}`));
      if (method === "semantic")
        details.append(element("p", "", `Cosine similarity (1 - distance): ${item.similarity ?? "not returned"}`));
      else
        details.append(
          element("p", "", `Vector distance: ${item.vectorDistance ?? "not in vector candidates"} | Keyword score: ${item.keywordScore ?? "not in keyword candidates"} | Hybrid score: ${item.hybridScore ?? "not returned"}`),
          element("p", "hint", "Candidate badges describe presence in each branch, not an AI explanation of relevance."));
      details.append(element("p", "hint", `Ranking signals, not confidence estimates. ${embeddingType === "SymptomsOnly" ? "SymptomsOnly embeddings cover complaint and symptoms." : "FullCase embeddings include historical diagnosis and treatment."}`));
      card.append(details);
    }
    target.append(card);
  }
}

function textSql(method) {
  const predicate = {
    like: "ChiefComplaint LIKE @Pattern OR Symptoms LIKE @Pattern",
    contains: "CONTAINS((ChiefComplaint, Symptoms), @Query)",
    freetext: "FREETEXT((ChiefComplaint, Symptoms), @Query)"
  }[method];
  return `SELECT CaseID, ChiefComplaint, Symptoms, Diagnosis\nFROM dbo.ClinicalCases\nWHERE ${predicate}\nORDER BY CaseID;\n\n-- @${method === "like" ? "Pattern = '%' + your input + '%'" : method === "contains" ? 'Query = your input enclosed in double quotes (phrase)' : "Query = your input"}`;
}

function updateSql() {
  byId("search-sql").textContent = textSql(byId("method").value);
}

function chapter(name) {
  for (const id of ["opening", "reveal", "closing"]) {
    byId(id).hidden = id !== name;
    byId(`${id}-tab`).classList.toggle("active", id === name);
    byId(`${id}-tab`).setAttribute("aria-pressed", String(id === name));
  }
  byId("error").hidden = true;
  byId("pinned").hidden = !pinned;
  if (pinned) byId("pinned").textContent = `This morning: "${pinned.query}" · ${pinned.method} · ${pinned.count} cases returned. The capstone uses a richer narrative and FullCase hybrid retrieval, not a controlled relevance benchmark.`;
  byId("reveal-pinned").hidden = !pinned;
  if (pinned) byId("reveal-pinned").textContent = `Pinned from the opening: "${pinned.query}" · ${pinned.method} · ${pinned.count} cases. Use the pinned search to carry the exact wording into this comparison.`;
  byId("use-pinned").disabled = !pinned || revealBusy;
  if (name === "reveal" && !revealInitialized) {
    if (pinned) usePinnedSearch();
    revealInitialized = true;
  }
}
byId("opening-tab").addEventListener("click", () => chapter("opening"));
byId("reveal-tab").addEventListener("click", () => chapter("reveal"));
byId("closing-tab").addEventListener("click", () => chapter("closing"));
byId("to-capstone").addEventListener("click", () => chapter("closing"));
byId("method").addEventListener("change", updateSql);
document.querySelectorAll(".scenario").forEach(button => button.addEventListener("click", () => {
  byId("query").value = button.dataset.query;
  document.querySelectorAll(".scenario").forEach(item => item.classList.toggle("selected", item === button));
}));
byId("query").addEventListener("input", () => {
  document.querySelectorAll(".scenario").forEach(item => item.classList.toggle("selected", item.dataset.query === byId("query").value));
});
byId("pin-button").addEventListener("click", () => {
  pinned = { ...lastSearch };
  byId("pin-status").textContent = `Pinned "${pinned.query}" with ${pinned.count} results for the reveal and closing.`;
});
byId("search-form").addEventListener("submit", async event => {
  event.preventDefault();
  byId("error").hidden = true;
  byId("search-button").disabled = true;
  byId("pin-button").disabled = true;
  lastSearch = null;
  byId("search-results").replaceChildren(element("div", "empty", "Searching SQL…"));
  byId("search-meta").textContent = "Running text search";
  const query = byId("query").value.trim();
  const method = byId("method").value;
  try {
    const result = await post("/api/search", { query, method });
    renderCases(byId("search-results"), result.cases);
    byId("search-meta").textContent = `${result.cases.length} cases · ${result.elapsedMs.toLocaleString()} ms end-to-end`;
    byId("search-sql").textContent = result.sql;
    lastSearch = { query, method, count: result.cases.length };
    byId("pin-button").disabled = false;
  } catch (error) {
    byId("search-results").replaceChildren(element("div", "empty", "Search did not complete. See the error below."));
    byId("search-meta").textContent = "Search failed";
    showError(error.message);
  } finally {
    byId("search-button").disabled = false;
  }
});
function updateRevealSql() {
  const embeddingType = byId("reveal-embedding").value;
  byId("baseline-sql").textContent = textSql(byId("reveal-baseline").value);
  byId("semantic-sql").textContent = `EXEC dbo.usp_FindSimilarClinicalCases\n    @CaseText = @Query,\n    @TopK = 5,\n    @EmbeddingType = @EmbeddingType;\n\n-- @EmbeddingType = ${embeddingType}\n-- One query embedding; approximate cosine search.`;
  byId("hybrid-sql").textContent = `EXEC dbo.usp_RRFSearchClinicalCases\n    @QueryText = @Query,\n    @KeywordSearch = @Keywords,\n    @TopN = 5,\n    @EmbeddingType = @EmbeddingType;\n\n-- @EmbeddingType = ${embeddingType}\n-- Lab defaults: vector 0.6, keyword 0.4, RRF K 60.\n-- Keyword columns: complaint, symptoms, diagnosis, treatment.`;
  byId("comparison-note").textContent = `${embeddingType === "SymptomsOnly" ? "SymptomsOnly keeps semantic content aligned with the opening's complaint/symptom fields." : "FullCase embeddings also include history, diagnosis, treatment, and outcome; the text baseline does not."} The unchanged Lab 6 keyword branch also searches Diagnosis and TreatmentPlan. This is a teaching comparison, not a controlled relevance or speed benchmark.`;
}

function resetComparison(methods = ["baseline", "semantic", "hybrid"]) {
  for (const method of methods) {
    byId(`${method}-results`).replaceChildren(element("div", "empty", "Inputs changed. Run this search to compare the current settings."));
    byId(`${method}-meta`).textContent = method === "baseline" ? "Ready to compare" : "Top 5 requested";
  }
  byId("error").hidden = true;
  updateRevealSql();
}

function usePinnedSearch() {
  if (!pinned || revealBusy) return;
  byId("reveal-query").value = pinned.query;
  byId("reveal-baseline").value = pinned.method;
  byId("reveal-keywords").value = pinned.query.includes('"') ? "" : `"${pinned.query}"`;
  resetComparison();
  if (pinned.query.includes('"'))
    showError("The pinned query contains double quotes. Enter an explicit, valid full-text expression in the hybrid keyword field before running hybrid search.");
}

byId("use-pinned").addEventListener("click", usePinnedSearch);
for (const id of ["reveal-query", "reveal-baseline", "reveal-embedding"])
  byId(id).addEventListener(id === "reveal-query" ? "input" : "change", () => resetComparison());
byId("reveal-keywords").addEventListener("input", () => resetComparison(["hybrid"]));

async function runComparison(method) {
  if (revealBusy || !byId("reveal-query").reportValidity() ||
      (method === "hybrid" && !byId("reveal-keywords").reportValidity())) return;
  revealBusy = true;
  const inputs = ["reveal-query", "reveal-baseline", "reveal-embedding", "reveal-keywords",
    "baseline-button", "semantic-button", "hybrid-button", "use-pinned"];
  inputs.forEach(id => { byId(id).disabled = true; });
  byId("error").hidden = true;
  const query = byId("reveal-query").value.trim();
  const embeddingType = byId("reveal-embedding").value;
  const baseline = byId("reveal-baseline").value;
  const keywords = byId("reveal-keywords").value.trim();
  byId(`${method}-meta`).textContent = "Running SQL";
  byId(`${method}-results`).replaceChildren(element("div", "empty",
    method === "baseline" ? "Searching the text fields…" : "Generating the query embedding and retrieving historical cases…"));
  try {
    const result = method === "baseline"
      ? await post("/api/search", { query, method: baseline })
      : await post("/api/retrieve", { query, method, embeddingType, keywords });
    renderCases(byId(`${method}-results`), result.cases, { method, embeddingType });
    byId(`${method}-meta`).textContent = `${result.cases.length} cases · ${result.elapsedMs.toLocaleString()} ms end-to-end`;
    byId(`${method}-sql`).textContent = result.sql +
      (method === "baseline" ? "" : `\n\n-- @EmbeddingType = ${embeddingType}`);
  } catch (error) {
    byId(`${method}-meta`).textContent = "Search failed";
    byId(`${method}-results`).replaceChildren(element("div", "empty", "Search did not complete. See the error below."));
    showError(error.message);
  } finally {
    revealBusy = false;
    inputs.forEach(id => { byId(id).disabled = id === "use-pinned" && !pinned; });
  }
}
for (const method of ["baseline", "semantic", "hybrid"])
  byId(`${method}-button`).addEventListener("click", () => runComparison(method));

byId("brief-form").addEventListener("submit", async event => {
  event.preventDefault();
  byId("error").hidden = true;
  byId("brief-button").disabled = true;
  byId("brief-meta").textContent = "Waiting for SQL + models";
  byId("brief-cases").replaceChildren(element("div", "empty", "Retrieval and generation are running. The procedure returns both result sets after the chat request completes."));
  byId("brief-summary").textContent = "Generating the review brief. This can take a few minutes. Please do not resubmit.";
  try {
    const result = await post("/api/brief", {
      description: byId("description").value.trim(),
      keywords: byId("keywords").value.trim()
    });
    renderCases(byId("brief-cases"), result.cases);
    byId("brief-summary").textContent = result.summary;
    byId("brief-summary").scrollTop = 0;
    byId("brief-meta").textContent = `${result.cases.length} cases · ${result.elapsedMs.toLocaleString()} ms end-to-end`;
  } catch (error) {
    byId("brief-meta").textContent = "Generation failed";
    byId("brief-cases").replaceChildren(element("div", "empty", "No successful capstone result is available."));
    byId("brief-summary").textContent = "No usable review brief was returned. Do not interpret this as successful generation.";
    showError(error.message);
  } finally {
    byId("brief-button").disabled = false;
  }
});
updateSql();
updateRevealSql();
