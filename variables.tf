##-----------------------------------------------------------------------------
## Labels
##-----------------------------------------------------------------------------
variable "repository" {
  type        = string
  default     = "https://github.com/terraform-az-modules/terraform-azure-subnet.git"
  description = "Terraform current module repo"

  validation {
    condition     = can(regex("^https://", var.repository))
    error_message = "The module-repo value must be a valid Git repo link."
  }
}

variable "environment" {
  type        = string
  default     = null
  description = "Environment (e.g. `prod`, `dev`, `staging`)."
}

variable "label_order" {
  type        = list(string)
  default     = ["name", "environment", "location"]
  description = "The order of labels used to construct resource names or tags. If not specified, defaults to ['name', 'environment', 'location']."
}

variable "managedby" {
  type        = string
  default     = "terraform-az-modules"
  description = "ManagedBy, eg 'terraform-az-modules'."
}

variable "deployment_mode" {
  type        = string
  default     = "terraform"
  description = "Specifies how the infrastructure/resource is deployed"
}

variable "extra_tags" {
  type        = map(string)
  default     = null
  description = "Variable to pass extra tags."
}

variable "enable" {
  type        = bool
  default     = true
  description = "Flag to control the module creation."
}

variable "resource_group_name" {
  type        = string
  default     = null
  description = "The name of an existing resource group to be imported."
}

variable "location" {
  type        = string
  default     = ""
  description = "The location/region where the virtual network is created."
}

##-----------------------------------------------------------------------------
## Subnet
##-----------------------------------------------------------------------------
variable "subnets" {
  type = list(object({
    name            = string
    subnet_prefixes = optional(list(string))
    ip_address_pool = optional(object({
      id                     = string
      number_of_ip_addresses = string
    }))
    nat_gateway_name              = optional(string)
    route_table_name              = optional(string)
    nsg_association               = optional(bool, false)
    service_endpoints             = optional(list(string), [])
    service_endpoint_policy_ids   = optional(list(string), [])
    private_link_service_policies = optional(bool, true)
    private_endpoint_policies     = optional(string, "Enabled")
    default_outbound_access       = optional(bool, true)
    network_security_group_id     = optional(string, null)
    delegations = optional(list(object({
      name = string
      service_delegations = list(object({
        name    = string
        actions = list(string)
      }))
    })), [])
  }))
  default     = []
  description = "List of subnets to create"

  validation {
    condition = alltrue([
      for subnet in var.subnets : (subnet.subnet_prefixes != null) != (subnet.ip_address_pool != null)
    ])
    error_message = "Each subnet must specify exactly one of subnet_prefixes or ip_address_pool."
  }

  validation {
    condition = alltrue([
      for subnet in var.subnets : !subnet.nsg_association || subnet.network_security_group_id != null
    ])
    error_message = "Each subnet with nsg_association = true must specify network_security_group_id."
  }

  validation {
    condition     = length(distinct([for subnet in var.subnets : subnet.name])) == length(var.subnets)
    error_message = "Subnet names must be unique."
  }

  validation {
    condition = alltrue([
      for subnet in var.subnets : subnet.route_table_name == null || !var.enable_route_table || contains([for route_table in var.route_tables : route_table.name], subnet.route_table_name)
    ])
    error_message = "Each route_table_name must match a configured route table when enable_route_table is true."
  }

  validation {
    condition = alltrue([
      for subnet in var.subnets : subnet.nat_gateway_name == null || !var.enable_nat_gateway || contains([for nat_gateway in var.nat_gateways : nat_gateway.name], subnet.nat_gateway_name)
    ])
    error_message = "Each nat_gateway_name must match a configured NAT Gateway when enable_nat_gateway is true."
  }

  validation {
    condition = alltrue([
      for subnet in var.subnets : contains(["Enabled", "Disabled", "NetworkSecurityGroupEnabled", "RouteTableEnabled"], subnet.private_endpoint_policies)
    ])
    error_message = "private_endpoint_policies must be Enabled, Disabled, NetworkSecurityGroupEnabled, or RouteTableEnabled."
  }
}

variable "virtual_network_name" {
  type        = string
  default     = null
  description = "Name of the virtual network"
}

##-----------------------------------------------------------------------------
## Nat Gateway
##-----------------------------------------------------------------------------
variable "nat_gateways" {
  type = list(object({
    name                     = string
    sku_name                 = optional(string, "Standard")
    nat_gateway_idle_timeout = optional(number, 4)
    zones                    = optional(list(string), [])
  }))
  default     = []
  description = "List of NAT Gateways to create"

  validation {
    condition     = length(distinct([for nat_gateway in var.nat_gateways : nat_gateway.name])) == length(var.nat_gateways)
    error_message = "NAT Gateway names must be unique."
  }
}

variable "enable_nat_gateway" {
  type        = bool
  default     = false
  description = "Flag to control nat gateway creation."
}

##-----------------------------------------------------------------------------
## Route Table
##-----------------------------------------------------------------------------
variable "route_tables" {
  type = list(object({
    name                          = string
    bgp_route_propagation_enabled = optional(bool, false)
    routes = optional(list(object({
      name                   = string
      address_prefix         = string
      next_hop_type          = string
      next_hop_in_ip_address = optional(string)
    })), [])
  }))
  default     = []
  description = "List of route tables with their configuration."

  validation {
    condition     = length(distinct([for route_table in var.route_tables : route_table.name])) == length(var.route_tables)
    error_message = "Route table names must be unique."
  }

  validation {
    condition = alltrue(flatten([
      for route_table in var.route_tables : [
        for route in route_table.routes : contains(["VirtualNetworkGateway", "VnetLocal", "Internet", "VirtualAppliance", "None"], route.next_hop_type) && (route.next_hop_type == "VirtualAppliance" ? route.next_hop_in_ip_address != null : route.next_hop_in_ip_address == null)
      ]
    ]))
    error_message = "Routes must use a supported next_hop_type; VirtualAppliance routes require next_hop_in_ip_address and other route types must omit it."
  }
}

variable "enable_route_table" {
  type        = bool
  default     = false
  description = "Flag to control route table creation."
}
