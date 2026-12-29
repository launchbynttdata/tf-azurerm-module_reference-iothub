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

# Common Properties
variable "resource_group_name" {
  description = "target resource group resource mask"
  type        = string
  default     = null
}

variable "location" {
  type        = string
  description = "(Required) Specifies the supported Azure location where the resource exists."
}

variable "resource_names_map" {
  description = "A map of key to resource_name that will be used by tf-launch-module_library-resource_name to generate resource names"
  type = map(object({
    name       = string
    max_length = optional(number, 60)
  }))

  default = {
    resource_group = {
      name       = "rg"
      max_length = 80
    }
    iothub = {
      name       = "iothub"
      max_length = 80
    }
    device_provisioning_service = {
      name       = "dps"
      max_length = 80
    }
    eventhub_namespace = {
      name       = "evthubns"
      max_length = 80
    }
    diagnostic_setting = {
      name       = "ds"
      max_length = 80
    }
    log_analytics_workspace = {
      name       = "law"
      max_length = 80
    }
  }
}

variable "public_network_access_enabled" {
  type        = bool
  description = "(Optional) Is the IotHub resource accessible from a public network? Defaults to true."
  default     = true
}

variable "tags" {
  type        = map(string)
  description = "(Optional) A mapping of tags to assign to the resource."
  default     = {}
}

# module resource_names properties
variable "instance_env" {
  type        = number
  description = "Number that represents the instance of the environment."
  default     = 0
}

variable "instance_resource" {
  type        = number
  description = "Number that represents the instance of the resource."
  default     = 0
}

variable "logical_product_family" {
  type        = string
  description = "Name of the product family for which the resource is created."
  default     = "launch"
}

variable "logical_product_service" {
  type        = string
  description = "Name of the product service for which the resource is created."
  default     = "iothub"
}

variable "class_env" {
  type        = string
  description = "Environment where resource is going to be deployed. For example. dev, qa, uat"
  default     = "dev"
}

variable "use_azure_region_abbr" {
  type        = bool
  description = "Use Azure region abbreviation in resource names."
  default     = true
}

# Iot Hub Properties
variable "local_authentication_enabled" {
  type        = bool
  description = "(Optional) Boolean flag to specify whether or not local authentication is enabled or not. Defaults to true."
  default     = true
}

variable "event_hub_partition_count" {
  type        = number
  description = "(Optional) The number of device-to-cloud partitions used by backing event hubs. Must be between 2 and 128. Defaults to 4."
  default     = 4
}

variable "event_hub_retention_in_days" {
  type        = number
  description = "(Optional) The event hub retention to use in days. Must be between 1 and 7. Defaults to 1."
  default     = 1
}

variable "iothub_sku" {
  description = <<EOF
  (Required) The sku specified for the IoT Hub.
  object({
    name = (Required) The name of the sku. Possible values are B1, B2, B3, F1, S1, S2, and S3. Defaults to S1.
    capacity = (Required) The number of provisioned IoT Hub units. Defaults to 1.
  })
  EOF
  type = object({
    name     = string
    capacity = number
  })
  default = {
    name     = "S1"
    capacity = 1
  }
}

