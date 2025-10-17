# Azure Migration Environment - Bicep Deployment

This directory contains the Bicep infrastructure-as-code templates translated from Terraform.

## Structure

- `main.bicep` - Main deployment template (subscription scope)
- `main.bicepparam` - Parameters file
- `modules/` - Modular Bicep templates for individual resources
  - `vnet.bicep` - Virtual Network
  - `nsg.bicep` - Network Security Groups
  - `publicip.bicep` - Public IP Address
  - `nic.bicep` - Network Interfaces
  - `subnet-nsg-association.bicep` - Subnet NSG Associations
  - `routetable.bicep` - Route Table
  - `subnet-routetable-association.bicep` - Subnet Route Table Associations
  - `storage.bicep` - Storage Account
  - `disk.bicep` - Managed Disk
  - `vm.bicep` - Virtual Machine
  - `vm-extension-dsc.bicep` - DSC Extension
  - `vm-extension-script.bicep` - Custom Script Extension
  - `resources.bicep` - Resource group scoped resources module

## Deployment

### Prerequisites

- Azure CLI installed
- Authenticated to Azure (`az login`)
- Appropriate permissions to create resources at subscription scope

### Deploy using Azure CLI

```powershell
# Set the VM password as an environment variable
$env:VM_PASSWORD = "demo!pass123"

# Deploy to Azure
az deployment sub create `
  --location swedencentral `
  --template-file main.bicep `
  --parameters main.bicepparam
```

### Deploy with custom parameters

You can override parameters at deployment time:

```powershell
az deployment sub create `
  --location swedencentral `
  --template-file main.bicep `
  --parameters main.bicepparam `
  --parameters location=westeurope `
  --parameters vmpassword="$env:VM_PASSWORD"
```

### What gets deployed

This template creates:

1. **Resource Group** - `crgar-migr-rg`
2. **Virtual Network** - with 4 subnets (nat, hypervlan, ghosted, azurevms)
3. **Network Security Groups** - with RDP rules for nat and hyperv subnets
4. **Public IP Address** - Static IP for external access
5. **Network Interfaces** - Primary and secondary NICs
6. **Route Table** - For routing nested VM traffic
7. **Storage Account** - For boot diagnostics
8. **Managed Disk** - 1TB data disk
9. **Windows Virtual Machine** - Standard_E16_v3 with Windows Server 2022
10. **VM Extensions** - DSC for Windows features and Custom Script for Hyper-V setup

## Comparison with Terraform

### Key Differences

1. **Scope**: Bicep deployment uses subscription scope for resource group creation
2. **Modularity**: Resources are organized into separate module files
3. **Syntax**: Bicep uses more concise syntax with built-in functions
4. **State Management**: No separate state file needed (managed by Azure)
5. **Safe Access Operator**: Bicep uses `.?` for safe property access

### Parameters

All Terraform variables have been converted to Bicep parameters:

| Terraform Variable | Bicep Parameter | Default |
|-------------------|-----------------|---------|
| `company_code` | `companyCode` | `''` |
| `instance_number` | `instanceNumber` | `1` |
| `artifacts_location` | `artifactsLocation` | GitHub URL |
| `location` | `location` | `swedencentral` |
| `hostvmsize` | `hostvmsize` | `Standard_D4s_v3` |
| `vmpassword` | `vmpassword` | (required, secure) |

## Notes

- The deployment is subscription-scoped to create the resource group
- All resources are deployed in a modular fashion for better maintainability
- Boot diagnostics storage account name is sanitized (hyphens removed)
- VM extensions have dependencies to ensure proper installation order
- Custom timeouts from Terraform are not directly supported in Bicep but handled by Azure Resource Manager

## Troubleshooting

If you encounter errors:

1. Verify you're authenticated: `az account show`
2. Check you have the correct subscription: `az account set --subscription <subscription-id>`
3. Ensure the VM password meets Azure complexity requirements
4. Check that the artifacts location URLs are accessible
