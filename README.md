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

<!-- BEGIN_TF_DOCS -->
## Requirements

| Name | Version |
| ---- | ------- |
| <a name="requirement_terraform"></a> [terraform](#requirement\_terraform) | >= 1.17.0, < 2.0.0 |
| <a name="requirement_azapi"></a> [azapi](#requirement\_azapi) | >= 2.0.0, < 3.0.0 |
| <a name="requirement_azurerm"></a> [azurerm](#requirement\_azurerm) | >= 5.0.0, < 6.0.0 |

## Providers

| Name | Version |
| ---- | ------- |
| <a name="provider_azapi"></a> [azapi](#provider\_azapi) | >= 2.0.0, < 3.0.0 |

## Modules

No modules.

## Resources

| Name | Type |
| ---- | ---- |
| [azapi_resource.summary_rules](https://registry.terraform.io/providers/Azure/azapi/latest/docs/resources/resource) | resource |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| <a name="input_api_version"></a> [api\_version](#input\_api\_version) | API version for Microsoft.OperationalInsights/workspaces/summaryLogs. 2025-07-01 is the first stable version; variablised so consumers are never pinned to this module's release cadence. | `string` | `"2025-07-01"` | no |
| <a name="input_retry_error_message_regex"></a> [retry\_error\_message\_regex](#input\_retry\_error\_message\_regex) | Regular expressions azapi retries on when a summary rule call fails. The default covers the<br/>freshly created workspace propagation race, where the workspace PUT has returned but the summary<br/>rules provider still 404s it moments later (caught live: "The workspace could not be found" on a<br/>rule created seconds after its workspace), plus transient service noise. azapi retries matching<br/>errors with backoff until the operation timeout. Set null to disable retries. | `list(string)` | <pre>[<br/>  "(?i)workspace could not be found",<br/>  "(?i)too many requests",<br/>  "(?i)service unavailable",<br/>  "(?i)internal server error"<br/>]</pre> | no |
| <a name="input_summary_rules"></a> [summary\_rules](#input\_summary\_rules) | Summary rules keyed by rule name, all created on the parent workspace. Each rule batch-aggregates a<br/>KQL query every bin\_size minutes and re-ingests the results into destination\_table (auto-created by<br/>Azure Monitor from the query's schema, always on the Analytics plan; columns are appended when the<br/>table already exists). A workspace allows up to 100 active rules, and rules process the recent past<br/>only (no historical range beyond 24 hours).<br/><br/>- query (required): the aggregation KQL. Analytics-plan sources support all operators bar a small<br/>  documented set; Basic/Auxiliary sources are single-table with lookup joins only.<br/>- bin\_size (required): the scheduled window in minutes: 20, 30, 60, 120, 180, 360, 720, or 1440.<br/>- destination\_table (required): the custom results table, must end \_CL.<br/>- bin\_delay (optional): minimum seconds to wait before processing a bin (ingestion-latency slack).<br/>- bin\_start\_time (optional): UTC time the first execution starts, yyyy-MM-ddTHH:mm format.<br/>- time\_selector (optional): the bin time cursor; the API currently accepts only TimeGenerated.<br/>- display\_name / description (optional): portal metadata; display\_name defaults to the rule name. | <pre>map(object({<br/>    query             = string<br/>    bin_size          = number<br/>    destination_table = string<br/>    bin_delay         = optional(number)<br/>    bin_start_time    = optional(string)<br/>    time_selector     = optional(string, "TimeGenerated")<br/>    display_name      = optional(string)<br/>    description       = optional(string)<br/>  }))</pre> | `{}` | no |
| <a name="input_workspace_id"></a> [workspace\_id](#input\_workspace\_id) | Resource id of the parent Log Analytics workspace (the azapi parent), per the pass-ids principle. | `string` | n/a | yes |

## Outputs

| Name | Description |
| ---- | ----------- |
| <a name="output_destination_tables"></a> [destination\_tables](#output\_destination\_tables) | Map of rule name to its destination custom table name (auto-created by Azure Monitor). |
| <a name="output_ids"></a> [ids](#output\_ids) | Map of rule name to summary rule resource id. |
| <a name="output_ids_zipmap"></a> [ids\_zipmap](#output\_ids\_zipmap) | Map of rule name to {name, id} for easy composition. |
<!-- END_TF_DOCS -->
