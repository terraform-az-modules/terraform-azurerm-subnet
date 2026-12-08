# Wrapper Module for Terragrunt

This module provides a wrapper around the root module to support creating multiple instances using Terragrunt.

## Usage with Terragrunt

```hcl
terraform {
  source = "git::https://github.com/terraform-az-modules/terraform-azurerm-subnet//wrappers?ref=master"
}

inputs = {
  defaults = {
    environment          = "dev"
    location             = "northeurope"
    resource_group_name  = "rg-example"
    virtual_network_name = "vnet-example"
  }

  items = {
    app = {
      subnets = [{ name = "app-subnet", subnet_prefixes = ["10.0.1.0/24"] }]
    }
    data = {
      environment = "staging"
      subnets     = [{ name = "data-subnet", subnet_prefixes = ["10.0.2.0/24"] }]
    }
  }
}
```

## Inputs

| Name | Description | Type | Default |
|------|-------------|------|---------|
| items | Map of items to create multiple module instances. Each value takes any input of the root module | any | {} |
| defaults | Default values for module instances | any | {} |

## Outputs

| Name | Description |
|------|-------------|
| wrapper | Map of all module instance outputs |
