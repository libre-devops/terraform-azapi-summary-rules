# One summary rule per map entry, a child of the workspace. Azure Monitor creates (or extends) the
# destination table from the query's result schema, so the rule is the only resource needed; the
# ingested results always land on the Analytics plan regardless of the source table's plan.
resource "azapi_resource" "summary_rules" {
  for_each = var.summary_rules

  type      = "Microsoft.OperationalInsights/workspaces/summaryLogs@${var.api_version}"
  name      = each.key
  parent_id = var.workspace_id

  retry = var.retry_error_message_regex == null ? null : { error_message_regex = var.retry_error_message_regex }

  body = {
    properties = merge(
      {
        displayName = coalesce(each.value.display_name, each.key)
        ruleType    = "User"
        ruleDefinition = merge(
          {
            query            = each.value.query
            binSize          = each.value.bin_size
            destinationTable = each.value.destination_table
            timeSelector     = each.value.time_selector
          },
          each.value.bin_delay != null ? { binDelay = each.value.bin_delay } : {},
          each.value.bin_start_time != null ? { binStartTime = each.value.bin_start_time } : {},
        )
      },
      each.value.description != null ? { description = each.value.description } : {},
    )
  }
}
