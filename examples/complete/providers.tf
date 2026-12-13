provider "azurerm" {
  features {}

  # azurerm 5 registers no resource providers by default, so name the ones this example needs: the
  # Log Analytics workspace and its summary rules (registration is per subscription, so this covers
  # the azapi summary rules too).
  resource_providers_to_register = [
    "Microsoft.OperationalInsights",
  ]

  storage_use_azuread = true
  use_oidc            = true
}

# azapi drives the Microsoft.Web/connections resources; it authenticates exactly like azurerm
# (OIDC in CI, az CLI locally).
provider "azapi" {
  use_oidc = true
}