variable "endpoints" {
  description = <<EOF
  (Optional) A map of endpoints and their respective properties."
    map(object({
      name (as map key)          = (Required) The name of the endpoint. The name must be unique across endpoint types. The following names are reserved: events, operationsMonitoringEvents, fileNotifications and $default.
      type                       = (Required) The type of the endpoint. Possible values are AzureIotHub.StorageContainer, AzureIotHub.ServiceBusQueue, AzureIotHub.ServiceBusTopic or AzureIotHub.EventHub.
      connection_string          = (Optional) The connection string for the endpoint. This attribute is mandatory and can only be specified when authentication_type is keyBased.
      authentication_type        = (Optional) The type used to authenticate against the endpoint. Possible values are keyBased and identityBased. Defaults to keyBased.
      identity_id                = (Optional) The ID of the User Managed Identity used to authenticate against the endpoint.
      endpoint_uri               = (Optional) URI of the Service Bus or Event Hubs Namespace endpoint. This attribute can only be specified and is mandatory when authentication_type is identityBased for endpoint type AzureIotHub.ServiceBusQueue, AzureIotHub.ServiceBusTopic or AzureIotHub.EventHub.
      entity_path                = (Optional) Name of the Service Bus Queue/Topic or Event Hub. This attribute can only be specified and is mandatory when authentication_type is identityBased for endpoint type AzureIotHub.ServiceBusQueue, AzureIotHub.ServiceBusTopic or AzureIotHub.EventHub.
      batch_frequency_in_seconds = (Optional) Time interval at which blobs are written to storage. Value should be between 60 and 720 seconds. Default value is 300 seconds. This attribute is applicable for endpoint type AzureIotHub.StorageContainer.
      max_chunk_size_in_bytes    = (Optional) Maximum number of bytes for each blob written to storage. Value should be between 10485760(10MB) and 524288000(500MB). Default value is 314572800(300MB). This attribute is applicable for endpoint type AzureIotHub.StorageContainer.
      container_name             = (Optional) The name of storage container in the storage account. This attribute is mandatory for endpoint type AzureIotHub.StorageContainer.
      encoding                   = (Optional) Encoding that is used to serialize messages to blobs. Supported values are Avro, AvroDeflate and JSON. Default value is Avro. This attribute is applicable for endpoint type AzureIotHub.StorageContainer. Changing this forces a new resource to be created.
      file_name_format           = (Optional) File name format for the blob. All parameters are mandatory but can be reordered. This attribute is applicable for endpoint type AzureIotHub.StorageContainer. Defaults to {iothub}/{partition}/{YYYY}/{MM}/{DD}/{HH}/{mm}.
      resource_group_name        = (Optional) The resource group in which the endpoint will be created.
    }))
  EOF
  type = map(object({
    type                       = string
    connection_string          = optional(string)
    authentication_type        = optional(string)
    identity_id                = optional(string)
    endpoint_uri               = optional(string)
    entity_path                = optional(string)
    batch_frequency_in_seconds = optional(number)
    max_chunk_size_in_bytes    = optional(number)
    container_name             = optional(string)
    encoding                   = optional(string)
    file_name_format           = optional(string)
    resource_group_name        = optional(string)
  }))
  default = {}
}

variable "fallback_route" {
  description = <<EOF
  (Optional) A map of fallback route properties. The routing rule that is evaluated as a catch-all route when no other routes match.
    object({
      source         = (Optional) The source that the routing rule is to be applied to. Possible values include: Invalid, DeviceMessages, TwinChangeEvents, DeviceLifecycleEvents, DeviceConnectionStateEvents, DeviceJobLifecycleEvents and DigitalTwinChangeEvents. Defaults to DeviceMessages.
      condition      = (Optional) The condition that is evaluated to apply the routing rule. Defaults to true. For grammar, see: https://docs.microsoft.com/azure/iot-hub/iot-hub-devguide-query-language.
      endpoint_names = (Optional) The endpoints to which messages that satisfy the condition are routed. Currently only 1 endpoint is allowed.
      enabled        = (Optional) Used to specify whether the fallback route is enabled.
    })
  EOF
  type = object({
    source         = optional(string)
    condition      = optional(string)
    endpoint_names = optional(list(string))
    enabled        = optional(bool)
  })
  default = null
}

