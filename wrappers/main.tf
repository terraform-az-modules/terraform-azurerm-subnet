module "wrapper" {
  source = "../"

  for_each = var.items

  repository           = try(each.value.repository, var.defaults.repository, "https://github.com/terraform-az-modules/terraform-azure-subnet.git")
  environment          = try(each.value.environment, var.defaults.environment, null)
  label_order          = try(each.value.label_order, var.defaults.label_order, ["name", "environment", "location"])
  managedby            = try(each.value.managedby, var.defaults.managedby, "terraform-az-modules")
  deployment_mode      = try(each.value.deployment_mode, var.defaults.deployment_mode, "terraform")
  extra_tags           = try(each.value.extra_tags, var.defaults.extra_tags, null)
  enable               = try(each.value.enable, var.defaults.enable, true)
  resource_group_name  = try(each.value.resource_group_name, var.defaults.resource_group_name, null)
  location             = try(each.value.location, var.defaults.location, "")
  virtual_network_name = try(each.value.virtual_network_name, var.defaults.virtual_network_name, null)
  subnets              = try(each.value.subnets, var.defaults.subnets, [])
  enable_nat_gateway   = try(each.value.enable_nat_gateway, var.defaults.enable_nat_gateway, false)
  nat_gateways         = try(each.value.nat_gateways, var.defaults.nat_gateways, [])
  enable_route_table   = try(each.value.enable_route_table, var.defaults.enable_route_table, false)
  route_tables         = try(each.value.route_tables, var.defaults.route_tables, [])
}
