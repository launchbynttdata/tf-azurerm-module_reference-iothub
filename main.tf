// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0
//
// Unless required by applicable law or agreed to in writing, software
// distributed under the License is distributed on an "AS IS" BASIS,
// WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
// See the License for the specific language governing permissions and
// limitations under the License.

module "resource_names" {
  source  = "terraform.registry.launch.nttdata.com/module_library/resource_name/launch"
  version = "~> 2.0"

  for_each = var.resource_names_map

  logical_product_family  = var.logical_product_family
  logical_product_service = var.logical_product_service
  region                  = var.location
  class_env               = var.class_env
  cloud_resource_type     = each.value.name
  instance_env            = var.instance_env
  maximum_length          = each.value.max_length
  instance_resource       = var.instance_resource
  use_azure_region_abbr   = var.use_azure_region_abbr
}

module "resource_group" {
  source  = "terraform.registry.launch.nttdata.com/module_primitive/resource_group/azurerm"
  version = "~> 1.1"

  count    = var.resource_group_name == null ? 1 : 0
  name     = module.resource_names["resource_group"].standard
  location = var.location

  tags = merge(local.tags, { resource_name = module.resource_names["resource_group"].standard })
}

module "iothub" {
  source  = "terraform.registry.launch.nttdata.com/module_primitive/iothub/azurerm"
  version = "~> 2.1"

  name                = module.resource_names["iothub"].standard
  location            = var.location
  resource_group_name = coalesce(var.resource_group_name, module.resource_names["resource_group"].standard)

  sku                           = var.iothub_sku
  local_authentication_enabled  = var.local_authentication_enabled
  event_hub_partition_count     = var.event_hub_partition_count
  event_hub_retention_in_days   = var.event_hub_retention_in_days
  public_network_access_enabled = var.public_network_access_enabled
  # Inline endpoints/routes (default behaviour). Left empty when use_standalone_eventhub_endpoints = true.
  endpoints = {
    for endpoint_name, endpoint in merge(
      var.generate_eventhub_endpoints_from_eventhubs ? {
        for key, eventhub in var.eventhubs : key => eventhub.authentication_type == "identityBased" ? {
          type                = eventhub.endpoint_type
          authentication_type = "identityBased"
          endpoint_uri        = "sb://${module.eventhub_namespace[0].namespace_name}.servicebus.windows.net/"
          entity_path         = key
          } : {
          type              = eventhub.endpoint_type
          connection_string = module.eventhub_auth_rules[key].auth_rule_primary_connection_string
        }
        if eventhub.endpoint_type != null
      } : {},
      var.endpoints
    ) : endpoint_name => endpoint if !var.use_standalone_eventhub_endpoints
  }
  fallback_route   = var.fallback_route
  file_uploads     = var.file_uploads
  identity         = var.identity
  network_rule_set = var.network_rule_set
  routes           = { for key, route in local.iothub_routes : key => route if !var.use_standalone_eventhub_endpoints }
  enrichments      = var.enrichments
  cloud_to_device  = var.cloud_to_device
  consumer_groups  = var.consumer_groups
  min_tls_version  = var.min_tls_version

  tags       = merge(local.tags, { resource_name = module.resource_names["iothub"].standard })
  depends_on = [module.resource_group, module.eventhub, module.eventhub_auth_rules]
}

# Fails fast if the standalone endpoint mode is combined with unsupported inputs.
resource "terraform_data" "validate_standalone_eventhub_endpoints" {
  count = var.use_standalone_eventhub_endpoints ? 1 : 0

  lifecycle {
    precondition {
      condition     = length(var.endpoints) == 0
      error_message = "use_standalone_eventhub_endpoints = true cannot be combined with var.endpoints (inline endpoints). Move the endpoint into var.eventhubs or disable standalone mode."
    }
    precondition {
      condition     = alltrue([for eventhub in values(local.generated_eventhub_endpoints) : eventhub.endpoint_type == "AzureIotHub.EventHub"])
      error_message = "use_standalone_eventhub_endpoints = true only supports eventhubs with endpoint_type = \"AzureIotHub.EventHub\"."
    }
    precondition {
      condition = (
        length(local.identity_based_eventhub_endpoints) == 0 ||
        (var.grant_iothub_eventhub_data_sender_role && contains(
          ["SystemAssigned", "SystemAssigned, UserAssigned"], var.identity.identity_type
        ))
      )
      error_message = "Identity-based standalone Event Hub endpoints require the IoT Hub system-assigned identity and grant_iothub_eventhub_data_sender_role = true."
    }
  }
}

