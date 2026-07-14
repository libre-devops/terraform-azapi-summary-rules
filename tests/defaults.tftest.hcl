# Plan-time tests with mocked providers: no cloud, no credentials. They pin the body shape the API
# expects (2025-07-01), the null-dropping merges, and every input validation.

mock_provider "azapi" {}

variables {
  workspace_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-t/providers/Microsoft.OperationalInsights/workspaces/log-t"
}

run "builds_the_api_body" {
  command = plan

  variables {
    summary_rules = {
      "full" = {
        display_name      = "Full rule"
        description       = "desc"
        query             = "Usage | summarize G = sum(Quantity) by bin(TimeGenerated, 1h)"
        bin_size          = 60
        destination_table = "UsageHourly_CL"
        bin_delay         = 600
        bin_start_time    = "2026-07-15T00:00"
      }
      "lean" = {
        query             = "Heartbeat | summarize c = count() by bin(TimeGenerated, 1h)"
        bin_size          = 1440
        destination_table = "Lean_CL"
      }
    }
  }

  assert {
    condition     = azapi_resource.summary_rules["full"].type == "Microsoft.OperationalInsights/workspaces/summaryLogs@2025-07-01"
    error_message = "The type carries the variablised api version."
  }

  assert {
    condition     = azapi_resource.summary_rules["full"].body.properties.ruleDefinition.binSize == 60 && azapi_resource.summary_rules["full"].body.properties.ruleDefinition.binDelay == 600
    error_message = "The full rule carries its scheduling surface."
  }

  assert {
    condition     = azapi_resource.summary_rules["full"].body.properties.description == "desc" && azapi_resource.summary_rules["full"].body.properties.displayName == "Full rule"
    error_message = "Metadata lands under properties."
  }

  assert {
    condition     = !contains(keys(azapi_resource.summary_rules["lean"].body.properties.ruleDefinition), "binDelay") && !contains(keys(azapi_resource.summary_rules["lean"].body.properties), "description")
    error_message = "Unset optionals are dropped from the body, never sent as null."
  }

  assert {
    condition     = azapi_resource.summary_rules["lean"].body.properties.displayName == "lean" && azapi_resource.summary_rules["lean"].body.properties.ruleType == "User"
    error_message = "displayName defaults to the rule name and ruleType is always User."
  }

  assert {
    condition     = output.destination_tables["full"] == "UsageHourly_CL"
    error_message = "destination_tables maps rule to table."
  }
}

run "bin_size_enum_enforced" {
  command = plan

  variables {
    summary_rules = {
      "bad" = { query = "Usage | summarize c = count()", bin_size = 45, destination_table = "X_CL" }
    }
  }

  expect_failures = [var.summary_rules]
}

run "destination_table_suffix_enforced" {
  command = plan

  variables {
    summary_rules = {
      "bad" = { query = "Usage | summarize c = count()", bin_size = 60, destination_table = "NotCustom" }
    }
  }

  expect_failures = [var.summary_rules]
}

run "time_selector_locked" {
  command = plan

  variables {
    summary_rules = {
      "bad" = { query = "Usage | summarize c = count()", bin_size = 60, destination_table = "X_CL", time_selector = "IngestionTime" }
    }
  }

  expect_failures = [var.summary_rules]
}

run "workspace_id_must_be_a_workspace" {
  command = plan

  variables {
    workspace_id  = "/subscriptions/0/resourceGroups/rg/providers/Microsoft.Storage/storageAccounts/x"
    summary_rules = {}
  }

  expect_failures = [var.workspace_id]
}

run "aggregation_advisory_warns" {
  command = plan

  variables {
    summary_rules = {
      "projection-only" = { query = "Usage | project TimeGenerated, DataType", bin_size = 60, destination_table = "P_CL" }
    }
  }

  expect_failures = [check.queries_aggregate]
}