variable "file_uploads" {
  description = <<EOF
  (Optional) A mapping of file upload properties.
    map(object({
      connection_string   = (Required) The connection string for the Azure Storage account to which files are uploaded.
      container_name      = (Required) The name of the root container where the files should be uploaded to. The container need not exist but should be creatable using the connection_string specified.
      authentication_type = (Optional) The type used to authenticate against the storage account. Possible values are keyBased and identityBased. Defaults to keyBased.
      identity_id         = (Optional) The ID of the User Managed Identity used to authenticate against the storage account.
      sas_ttl             = (Optional) The period of time for which the SAS URI generated by IoT Hub for file upload is valid, specified as an ISO 8601 timespan duration. This value must be between 1 minute and 24 hours. Defaults to PT1H.
      notifications       = (Optional) Used to specify whether file notifications are sent to IoT Hub on upload. Defaults to false.
      lock_duration       = (Optional) The lock duration for the file upload notifications queue, specified as an ISO 8601 timespan duration. This value must be between 5 and 300 seconds. Defaults to PT1M.
      default_ttl         = (Optional) The period of time for which a file upload notification message is available to consume before it expires, specified as an ISO 8601 timespan duration. This value must be between 1 minute and 48 hours. Defaults to PT1H.
      max_delivery_count  = (Optional) The number of times the IoT Hub attempts to deliver a file upload notification message. Defaults to 10.
    }))
  EOF
  type = map(object({
    connection_string   = string
    container_name      = string
    authentication_type = optional(string)
    identity_id         = optional(string)
    sas_ttl             = optional(string)
    notifications       = optional(bool)
    lock_duration       = optional(string)
    default_ttl         = optional(string)
    max_delivery_count  = optional(number)
  }))
  default = {}
}

variable "identity" {
  description = <<EOF
  (Optional) The identity configured for the IoT Hub.
    object({
      identity_type = (Optional) Specifies the type of Managed Service Identity configured on this IoT Hub.
        Possible values are `SystemAssigned`, `UserAssigned`, and `SystemAssigned, UserAssigned` (to enable both). Defaults to `SystemAssigned`."
      identity_ids  = (Optional) A list of User Assigned Managed Service Identity IDs to associate with the IoT Hub. Required if `identity_type` is set to `UserAssigned`.
    })
  EOF
  type = object({
    identity_type = string
    identity_ids  = optional(list(string))
  })
  default = {
    identity_type = "SystemAssigned"
  }
}

variable "network_rule_set" {
  description = <<EOF
  (Optional) An object for cloud-to-device messaging properties.
    object({
      default_action                     = (Optional) Default Action for Network Rule Set. Possible values are Deny, Allow. Defaults to Deny.
      apply_to_builtin_eventhub_endpoint = (Optional) Determines if Network Rule Set is also applied to the BuiltIn EventHub EndPoint of the IotHub. Defaults to false.
      ip_rules = optional(map(object({
        ip_rule_name   = (Required) The name of the IP rule.
        ip_rule_mask   = (Required) The IP address range in CIDR notation for the IP rule.
        ip_rule_action = (Optional) The desired action for requests captured by this rule. Possible values are Allow. Defaults to Allow.
      })))
    })
  EOF
  type = object({
    default_action                     = optional(string)
    apply_to_builtin_eventhub_endpoint = optional(bool)
    ip_rules = optional(map(object({
      ip_rule_name   = string
      ip_rule_mask   = string
      ip_rule_action = optional(string)
    })))
  })
  default = null
}

variable "routes" {
  description = <<EOF
  (Optional) A map of routes and their respective properties
    object({
      name (as map key) = (Required) The name of the route.
      source            = (Required) The source that the routing rule is to be applied to, such as DeviceMessages. Possible values include: Invalid, DeviceMessages, TwinChangeEvents, DeviceLifecycleEvents, DeviceConnectionStateEvents, DeviceJobLifecycleEvents and DigitalTwinChangeEvents.
      endpoint_names    = (Required) The list of endpoints to which messages that satisfy the condition are routed.
      enabled           = (Required) Used to specify whether a route is enabled.
      condition         = (Optional) The condition that is evaluated to apply the routing rule. Defaults to true. For grammar, see: https://docs.microsoft.com/azure/iot-hub/iot-hub-devguide-query-language.
    })
  EOF
  type = map(object({
    source         = string
    endpoint_names = list(string)
    enabled        = bool
    condition      = optional(string)
  }))
  default = {}
}

