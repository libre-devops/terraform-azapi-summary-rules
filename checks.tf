# Advisory: a summary rule whose query never aggregates usually re-ingests raw rows one-to-one,
# doubling ingestion cost for nothing. Warn, never fail: projection-only privacy rules are a
# legitimate documented use.
check "queries_aggregate" {
  assert {
    condition     = alltrue([for k, r in var.summary_rules : strcontains(r.query, "summarize")])
    error_message = "These rules do not visibly aggregate (no summarize operator); a one-to-one re-ingest doubles cost (advisory): ${join(", ", [for k, r in var.summary_rules : k if !strcontains(r.query, "summarize")])}"
  }
}
