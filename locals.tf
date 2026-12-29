locals {
  default_tags = {
    provisioner = "terraform"
  }
  tags = merge(local.default_tags, var.tags)

  # Event Hub endpoints generated from var.eventhubs (shared by the inline and standalone code paths)
  generated_eventhub_endpoints = var.generate_eventhub_endpoints_from_eventhubs ? {
    for key, eventhub in var.eventhubs : key => eventhub
    if eventhub.endpoint_type != null
  } : {}

  identity_based_eventhub_endpoints = {
    for key, eventhub in local.generated_eventhub_endpoints : key => eventhub
    if eventhub.authentication_type == "identityBased"
  }

  # Routes generated from var.eventhubs merged with explicitly provided routes
  iothub_routes = merge(
    var.generate_eventhub_routes_from_eventhubs ? {
      for key, eventhub in var.eventhubs : key => {
        endpoint_names = [key]
        source         = eventhub.route.source
        condition      = eventhub.route.condition
        enabled        = eventhub.route.enabled
      }
      if eventhub.route != null
    } : {},
    var.routes
  )
}