# The IoT Hub and its Event Hubs Data Sender role are composed above. Wait for RBAC propagation
# before creating identity-based endpoint resources through their dedicated primitives.
resource "time_sleep" "eventhub_role_propagation" {
  count = var.use_standalone_eventhub_endpoints && length(local.identity_based_eventhub_endpoints) > 0 ? 1 : 0

  create_duration = var.eventhub_role_propagation_wait

  depends_on = [module.iothub_eventhub_data_sender]
}

module "iothub_endpoint_eventhub" {
  source  = "terraform.registry.launch.nttdata.com/module_primitive/iothub_endpoint_eventhub/azurerm"
  version = "~> 1.0.0"

  for_each = var.use_standalone_eventhub_endpoints ? local.generated_eventhub_endpoints : {}

  name                = each.key
  resource_group_name = coalesce(var.resource_group_name, module.resource_names["resource_group"].standard)
  iothub_id           = module.iothub.id
  authentication_type = each.value.authentication_type
  identity_id         = null
  endpoint_uri        = each.value.authentication_type == "identityBased" ? "sb://${module.eventhub_namespace[0].namespace_name}.servicebus.windows.net/" : null
  entity_path         = each.value.authentication_type == "identityBased" ? each.key : null
  connection_string   = each.value.authentication_type == "keyBased" ? module.eventhub_auth_rules[each.key].auth_rule_primary_connection_string : null

  depends_on = [time_sleep.eventhub_role_propagation]
}

module "iothub_route" {
  source  = "terraform.registry.launch.nttdata.com/module_primitive/iothub_route/azurerm"
  version = "~> 1.0.0"

  for_each = var.use_standalone_eventhub_endpoints ? local.iothub_routes : {}

  name                = each.key
  resource_group_name = coalesce(var.resource_group_name, module.resource_names["resource_group"].standard)
  iothub_name         = module.iothub.name
  route_source        = each.value.source
  condition           = each.value.condition
  endpoint_names      = each.value.endpoint_names
  enabled             = each.value.enabled

  depends_on = [module.iothub_endpoint_eventhub]
}

# NOTE: When using identityBased endpoint routing (var.eventhubs[*].authentication_type = "identityBased"),
# a two-step apply is still sometimes required on first deployment because Azure validates endpoint
# auth against the role assignment after the IoT Hub identity is created.
#
# We intentionally do not add an explicit depends_on here. The role assignment already depends
# on module.iothub.principal_id via the principal_id argument, and adding a direct hard dependency
# can force the wrong ordering during the identityBased migration and trigger Azure 401 validation.
module "iothub_eventhub_data_sender" {
  source  = "terraform.registry.launch.nttdata.com/module_primitive/role_assignment/azurerm"
  version = "~> 1.0"

  # Includes "SystemAssigned, UserAssigned" because a system identity is present in that case too.
  count = var.grant_iothub_eventhub_data_sender_role && contains(["SystemAssigned", "SystemAssigned, UserAssigned"], var.identity.identity_type) ? 1 : 0

  scope                = coalesce(var.eventhub_data_sender_scope, try(module.eventhub_namespace[0].namespace_id, null))
  role_definition_name = "Azure Event Hubs Data Sender"
  principal_id         = module.iothub.principal_id
}

module "iothub_dps" {
  source  = "terraform.registry.launch.nttdata.com/module_primitive/iothub_dps/azurerm"
  version = "~> 1.0"

  name                = module.resource_names["device_provisioning_service"].standard
  location            = var.location
  resource_group_name = coalesce(var.resource_group_name, module.resource_names["resource_group"].standard)

