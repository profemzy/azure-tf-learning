# Terraform for Azure: Comprehensive Learning Guide for DevOps Engineers

## Learning Path Overview

This guide provides a structured path to master Terraform for Azure, progressing from fundamentals to deploying production-ready AKS clusters. Each module builds upon previous knowledge with hands-on exercises and real-world examples.

---

## Module 1: Terraform Fundamentals (Week 1-2)

### 1.1 Core Concepts and Architecture

**Learning Objectives:**
- Understand Infrastructure as Code principles
- Master Terraform's declarative language (HCL)
- Learn the core workflow: Write → Plan → Apply

**Key Concepts:**
- **Providers**: Plugins that enable Terraform to interact with cloud platforms
- **Resources**: Infrastructure objects you want to create
- **State**: How Terraform tracks your infrastructure
- **Modules**: Reusable components for code organization

**Hands-on Lab 1: Your First Azure Resource**
```hcl
# main.tf
terraform {
  required_version = ">=1.0"
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~>3.0"
    }
  }
}

provider "azurerm" {
  features {}
}

resource "azurerm_resource_group" "main" {
  name     = "rg-terraform-lab"
  location = "East US"
  
  tags = {
    Environment = "Development"
    Project     = "TerraformLearning"
  }
}
```

**Essential Commands:**
```bash
terraform init      # Initialize working directory
terraform plan      # Preview changes
terraform apply     # Apply changes
terraform destroy   # Remove infrastructure
```

### 1.2 State Management Fundamentals

**Remote State Configuration:**
```hcl
terraform {
  backend "azurerm" {
    resource_group_name  = "rg-terraform-state"
    storage_account_name = "stterraformstate"
    container_name       = "tfstate"
    key                  = "terraform.tfstate"
  }
}
```

**Best Practices:**
- Always use remote state for team environments
- Enable state locking to prevent conflicts
- Never manually edit state files
- Implement regular state backups

### 1.3 Variables and Outputs

**Variable Definition:**
```hcl
# variables.tf
variable "resource_group_name" {
  description = "Name of the resource group"
  type        = string
  default     = "rg-default"
}

variable "location" {
  description = "Azure region for resources"
  type        = string
  default     = "East US"
}

variable "tags" {
  description = "Resource tags"
  type        = map(string)
  default     = {}
}
```

**Output Values:**
```hcl
# outputs.tf
output "resource_group_id" {
  description = "ID of the resource group"
  value       = azurerm_resource_group.main.id
}
```

### Module 1 Project: Basic Azure Infrastructure
Create a complete Terraform configuration that provisions:
- Resource group with proper naming convention
- Storage account with lifecycle management
- Virtual network with subnets
- Network security group with rules

---

## Module 2: Azure Provider Deep Dive (Week 3-4)

### 2.1 Authentication Methods

**Service Principal Authentication (Production):**
```bash
# Create service principal
az ad sp create-for-rbac --name "terraform-sp" --role Contributor --scopes /subscriptions/{subscription-id}

# Configure environment variables
export ARM_CLIENT_ID="00000000-0000-0000-0000-000000000000"
export ARM_CLIENT_SECRET="00000000-0000-0000-0000-000000000000"
export ARM_SUBSCRIPTION_ID="00000000-0000-0000-0000-000000000000"
export ARM_TENANT_ID="00000000-0000-0000-0000-000000000000"
```

**OIDC Authentication (CI/CD):**
```yaml
# GitHub Actions example
- uses: azure/login@v1
  with:
    client-id: ${{ secrets.AZURE_CLIENT_ID }}
    tenant-id: ${{ secrets.AZURE_TENANT_ID }}
    subscription-id: ${{ secrets.AZURE_SUBSCRIPTION_ID }}
```

### 2.2 Azure-Specific Patterns

**Resource Naming Convention:**
```hcl
locals {
  naming_prefix = "${var.project}-${var.environment}-${var.location_short}"
  
  resource_names = {
    resource_group = "rg-${local.naming_prefix}"
    vnet          = "vnet-${local.naming_prefix}"
    subnet        = "snet-${local.naming_prefix}"
    nsg           = "nsg-${local.naming_prefix}"
  }
}
```

**Tagging Strategy:**
```hcl
locals {
  common_tags = {
    Environment  = var.environment
    Project      = var.project
    ManagedBy    = "Terraform"
    CreatedOn    = formatdate("YYYY-MM-DD", timestamp())
    CostCenter   = var.cost_center
  }
}
```

### 2.3 Virtual Network Architecture

