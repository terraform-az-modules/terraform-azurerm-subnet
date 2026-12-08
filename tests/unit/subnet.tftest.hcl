# Unit tests with a mocked azurerm provider: no Azure credentials needed.
# Run: terraform init -backend=false && terraform test -test-directory=tests/unit

mock_provider "azurerm" {
  mock_resource "azurerm_subnet" {
    defaults = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/virtualNetworks/vnet-test/subnets/snet-test"
    }
  }

  mock_resource "azurerm_route_table" {
    defaults = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/routeTables/rt-test"
    }
  }

  mock_resource "azurerm_nat_gateway" {
    defaults = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/natGateways/ng-test"
    }
  }

  mock_resource "azurerm_public_ip" {
    defaults = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/publicIPAddresses/pip-test"
    }
  }
}

variables {
  environment          = "test"
  location             = "northeurope"
  resource_group_name  = "rg-test"
  virtual_network_name = "vnet-test"
}

run "subnet_with_service_endpoints" {
  command = apply

  variables {
    subnets = [
      {
        name              = "snet-app"
        subnet_prefixes   = ["10.0.1.0/24"]
        service_endpoints = ["Microsoft.Storage", "Microsoft.KeyVault"]
      },
      {
        name            = "snet-plain"
        subnet_prefixes = ["10.0.2.0/24"]
      }
    ]
  }

  assert {
    condition     = length(azurerm_subnet.subnet) == 2
    error_message = "Expected two subnets."
  }

  assert {
    condition     = toset([for e in azurerm_subnet.subnet["snet-app"].service_endpoint : e.service]) == toset(["Microsoft.Storage", "Microsoft.KeyVault"])
    error_message = "service_endpoints must map to one service_endpoint block each."
  }

  assert {
    condition     = length(azurerm_subnet.subnet["snet-plain"].service_endpoint) == 0
    error_message = "A subnet without service_endpoints must have no service_endpoint blocks."
  }

  assert {
    condition     = azurerm_subnet.subnet["snet-app"].address_prefixes == tolist(["10.0.1.0/24"])
    error_message = "address_prefixes must come from subnet_prefixes."
  }

  assert {
    condition     = output.subnet_names["snet-app"] == "snet-app"
    error_message = "subnet_names output is wrong."
  }

  assert {
    condition     = length(module.route_table) == 0 && length(module.nat_gateway) == 0
    error_message = "Route table and NAT gateway must be off by default."
  }
}

run "subnet_with_route_table_and_nat_gateway" {
  command = apply

  variables {
    enable_route_table = true
    route_tables = [
      {
        name   = "rt1"
        routes = [{ name = "default", address_prefix = "0.0.0.0/0", next_hop_type = "Internet" }]
      }
    ]
    enable_nat_gateway = true
    nat_gateways       = [{ name = "ng1" }]
    subnets = [
      {
        name             = "snet-egress"
        subnet_prefixes  = ["10.0.3.0/24"]
        route_table_name = "rt1"
        nat_gateway_name = "ng1"
      }
    ]
  }

  assert {
    condition     = length(azurerm_subnet_route_table_association.main) == 1
    error_message = "Expected one route table association."
  }

  assert {
    condition     = length(azurerm_subnet_nat_gateway_association.subnet_assoc) == 1
    error_message = "Expected one NAT gateway association."
  }

  assert {
    condition     = output.route_table_ids["rt1"] == azurerm_subnet_route_table_association.main["snet-egress"].route_table_id
    error_message = "Association must use the module's route table."
  }
}

run "disabled_module_creates_nothing" {
  command = plan

  variables {
    enable  = false
    subnets = [{ name = "snet-off", subnet_prefixes = ["10.0.4.0/24"] }]
  }

  assert {
    condition     = length(azurerm_subnet.subnet) == 0
    error_message = "enable = false must create no subnets."
  }
}