  allocation_policy             = var.allocation_policy
  data_residency_enabled        = var.data_residency_enabled
  public_network_access_enabled = var.public_network_access_enabled
  sku                           = var.dps_sku
  linked_hubs = concat([{
    connection_string = module.iothub.shared_access_primary_connection_string
    location          = var.location
  }], var.linked_hubs)
  ip_filter_rules = var.ip_filter_rules

  tags       = merge(local.tags, { resource_name = module.resource_names["device_provisioning_service"].standard })
  depends_on = [module.resource_group, module.iothub]
}

module "eventhub_namespace" {
  source  = "terraform.registry.launch.nttdata.com/module_primitive/eventhub_namespace/azurerm"
  version = "1.1.4"

  count               = length(var.eventhubs) > 0 ? 1 : 0
  namespace_name      = module.resource_names["eventhub_namespace"].standard
  location            = var.location
  resource_group_name = coalesce(var.resource_group_name, module.resource_names["resource_group"].standard)

  sku                           = var.eventhub_namespace_sku
  capacity                      = var.eventhub_namespace_capacity
  public_network_access_enabled = var.eventhub_namespace_public_network_access_enabled
  network_rule_set              = var.eventhub_namespace_network_rule_set

  tags       = merge(local.tags, { resource_name = module.resource_names["eventhub_namespace"].standard })
  depends_on = [module.resource_group]
}

module "eventhub_namespace_private_endpoint" {
  source  = "terraform.registry.launch.nttdata.com/module_primitive/private_endpoint/azurerm"
  version = "~> 1.0"

  count = length(var.eventhubs) > 0 && var.create_eventhub_namespace_private_endpoint ? 1 : 0

  endpoint_name                   = "${module.resource_names["eventhub_namespace"].standard}-pep"
  resource_group_name             = coalesce(var.resource_group_name, module.resource_names["resource_group"].standard)
  region                          = var.location
  subnet_id                       = var.eventhub_namespace_private_endpoint_subnet_id
  private_dns_zone_group_name     = coalesce(var.eventhub_namespace_private_endpoint_private_dns_zone_group_name, "")
  private_dns_zone_ids            = var.eventhub_namespace_private_endpoint_private_dns_zone_ids
  is_manual_connection            = var.eventhub_namespace_private_endpoint_is_manual_connection
  private_connection_resource_id  = module.eventhub_namespace[0].namespace_id
  subresource_names               = var.eventhub_namespace_private_endpoint_subresource_names
  request_message                 = var.eventhub_namespace_private_endpoint_request_message
  private_service_connection_name = "${module.resource_names["eventhub_namespace"].standard}-psc"

  tags       = merge(local.tags, { resource_name = "${module.resource_names["eventhub_namespace"].standard}-pep" })
  depends_on = [module.eventhub_namespace]
}

module "iothub_private_endpoint" {
  source  = "terraform.registry.launch.nttdata.com/module_primitive/private_endpoint/azurerm"
  version = "~> 1.0"

  count = var.create_iothub_private_endpoint ? 1 : 0

  endpoint_name                   = "${module.resource_names["iothub"].standard}-pep"
  resource_group_name             = coalesce(var.resource_group_name, module.resource_names["resource_group"].standard)
  region                          = var.location
  subnet_id                       = var.iothub_private_endpoint_subnet_id
  private_dns_zone_group_name     = coalesce(var.iothub_private_endpoint_private_dns_zone_group_name, "")
  private_dns_zone_ids            = var.iothub_private_endpoint_private_dns_zone_ids
  is_manual_connection            = var.iothub_private_endpoint_is_manual_connection
  private_connection_resource_id  = module.iothub.id
  subresource_names               = var.iothub_private_endpoint_subresource_names
  request_message                 = var.iothub_private_endpoint_request_message
  private_service_connection_name = "${module.resource_names["iothub"].standard}-psc"

  tags       = merge(local.tags, { resource_name = "${module.resource_names["iothub"].standard}-pep" })
  depends_on = [module.iothub]
}

module "eventhub" {
  source  = "terraform.registry.launch.nttdata.com/module_primitive/eventhub/azurerm"
  version = "~> 1.0.0"

