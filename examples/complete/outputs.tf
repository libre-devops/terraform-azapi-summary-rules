output "destination_tables" {
  description = "Rule name to destination table."
  value       = module.summary_rules.destination_tables
}

output "rule_ids_zipmap" {
  description = "Rule name to {name, id}."
  value       = module.summary_rules.ids_zipmap
}
