output "destination_tables" {
  description = "Map of rule name to its destination custom table name (auto-created by Azure Monitor)."
  value       = { for k, r in var.summary_rules : k => r.destination_table }
}

output "ids" {
  description = "Map of rule name to summary rule resource id."
  value       = { for k, r in azapi_resource.summary_rules : k => r.id }
}

output "ids_zipmap" {
  description = "Map of rule name to {name, id} for easy composition."
  value       = { for k, r in azapi_resource.summary_rules : k => { name = k, id = r.id } }
}