  for_each            = var.eventhubs
  eventhub_name       = each.key
  namespace_name      = module.eventhub_namespace[0].namespace_name
  resource_group_name = coalesce(var.resource_group_name, module.resource_names["resource_group"].standard)
  partition_count     = each.value.partition_count
  message_retention   = each.value.message_retention
  status              = each.value.status
  capture_description = each.value.capture_description
  depends_on          = [module.resource_group]
}

module "eventhub_auth_rules" {
  source  = "terraform.registry.launch.nttdata.com/module_primitive/eventhub_authorization_rule/azurerm"
  version = "~> 1.0.0"

  for_each            = var.eventhubs
  auth_rule_name      = each.key
  namespace_name      = module.eventhub_namespace[0].namespace_name
  eventhub_name       = each.key
  resource_group_name = coalesce(var.resource_group_name, module.resource_names["resource_group"].standard)
  listen              = each.value.auth_rules.listen
  send                = each.value.auth_rules.send
  manage              = each.value.auth_rules.manage
  depends_on          = [module.resource_group, module.eventhub]
}

# metric alerts
module "monitor_action_group" {
  source  = "terraform.registry.launch.nttdata.com/module_primitive/monitor_action_group/azurerm"
  version = "~> 1.0.0"

  count               = var.action_group != null ? 1 : 0
  action_group_name   = var.action_group.name
  resource_group_name = coalesce(var.resource_group_name, module.resource_names["resource_group"].standard)
  short_name          = var.action_group.short_name
  arm_role_receivers  = var.action_group.arm_role_receivers
  email_receivers     = var.action_group.email_receivers
  tags                = var.tags
  depends_on          = [module.resource_group]
}

module "monitor_metric_alert" {
  source  = "terraform.registry.launch.nttdata.com/module_primitive/monitor_metric_alert/azurerm"
  version = "~> 2.0"

  for_each            = var.metric_alerts
  name                = each.key
  resource_group_name = coalesce(var.resource_group_name, module.resource_names["resource_group"].standard)
  scopes              = [module.iothub.id]
  description         = each.value.description
  frequency           = each.value.frequency
  window_size         = each.value.window_size
  severity            = each.value.severity
  enabled             = each.value.enabled
  auto_mitigate       = each.value.auto_mitigate
  action_group_ids    = concat([module.monitor_action_group[0].action_group_id], var.action_group_ids)
  webhook_properties  = each.value.webhook_properties
  criteria            = each.value.criteria
  dynamic_criteria    = each.value.dynamic_criteria

  depends_on = [module.resource_group]
}

# diagnostic settings
module "log_analytics_workspace" {
  source  = "terraform.registry.launch.nttdata.com/module_primitive/log_analytics_workspace/azurerm"
  version = "~> 1.0"

  count                         = var.log_analytics_workspace != null ? 1 : 0
  name                          = module.resource_names["log_analytics_workspace"].standard
  location                      = var.location
  resource_group_name           = coalesce(var.resource_group_name, module.resource_names["resource_group"].standard)
  sku                           = var.log_analytics_workspace.sku
  retention_in_days             = var.log_analytics_workspace.retention_in_days
  identity                      = var.log_analytics_workspace.identity
  local_authentication_disabled = var.log_analytics_workspace.local_authentication_disabled

  tags       = merge(local.tags, { resource_name = module.resource_names["log_analytics_workspace"].standard })
  depends_on = [module.resource_group]
}

module "diagnostic_setting" {
  source  = "terraform.registry.launch.nttdata.com/module_primitive/monitor_diagnostic_setting/azurerm"
  version = "~> 3.0"

  for_each                   = var.diagnostic_settings
  name                       = each.key
  target_resource_id         = module.iothub.id
  log_analytics_workspace_id = coalesce(try(module.log_analytics_workspace[0].id, null), var.log_analytics_workspace_id)
  enabled_log                = try(each.value.enabled_log, [])
  metrics                    = try(each.value.metrics, [])
  depends_on                 = [module.resource_group, module.iothub, module.log_analytics_workspace]
}
