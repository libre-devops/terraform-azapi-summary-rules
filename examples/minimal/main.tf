# Minimal call: one summary rule, only required inputs, rolling up Azure activity heartbeats
# hourly. Applied then destroyed in one CI run.
locals {
  location = lookup(var.regions, var.loc, "uksouth")
  rg_name  = "rg-${var.short}-${var.loc}-${terraform.workspace}-001"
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
    "log-${var.short}-${var.loc}-${terraform.workspace}-001" = {}
  }
}

module "summary_rules" {
  source = "../../"

  workspace_id = module.law.workspace_ids["log-${var.short}-${var.loc}-${terraform.workspace}-001"]

  summary_rules = {
    "usage-hourly-rollup" = {
      query             = "Usage | summarize BillableGB = sum(Quantity) / 1024 by DataType, bin(TimeGenerated, 1h)"
      bin_size          = 60
      destination_table = "UsageHourly_CL"
    }
  }
}
