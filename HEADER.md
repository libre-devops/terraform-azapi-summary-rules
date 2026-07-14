<!--
  Keep the title and badges OUTSIDE the centered <div>: the Terraform Registry's markdown renderer
  does not parse markdown inside an HTML block, so a # heading or [![badge]] in the div renders as
  literal text on the registry. Only the logo (HTML) goes in the div.
-->
<div align="center">
  <a href="https://libredevops.org">
    <picture>
      <source media="(prefers-color-scheme: dark)" srcset="https://libredevops.org/assets/libre-devops-white.png">
      <img alt="Libre DevOps" src="https://libredevops.org/assets/libre-devops-black.png" width="300">
    </picture>
  </a>
</div>

# Terraform AzAPI Summary Rules

Log Analytics **summary rules** (`Microsoft.OperationalInsights/workspaces/summaryLogs`,
2025-07-01 stable) as code, via the [Azure/azapi](https://registry.terraform.io/providers/Azure/azapi/latest)
provider, because no native azurerm resource exists for them. A summary rule batch-aggregates a KQL
query inside the workspace on a fixed cadence and re-ingests the results into a custom Analytics
table: the aggregate-cheap, query-the-aggregate pattern that keeps verbose sources (or whole Basic
plan tables) out of your dashboards' hot path.

[![CI](https://github.com/libre-devops/terraform-azapi-summary-rules/actions/workflows/ci.yml/badge.svg)](https://github.com/libre-devops/terraform-azapi-summary-rules/actions/workflows/ci.yml)
[![Release](https://img.shields.io/github/v/release/libre-devops/terraform-azapi-summary-rules?sort=semver&label=release)](https://github.com/libre-devops/terraform-azapi-summary-rules/releases/latest)
[![Terraform Registry](https://img.shields.io/badge/registry-libre--devops-7B42BC?logo=terraform&logoColor=white)](https://registry.terraform.io/namespaces/libre-devops)
[![License](https://img.shields.io/github/license/libre-devops/terraform-azapi-summary-rules)](./LICENSE)

---

## What the module adds over the bare resource

The full 2025-07-01 surface as a typed map (rules keyed by name on one workspace, passed by
workspace id per the estate's pass-ids principle), with the service's constraints enforced at plan:
`bin_size` against the API's allowed windows (20, 30, 60, 120, 180, 360, 720, 1440 minutes),
`destination_table` must be a `_CL` custom table, `time_selector` locked to the API's single
accepted value, the 100-rules-per-workspace cap, and non-negative `bin_delay`. Unset optionals are
dropped from the body, never sent as null. An advisory check warns when a query never aggregates
(a one-to-one re-ingest doubles cost; projection-only privacy rules stay legitimate). The API
version is a variable, so consumers are never pinned to this module's release cadence.

## Operational notes (from the product docs, worth knowing before you deploy)

- Azure Monitor **creates the destination table** from the query's result schema (and appends
  columns when it already exists); the results always land on the **Analytics** plan.
- Rules process the recent past only, up to 24 hours; there is no historical backfill.
- Summary rules themselves are free: you pay the query (data scan on Basic/Auxiliary sources) and
  the ingestion of the aggregated results.
- Workspace transformations on the destination table are not supported.