**Hub-Spoke Network Pattern:**
```hcl
# Hub VNet
resource "azurerm_virtual_network" "hub" {
  name                = "${local.naming_prefix}-hub-vnet"
  address_space       = ["10.0.0.0/16"]
  location            = azurerm_resource_group.hub.location
  resource_group_name = azurerm_resource_group.hub.name
}

# Spoke VNet
resource "azurerm_virtual_network" "spoke" {
  name                = "${local.naming_prefix}-spoke-vnet"
  address_space       = ["10.1.0.0/16"]
  location            = azurerm_resource_group.spoke.location
  resource_group_name = azurerm_resource_group.spoke.name
}

# VNet Peering
resource "azurerm_virtual_network_peering" "hub_to_spoke" {
  name                      = "peer-hub-to-spoke"
  resource_group_name       = azurerm_resource_group.hub.name
  virtual_network_name      = azurerm_virtual_network.hub.name
  remote_virtual_network_id = azurerm_virtual_network.spoke.id
  
  allow_virtual_network_access = true
  allow_forwarded_traffic      = true
}
```

### Module 2 Project: Enterprise Network Foundation
Build a multi-region network architecture with:
- Hub-spoke topology
- Network security groups with application rules
- Azure Firewall or NVA
- Private DNS zones

---

## Module 3: Security and Production Practices (Week 5-6)

### 3.1 Secrets Management with Key Vault

**Key Vault Integration:**
```hcl
resource "azurerm_key_vault" "main" {
  name                = "kv-${local.naming_prefix}"
  location            = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main.name
  tenant_id           = data.azurerm_client_config.current.tenant_id
  sku_name           = "standard"
  
  purge_protection_enabled = true
  
  access_policy {
    tenant_id = data.azurerm_client_config.current.tenant_id
    object_id = data.azurerm_client_config.current.object_id
    
    secret_permissions = ["Get", "List", "Set", "Delete"]
  }
}

# Using secrets from Key Vault
data "azurerm_key_vault_secret" "db_password" {
  name         = "database-password"
  key_vault_id = azurerm_key_vault.main.id
}
```

### 3.2 Security Scanning Integration

**Pre-commit Configuration:**
```yaml
# .pre-commit-config.yaml
repos:
  - repo: https://github.com/aquasecurity/tfsec
    rev: v1.28.0
    hooks:
      - id: tfsec
  - repo: https://github.com/bridgecrewio/checkov
    rev: 2.3.0
    hooks:
      - id: checkov
```

**CI/CD Pipeline Security:**
```yaml
# azure-pipelines.yml
- task: Bash@3
  displayName: 'Run Security Scans'
  inputs:
    targetType: 'inline'
    script: |
      tfsec . --format json --out tfsec-results.json
      checkov -d . --framework terraform --output json
```

### 3.3 Module Design Patterns

**Reusable Module Structure:**
```
modules/
├── azure-vm/
│   ├── main.tf
│   ├── variables.tf
│   ├── outputs.tf
│   ├── versions.tf
│   └── README.md
└── azure-aks/
    ├── main.tf
    ├── variables.tf
    ├── outputs.tf
    └── examples/
```

**Module Example:**
```hcl
# modules/azure-vm/main.tf
resource "azurerm_linux_virtual_machine" "main" {
  name                = var.vm_name
  location            = var.location
  resource_group_name = var.resource_group_name
  size                = var.vm_size
  
  admin_username = var.admin_username
  
  admin_ssh_key {
    username   = var.admin_username
    public_key = var.ssh_public_key
  }
  
  os_disk {
    caching              = "ReadWrite"
    storage_account_type = var.storage_account_type
  }
  
  source_image_reference {
    publisher = var.image_publisher
    offer     = var.image_offer
    sku       = var.image_sku
    version   = var.image_version
  }
  
  lifecycle {
    ignore_changes = [admin_ssh_key]
  }
}
```

### Module 3 Project: Secure Application Infrastructure
Deploy a secure application environment with:
- Key Vault for secrets management
- Private endpoints for storage and databases
- Network security with Azure Firewall
- Monitoring and logging configuration

---

## Module 4: Container Infrastructure (Week 7-8)

### 4.1 Azure Container Registry

**ACR with Private Endpoint:**
```hcl
resource "azurerm_container_registry" "main" {
  name                = "acr${replace(local.naming_prefix, "-", "")}"
  resource_group_name = azurerm_resource_group.main.name
  location            = azurerm_resource_group.main.location
  sku                 = "Premium"
  admin_enabled       = false
  
  network_rule_set {
    default_action = "Deny"
  }
}

resource "azurerm_private_endpoint" "acr" {
  name                = "pe-${azurerm_container_registry.main.name}"
  location            = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main.name
  subnet_id           = azurerm_subnet.private_endpoints.id
  
  private_service_connection {
    name                           = "psc-acr"
    private_connection_resource_id = azurerm_container_registry.main.id
    subresource_names              = ["registry"]
    is_manual_connection           = false
  }
}
```

