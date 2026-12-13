# Complete call: every optional input exercised. Two rules on one workspace, one with the full
# scheduling surface (bin delay, start time, metadata) and one minimal beside it, proving multiple
# rules per call. Applied then destroyed in one CI run.
locals {
  location = lookup(var.regions, var.loc, "uksouth")
  rg_name  = "rg-${var.short}-${var.loc}-${terraform.workspace}-002"
}

module "tags" {
  source  = "libre-devops/tags/azurerm"
  version = "~> 4.0"

  cost_centre     = "1888/67"
  owner           = "platform@example.com"
  deployed_branch = var.deployed_branch
  deployed_repo   = var.deployed_repo
}

module "rg" {
  source  = "libre-devops/rg/azurerm"
  version = "~> 5.0"

  resource_groups = [{ name = local.rg_name, location = local.location, tags = module.tags.tags }]
}

module "law" {
  source  = "libre-devops/log-analytics-workspace/azurerm"
  version = "~> 5.0"

  resource_group_id = module.rg.ids[local.rg_name]
  location          = local.location
  tags              = module.tags.tags

  log_analytics_workspaces = {
    "log-${var.short}-${var.loc}-${terraform.workspace}-002" = {}
  }
}

module "summary_rules" {
  source = "../../"

  workspace_id = module.law.workspace_ids["log-${var.short}-${var.loc}-${terraform.workspace}-002"]

  # The API version is variablised (never hardcoded); the default is restated here to demonstrate
  # the override point.
  api_version = "2025-07-01"

  summary_rules = {
    "usage-daily-rollup" = {
      display_name      = "Usage daily rollup"
      description       = "Daily billable-volume rollup per data type, the cheap table the cost workbook reads instead of raw Usage."
      query             = "Usage | summarize BillableGB = sum(Quantity) / 1024, Entries = count() by DataType, bin(TimeGenerated, 1d)"
      bin_size          = 1440
      destination_table = "UsageDaily_CL"
      bin_delay         = 600
      bin_start_time    = "2026-07-15T00:00"
    }

    "heartbeat-hourly" = {
      query             = "Heartbeat | summarize Beats = count() by Computer, bin(TimeGenerated, 1h)"
      bin_size          = 60
      destination_table = "HeartbeatHourly_CL"
    }
  }
}
