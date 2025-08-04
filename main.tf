
terraform {
  required_version = ">=1.0"
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~>4.0"
    }
  }
}

provider "azurerm" {
  features {}
  subscription_id = var.subscription_id
}


resource "azurerm_resource_group" "main" {
  name     = "rg-terraform-lab"
  location = "East US"
  
  tags = {
    Environment = "Development"
    Project     = "TerraformLearning"
  }
}