### 4.2 Container Instances and App Services

**Container Instance Deployment:**
```hcl
resource "azurerm_container_group" "main" {
  name                = "ci-${local.naming_prefix}"
  location            = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main.name
  ip_address_type     = "Private"
  subnet_ids          = [azurerm_subnet.containers.id]
  os_type             = "Linux"
  
  container {
    name   = "app"
    image  = "${azurerm_container_registry.main.login_server}/myapp:latest"
    cpu    = "0.5"
    memory = "1.5"
    
    ports {
      port     = 443
      protocol = "TCP"
    }
  }
  
  image_registry_credential {
    server   = azurerm_container_registry.main.login_server
    username = azurerm_container_registry.main.admin_username
    password = azurerm_container_registry.main.admin_password
  }
}
```

### Module 4 Project: Container Platform Foundation
Build a container platform with:
- Azure Container Registry with geo-replication
- Container instances for lightweight workloads
- App Service with container deployment
- Application Gateway for ingress

---

## Module 5: AKS - Production Deployment (Week 9-10)

### 5.1 AKS Cluster Foundation

**Production-Ready AKS Configuration:**
```hcl
resource "azurerm_kubernetes_cluster" "main" {
  name                = "aks-${local.naming_prefix}"
  location            = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main.name
  dns_prefix          = "aks-${local.naming_prefix}"
  kubernetes_version  = "1.28.3"
  
  # Enable private cluster
  private_cluster_enabled = true
  
  # System node pool
  default_node_pool {
    name                = "system"
    node_count          = 3
    vm_size             = "Standard_D4s_v3"
    type                = "VirtualMachineScaleSets"
    availability_zones  = ["1", "2", "3"]
    enable_auto_scaling = true
    min_count          = 3
    max_count          = 5
    max_pods           = 30
    os_disk_size_gb    = 100
    vnet_subnet_id     = azurerm_subnet.aks_system.id
    
    upgrade_settings {
      max_surge = "10%"
    }
  }
  
  # Identity
  identity {
    type = "SystemAssigned"
  }
  
  # Network configuration
  network_profile {
    network_plugin      = "azure"
    network_plugin_mode = "overlay"
    network_policy      = "azure"
    load_balancer_sku   = "standard"
    service_cidr        = "10.0.0.0/16"
    dns_service_ip      = "10.0.0.10"
    pod_cidr           = "192.168.0.0/16"
  }
  
  # Azure AD integration
  azure_active_directory_role_based_access_control {
    managed                = true
    admin_group_object_ids = [var.aks_admin_group_id]
    azure_rbac_enabled     = true
  }
  
  # Monitoring
  oms_agent {
    log_analytics_workspace_id      = azurerm_log_analytics_workspace.main.id
    msi_auth_for_monitoring_enabled = true
  }
  
  # Key Vault integration
  key_vault_secrets_provider {
    secret_rotation_enabled  = true
    secret_rotation_interval = "2m"
  }
  
  # Workload identity
  workload_identity_enabled = true
  oidc_issuer_enabled      = true
  
  lifecycle {
    prevent_destroy = true
  }
}
```

### 5.2 Node Pool Management

**User Node Pools:**
```hcl
# General purpose node pool
resource "azurerm_kubernetes_cluster_node_pool" "user" {
  name                  = "user"
  kubernetes_cluster_id = azurerm_kubernetes_cluster.main.id
  vm_size              = "Standard_D8s_v3"
  node_count           = 2
  availability_zones   = ["1", "2", "3"]
  enable_auto_scaling  = true
  min_count           = 2
  max_count           = 20
  vnet_subnet_id      = azurerm_subnet.aks_user.id
  
  node_labels = {
    "workload-type" = "general"
  }
}

# GPU node pool
resource "azurerm_kubernetes_cluster_node_pool" "gpu" {
  name                  = "gpu"
  kubernetes_cluster_id = azurerm_kubernetes_cluster.main.id
  vm_size              = "Standard_NC6s_v3"
  node_count           = 0
  enable_auto_scaling  = true
  min_count           = 0
  max_count           = 5
  
  node_taints = [
    "sku=gpu:NoSchedule"
  ]
  
  node_labels = {
    "workload-type" = "gpu"
  }
}

# Spot instance node pool
resource "azurerm_kubernetes_cluster_node_pool" "spot" {
  name                  = "spot"
  kubernetes_cluster_id = azurerm_kubernetes_cluster.main.id
  vm_size              = "Standard_D4s_v3"
  priority             = "Spot"
  eviction_policy      = "Delete"
  spot_max_price       = -1
  node_count           = 0
  enable_auto_scaling  = true
  min_count           = 0
  max_count           = 10
  
  node_labels = {
    "kubernetes.azure.com/scalesetpriority" = "spot"
  }
  
  node_taints = [
    "kubernetes.azure.com/scalesetpriority=spot:NoSchedule"
  ]
}
```