variable "enrichments" {
  description = <<EOF
  (Optional) A map of enrichments and their respective properties
    object({
      key (as map key) = (Required) The key of the enrichment.
      value            = (Required) The value of the enrichment. Value can be any static string, the name of the IoT Hub sending the message (use $iothubname) or information from the device twin (ex: $twin.tags.latitude)
      endpoint_names   = (Required) The list of endpoints which will be enriched.
    })
  EOF
  type = map(object({
    value          = string
    endpoint_names = list(string)
  }))
  default = {}
}

variable "cloud_to_device" {
  description = <<EOF
  (Optional) An object for cloud-to-device messaging properties.
    object({
      max_delivery_count = (Optional) The maximum delivery count for cloud-to-device per-device queues. This value must be between 1 and 100. Defaults to 10.
      default_ttl        = (Optional) The default time to live for cloud-to-device messages, specified as an ISO 8601 timespan duration. This value must be between 1 minute and 48 hours. Defaults to PT1H.
      feedback = object({
        time_to_live       = (Optional) The retention time for service-bound feedback messages, specified as an ISO 8601 timespan duration. This value must be between 1 minute and 48 hours. Defaults to PT1H.
        max_delivery_count = (Optional) The maximum delivery count for the feedback queue. This value must be between 1 and 100. Defaults to 10.
        lock_duration      = (Optional) The lock duration for the feedback queue, specified as an ISO 8601 timespan duration. This value must be between 5 and 300 seconds. Defaults to PT60S.
    })
  EOF
  type = object({
    max_delivery_count = number
    default_ttl        = string
    feedback = object({
      time_to_live       = string
      max_delivery_count = number
      lock_duration      = string
    })
  })
  default = null
}

variable "consumer_groups" {
  description = <<EOF
  (Optional) A map of consumer groups and their respective properties."
    map(object({
      name (as map key)      = (Required) The name of this Consumer Group.
      eventhub_endpoint_name = (Required) The name of the Event Hub-compatible endpoint in the IoT hub.
    }))
  EOF
  type = map(object({
    eventhub_endpoint_name = string
  }))
  default = {}
}

# IoT Hub Endpoint and Route Generation Control
variable "generate_eventhub_endpoints_from_eventhubs" {
  description = "(Optional) Whether to automatically generate IoT Hub custom endpoints from eventhubs map. When false, only explicit endpoints map is used. Defaults to true for backward compatibility."
  type        = bool
  default     = true
}

variable "generate_eventhub_routes_from_eventhubs" {
  description = "(Optional) Whether to automatically generate IoT Hub routes from eventhubs map. When false, only explicit routes map is used. Defaults to true for backward compatibility."
  type        = bool
  default     = true
}

# IoT Hub RBAC Configuration
variable "grant_iothub_eventhub_data_sender_role" {
  description = "(Optional) Whether to grant IoT Hub system-assigned identity Azure Event Hubs Data Sender role on Event Hub namespace. Required for identity-based custom endpoints. Defaults to false."
  type        = bool
  default     = false
}

variable "use_standalone_eventhub_endpoints" {
  description = <<EOF
  (Optional) When true, the Event Hub custom endpoints and routes are created as standalone IoT Hub resources
  (azurerm_iothub_endpoint_eventhub / azurerm_iothub_route) instead of inline blocks on the IoT Hub. This lets Terraform order the
  resources as: IoT Hub (identity) -> "Event Hubs Data Sender" role -> propagation wait -> endpoints -> routes, so identity-based
  endpoints can be created in a single apply without a 401. Requires `var.endpoints` to be empty and all `eventhubs` endpoints
  to be of type AzureIotHub.EventHub. NOTE: switching an existing IoT Hub from inline to standalone requires importing the existing
  endpoints and routes into state first. Defaults to false.
  EOF
  type        = bool
  default     = false
}

variable "eventhub_role_propagation_wait" {
  description = "(Optional) How long to wait after creating the IoT Hub Event Hubs Data Sender role assignment before creating identity-based endpoints (only used when `use_standalone_eventhub_endpoints` is true). Azure RBAC can take up to ~5 minutes to propagate. Defaults to 300s."
  type        = string
  default     = "300s"
}

variable "eventhub_data_sender_scope" {
  description = "(Optional) Scope for the Event Hubs Data Sender role assignment. If not provided, defaults to Event Hub namespace ID. Should be Event Hub namespace ID or specific Event Hub ID."
  type        = string
  default     = null
}

# Device Provisioning Service Properties
variable "allocation_policy" {
  type        = string
  description = "(Optional) The allocation policy of the IoT Device Provisioning Service (Hashed, GeoLatency or Static). Defaults to Hashed."
  default     = "Hashed"
}

variable "data_residency_enabled" {
  type        = bool
  description = "Optional) Specifies if the IoT Device Provisioning Service has data residency and disaster recovery enabled. Defaults to false."
  default     = false
}

variable "dps_sku" {
  description = <<EOF
  (Required) The pricing tier for the IoT Device Provisioning Service.
    object({
      name     = (Required) The name of the sku. Currently can only be set to S1.
      capacity = (Required) The number of provisioned IoT Device Provisioning Service units. Currently set to 1.
    })
  EOF
  type = object({
    name     = string
    capacity = number
  })
  default = {
    name     = "S1"
    capacity = 1
  }
}

variable "linked_hubs" {
  description = <<EOF
  (Optional) A list of iothub objects linked to the Device Provisioning Service. Defaults to an empty list `[]`.
  list(object({
    connection_string       = (Required) The connection string to connect to the IoT Hub.
    location                = (Required) The location of the IoT hub.
    apply_allocation_policy = (Optional) Determines whether to apply allocation policies to the IoT Hub. Defaults to true.
    allocation_weight       = (Optional) The weight applied to the IoT Hub. Defaults to 1.
  }))
  EOF
  type = list(object({
    connection_string       = string
    location                = string
    apply_allocation_policy = optional(bool)
    allocation_weight       = optional(number)
  }))
  default = []
}

variable "ip_filter_rules" {
  description = <<EOF
  (Optional) A list of ip_filter_rule objects. Defaults to an empty list `[]`.
  list(object({
    name    = (Required) The name of the filter.
    ip_mask = (Required) The IP address range in CIDR notation for the rule.
    action  = (Required) The desired action for requests captured by this rule. Possible values are Accept, Reject
    target  = (Optional) Target for requests captured by this rule. Possible values are all, deviceApi and serviceApi.
  }))
  EOF
  type = list(object({
    name    = string
    ip_mask = string
    action  = string
    target  = optional(string)
  }))
  default = []
}

# Event Hub Namespace Properties
variable "eventhub_namespace_sku" {
  description = "The sku for the eventhub namespace. Possible values: Basic, Standard, Premium"
  type        = string
  default     = "Standard"
}

variable "eventhub_namespace_capacity" {
  description = <<EOT
  The capacity of the Event Hub Namespace:
  - Basic: 1
  - Standard: Between 1 and 20
  - Premium: Between 1 and 4
  EOT
  type        = number
  default     = 1
}

variable "eventhub_namespace_public_network_access_enabled" {
  type        = bool
  description = "(Optional) Is the EventHub Namespace accessible from a public network? Defaults to true so trusted Azure services can connect."
  default     = true
}

variable "eventhub_namespace_network_rule_set" {
  description = <<EOT
  (Optional) Network rule set for the EventHub Namespace.
  Default posture keeps public Event Hub access enabled (`default_action = "Allow"`).
  `trusted_service_access_enabled = true` permits trusted Azure services, but does not block other public clients.
  To restrict access, set `default_action = "Deny"` and provide explicit `ip_rules` and/or `virtual_network_rules`,
  or disable public access via `eventhub_namespace_public_network_access_enabled = false`.
  Note: Azure API rejects default_action=Deny with zero IP/VNet rules and public_network_access_enabled=true.
  EOT
  type = object({
    default_action                 = optional(string, "Allow")
    trusted_service_access_enabled = optional(bool, true)
    ip_rules = optional(list(object({
      ip_mask = string
      action  = optional(string, "Allow")
    })), [])
    virtual_network_rules = optional(list(object({
      subnet_id                                       = string
      ignore_missing_virtual_network_service_endpoint = optional(bool, false)
    })), [])
  })
  default = {
    default_action                 = "Allow"
    trusted_service_access_enabled = true
    ip_rules                       = []
    virtual_network_rules          = []
  }
}

variable "create_eventhub_namespace_private_endpoint" {
  description = "Whether to create a private endpoint for the EventHub Namespace."
  type        = bool
  default     = false
}

variable "eventhub_namespace_private_endpoint_subnet_id" {
  description = "Resource ID of the subnet where the EventHub Namespace private endpoint is created."
  type        = string
  default     = null
}

variable "eventhub_namespace_private_endpoint_private_dns_zone_group_name" {
  description = "Name of the private DNS zone group for the EventHub Namespace private endpoint."
  type        = string
  default     = ""
}

variable "eventhub_namespace_private_endpoint_private_dns_zone_ids" {
  description = "List of private DNS zone IDs for the EventHub Namespace private endpoint."
  type        = list(string)
  default     = []
}

variable "eventhub_namespace_private_endpoint_is_manual_connection" {
  description = "Whether the EventHub Namespace private endpoint connection requires manual approval."
  type        = bool
  default     = false
}

variable "eventhub_namespace_private_endpoint_subresource_names" {
  description = "Subresource names for the EventHub Namespace private endpoint."
  type        = list(string)
  default     = ["namespace"]
}

variable "eventhub_namespace_private_endpoint_request_message" {
  description = "Request message used when manual approval is enabled for the EventHub Namespace private endpoint."
  type        = string
  default     = null
}

# IoT Hub Private Endpoint Configuration
variable "create_iothub_private_endpoint" {
  description = "(Optional) Whether to create a private endpoint for the IoT Hub. Defaults to false."
  type        = bool
  default     = false
}

variable "iothub_private_endpoint_subnet_id" {
  description = "(Optional) The subnet ID where the IoT Hub private endpoint will be created."
  type        = string
  default     = null
}

variable "iothub_private_endpoint_private_dns_zone_group_name" {
  description = "(Optional) The name of the private DNS zone group for the IoT Hub private endpoint. Defaults to empty string."
  type        = string
  default     = null
}

variable "iothub_private_endpoint_private_dns_zone_ids" {
  description = "(Optional) List of private DNS zone IDs to associate with the IoT Hub private endpoint."
  type        = list(string)
  default     = []
}

variable "iothub_private_endpoint_is_manual_connection" {
  description = "(Optional) Whether to require manual approval for the IoT Hub private endpoint connection. Defaults to false."
  type        = bool
  default     = false
}

variable "iothub_private_endpoint_subresource_names" {
  description = "(Optional) Subresource names for the IoT Hub private endpoint. Defaults to ['iotHub'] which covers both device-messaging and the built-in Service Bus endpoint."
  type        = list(string)
  default     = ["iotHub"]
}

variable "iothub_private_endpoint_request_message" {
  description = "(Optional) Request message used when manual approval is enabled for the IoT Hub private endpoint."
  type        = string
  default     = null
}

# Eventhub and Corresponding Iothub Properties
variable "eventhubs" {
  description = "A map of event hubs"
  type = map(object({
    partition_count   = optional(number, 4)
    message_retention = optional(number, 1)
    status            = optional(string, "Active")
    capture_description = optional(object({
      enabled             = bool
      encoding            = string
      interval_in_seconds = number
      size_limit_in_bytes = number
      destination = object({
        name                = string
        blob_container_name = string
        archive_name_format = string
        storage_account_id  = string
      })
    }))
    auth_rules = optional(object({
      listen = optional(bool, true)
      send   = optional(bool, true)
      manage = optional(bool, false)
      }), {
      listen = true
      send   = true
      manage = false
    })
    # iothub custom endpoint
    endpoint_type       = optional(string, "AzureIotHub.EventHub")
    authentication_type = optional(string, "keyBased") # keyBased or identityBased
    # iothub route
    route = optional(object({
      source    = optional(string, "DeviceMessages")
      condition = optional(string)
      enabled   = optional(bool, true)
    }))
  }))
  default = {}
}

# Monitor Action Group Properties
variable "action_group" {
  description = <<EOT
  An action group object. Each action group can have:
  - short_name: (Required) The short name of the action group
  - arm_role_receivers: (Optional) List of ARM role receivers
  - email_receivers: (Optional) List of email receivers
  EOT
  type = object({
    name       = string
    short_name = string
    arm_role_receivers = optional(list(object({
      name                    = string
      role_id                 = string
      use_common_alert_schema = optional(bool)
    })), [])
    email_receivers = optional(list(object({
      name                    = string
      email_address           = string
      use_common_alert_schema = optional(bool)
    })), [])
  })
  default = null
}

variable "action_group_ids" {
  description = "A list of action group IDs."
  type        = list(string)
  default     = []
}

# Monitor Metric Alert Properties
variable "metric_alerts" {
  type = map(object({
    description        = string
    action_groups      = optional(set(string), [])
    frequency          = optional(string, "PT1M")
    window_size        = optional(string, "PT5M")
    severity           = optional(number, 3)
    enabled            = optional(bool, true)
    auto_mitigate      = optional(bool, true)
    webhook_properties = optional(map(string))
    criteria = optional(list(object({
      metric_namespace       = string
      metric_name            = string
      aggregation            = string
      operator               = string
      threshold              = number
      skip_metric_validation = optional(bool, false)
      dimensions = optional(list(object({
        name     = string
        operator = string
        values   = list(string)
      })))
    })))
    dynamic_criteria = optional(object({
      metric_namespace       = string
      metric_name            = string
      aggregation            = string
      operator               = string
      alert_sensitivity      = string
      ignore_data_before     = optional(string)
      skip_metric_validation = optional(bool, false)
      dimensions = optional(list(object({
        name     = string
        operator = string
        values   = list(string)
      })))
    }))
  }))
  default = {}
  validation {
    condition = alltrue(
      [for alert in var.metric_alerts : !(alert.criteria == null && alert.dynamic_criteria == null)],
    )
    error_message = "At least one of 'criteria', 'dynamic_criteria' must be defined for all metric alerts"
  }
}

variable "diagnostic_settings" {
  type = map(object({
    enabled_log = optional(list(object({
      category_group = optional(string, "allLogs")
      category       = optional(string, null)
    })))
    metrics = optional(list(object({
      category = string
      enabled  = optional(bool)
    })))
  }))
  default = {}
}

variable "log_analytics_workspace" {
  type = object({
    sku               = string
    retention_in_days = number
    daily_quota_gb    = number
    identity = optional(object({
      type         = string
      identity_ids = optional(list(string))
    }))
    local_authentication_disabled = optional(bool)
  })
  default = null
}
variable "log_analytics_workspace_id" {
  type        = string
  description = "(Optional) The ID of the Log Analytics Workspace."
  default     = null
}
variable "min_tls_version" {
  description = "Minimum TLS version for IoTHub"
  type        = string
  default     = "1.2"
}