### 5.3 AKS Integrations

**Container Registry Integration:**
```hcl
resource "azurerm_role_assignment" "aks_acr_pull" {
  scope                = azurerm_container_registry.main.id
  role_definition_name = "AcrPull"
  principal_id         = azurerm_kubernetes_cluster.main.kubelet_identity[0].object_id
}
```

**Application Gateway Ingress Controller:**
```hcl
resource "azurerm_kubernetes_cluster" "main" {
  # ... other configuration
  
  ingress_application_gateway {
    gateway_id = azurerm_application_gateway.main.id
  }
}
```

**Azure Monitor and Grafana:**
```hcl
resource "azurerm_monitor_workspace" "main" {
  name                = "amw-${local.naming_prefix}"
  resource_group_name = azurerm_resource_group.main.name
  location            = azurerm_resource_group.main.location
}

resource "azurerm_dashboard_grafana" "main" {
  name                              = "grafana-${local.naming_prefix}"
  resource_group_name               = azurerm_resource_group.main.name
  location                          = azurerm_resource_group.main.location
  api_key_enabled                   = true
  deterministic_outbound_ip_enabled = true
  public_network_access_enabled     = false
  
  azure_monitor_workspace_integrations {
    resource_id = azurerm_monitor_workspace.main.id
  }
}
```

### Module 5 Project: Production AKS Platform
Deploy a complete AKS platform with:
- Multi-node pool configuration
- Azure AD integration and RBAC
- Private cluster with private endpoints
- Monitoring with Azure Monitor and Grafana
- GitOps integration (Flux or ArgoCD)

---

## Module 6: Advanced Patterns and Multi-Region (Week 11-12)

### 6.1 Multi-Region AKS Deployment

**Regional Deployment Module:**
```hcl
# main.tf
locals {
  regions = {
    primary = {
      location = "East US"
      short    = "eus"
    }
    secondary = {
      location = "West US 2"
      short    = "wus2"
    }
  }
}

module "aks_primary" {
  source = "./modules/aks-regional"
  
  region              = local.regions.primary
  environment         = var.environment
  kubernetes_version  = var.kubernetes_version
  
  node_pools = {
    system = {
      vm_size    = "Standard_D4s_v3"
      node_count = 3
    }
    user = {
      vm_size    = "Standard_D8s_v3"
      node_count = 2
    }
  }
}

module "aks_secondary" {
  source = "./modules/aks-regional"
  
  region              = local.regions.secondary
  environment         = var.environment
  kubernetes_version  = var.kubernetes_version
  
  node_pools = {
    system = {
      vm_size    = "Standard_D4s_v3"
      node_count = 3
    }
    user = {
      vm_size    = "Standard_D8s_v3"
      node_count = 2
    }
  }
}
```

**Global Load Balancing:**
```hcl
resource "azurerm_cdn_frontdoor_profile" "main" {
  name                = "fd-${local.naming_prefix}-global"
  resource_group_name = azurerm_resource_group.global.name
  sku_name           = "Standard_AzureFrontDoor"
}

resource "azurerm_cdn_frontdoor_origin_group" "main" {
  name                     = "aks-origin-group"
  cdn_frontdoor_profile_id = azurerm_cdn_frontdoor_profile.main.id
  
  load_balancing {
    additional_latency_in_milliseconds = 50
    sample_size                        = 4
    successful_samples_required        = 3
  }
  
  health_probe {
    path                = "/health"
    request_type        = "GET"
    protocol            = "Https"
    interval_in_seconds = 100
  }
}
```

### 6.2 GitOps and CI/CD Integration

**Flux v2 Bootstrap:**
```hcl
resource "kubernetes_namespace" "flux_system" {
  metadata {
    name = "flux-system"
  }
}

resource "helm_release" "flux" {
  name       = "flux2"
  repository = "https://fluxcd-community.github.io/helm-charts"
  chart      = "flux2"
  namespace  = kubernetes_namespace.flux_system.metadata[0].name
  
  set {
    name  = "gitRepository.url"
    value = var.git_repository_url
  }
  
  set {
    name  = "gitRepository.branch"
    value = var.git_branch
  }
}
```

**GitHub Actions Workflow:**
```yaml
name: Terraform AKS Deployment

on:
  push:
    branches: [main]
  pull_request:
    branches: [main]

env:
  ARM_USE_OIDC: true
  ARM_CLIENT_ID: ${{ secrets.AZURE_CLIENT_ID }}
  ARM_SUBSCRIPTION_ID: ${{ secrets.AZURE_SUBSCRIPTION_ID }}
  ARM_TENANT_ID: ${{ secrets.AZURE_TENANT_ID }}

jobs:
  terraform:
    runs-on: ubuntu-latest
    permissions:
      id-token: write
      contents: read
      
    steps:
    - uses: actions/checkout@v3
    
    - name: Azure Login
      uses: azure/login@v1
      with:
        client-id: ${{ secrets.AZURE_CLIENT_ID }}
        tenant-id: ${{ secrets.AZURE_TENANT_ID }}
        subscription-id: ${{ secrets.AZURE_SUBSCRIPTION_ID }}
    
    - name: Setup Terraform
      uses: hashicorp/setup-terraform@v2
      with:
        terraform_version: 1.6.0
    
    - name: Terraform Init
      run: terraform init
    
    - name: Terraform Validate
      run: terraform validate
    
    - name: Run Security Scans
      run: |
        tfsec . --format sarif --out tfsec.sarif
        checkov -d . --framework terraform --output sarif
    
    - name: Terraform Plan
      run: terraform plan -out=tfplan
    
    - name: Terraform Apply
      if: github.ref == 'refs/heads/main'
      run: terraform apply -auto-approve tfplan
```

### Module 6 Final Project: Enterprise AKS Platform
Build a complete enterprise platform with:
- Multi-region AKS clusters with failover
- GitOps deployment with Flux or ArgoCD
- Complete observability stack
- Disaster recovery procedures
- Cost optimization with Spot instances

---

## Troubleshooting Guide

### Common Issues and Solutions

**State Lock Errors:**
```bash
# Force unlock if needed
terraform force-unlock <LOCK_ID>

# Check who holds the lock
az storage blob show \
  --container-name tfstate \
  --name terraform.tfstate \
  --account-name <storage_account>
```

**Authentication Issues:**
```bash
# Verify service principal
az ad sp show --id $ARM_CLIENT_ID

# Test authentication
az login --service-principal \
  -u $ARM_CLIENT_ID \
  -p $ARM_CLIENT_SECRET \
  --tenant $ARM_TENANT_ID
```

**Resource Already Exists:**
```bash
# Import existing resource
terraform import azurerm_resource_group.main /subscriptions/<sub-id>/resourceGroups/<rg-name>
```

### Performance Optimization

**Parallelism:**
```bash
# Increase parallelism for faster deployments
terraform apply -parallelism=20
```

**Targeted Applies:**
```bash
# Apply specific resources only
terraform apply -target=azurerm_kubernetes_cluster.main
```

---

## Best Practices Summary

### Security
- Use OIDC authentication for CI/CD
- Store secrets in Azure Key Vault
- Enable private endpoints for all services
- Implement least privilege access
- Regular security scanning with multiple tools

### Operations
- Use remote state with locking
- Implement comprehensive tagging
- Monitor costs with Infracost
- Use workspaces for environment separation
- Automate everything with CI/CD

### Architecture
- Design modular, reusable components
- Implement proper naming conventions
- Use Azure Verified Modules when available
- Plan for disaster recovery
- Document infrastructure decisions

### Team Collaboration
- Use Git for version control
- Implement code review processes
- Share modules via private registry
- Regular knowledge sharing sessions
- Maintain runbooks for operations

---

## Continuing Education

### Resources
- [Microsoft Learn Terraform Path](https://learn.microsoft.com/training/paths/terraform-fundamentals/)
- [HashiCorp Developer Portal](https://developer.hashicorp.com/terraform)
- [Azure Terraform Community](https://aka.ms/AzureTerraform)
- [Azure Verified Modules](https://azure.github.io/Azure-Verified-Modules/)

### Certifications
- HashiCorp Certified: Terraform Associate (003)
- Microsoft Azure Administrator Associate
- Certified Kubernetes Administrator (CKA)

### Community
- Join Azure Terraform Slack: https://aka.ms/joinaztfslack
- Follow #terraform and #azure hashtags
- Contribute to open source modules
- Attend HashiTalks and Azure community events

This learning guide provides a structured path to mastering Terraform for Azure with a focus on AKS. Each module builds essential skills through hands-on practice, leading to the ability to deploy and manage production-grade Kubernetes infrastructure on Azure.