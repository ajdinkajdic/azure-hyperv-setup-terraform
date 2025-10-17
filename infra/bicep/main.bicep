@description('The base URI where artifacts required by this template are located including a trailing \'/\'')
param artifactsLocation string = 'https://raw.githubusercontent.com/crgarcia12/migrate-modernize-lab/main/'

@description('Location for all resources.')
param location string = 'swedencentral'

@description('Size of the Host Virtual Machine')
@allowed([
  'Standard_D2_v3'
  'Standard_D4_v3'
  'Standard_D8_v3'
  'Standard_D16_v3'
  'Standard_D32_v3'
  'Standard_D2s_v3'
  'Standard_D4s_v3'
  'Standard_D8s_v3'
  'Standard_D16s_v3'
  'Standard_D32s_v3'
  'Standard_D64_v3'
  'Standard_E2_v3'
  'Standard_E4_v3'
  'Standard_E8_v3'
  'Standard_E16_v3'
  'Standard_E32_v3'
  'Standard_E64_v3'
  'Standard_D64s_v3'
  'Standard_E2s_v3'
  'Standard_E4s_v3'
  'Standard_E8s_v3'
  'Standard_E16s_v3'
  'Standard_E32s_v3'
  'Standard_E64s_v3'
])
param hostvmsize string = 'Standard_D4s_v3'

@secure()
@description('Admin password for the virtual machine')
param vmpassword string

targetScope = 'subscription'

// Variables (equivalent to locals in Terraform)
var prefix = 'crgar-mig'
var vnetName = '${prefix}-vnet'
var addressSpaces = ['172.100.0.0/17']
var vmName = '${prefix}-vm'
var rgName = '${prefix}-rg'

var subnets = [
  { name: 'nat', addressPrefix: '172.100.0.0/24', nsgName: 'nat-nsg', privateIp: '172.100.0.4' }
  { name: 'hypervlan', addressPrefix: '172.100.1.0/24', nsgName: 'hyperv-nsg', privateIp: '172.100.1.4' }
  { name: 'ghosted', addressPrefix: '172.100.2.0/24', nsgName: 'ghosted-nsg', privateIp: '' }
  { name: 'azurevms', addressPrefix: '172.100.3.0/24', nsgName: 'azurevms-nsg', privateIp: '' }
]

var ghostedSubnetAddressPrefix = subnets[2].addressPrefix

var nsgRules = {
  'nat-nsg': [
    {
      name: 'RDP'
      priority: 100
      direction: 'Inbound'
      access: 'Allow'
      protocol: 'Tcp'
      sourcePortRange: '*'
      destinationPortRange: '3389'
      sourceAddressPrefix: '*'
      destinationAddressPrefix: '172.100.0.4'
    }
  ]
  'hyperv-nsg': [
    {
      name: 'RDP'
      priority: 100
      direction: 'Inbound'
      access: 'Allow'
      protocol: 'Tcp'
      sourcePortRange: '*'
      destinationPortRange: '3389'
      sourceAddressPrefix: '*'
      destinationAddressPrefix: '172.100.1.4'
    }
  ]
  'ghosted-nsg': []
  'azurevms-nsg': []
}

var dscInstallWindowsFeaturesUri = '${artifactsLocation}scripts/dscinstallwindowsfeatures.zip'
var hvHostSetupScriptUri = '${artifactsLocation}scripts/hvhostsetup.ps1'

// Resource Group
resource rg 'Microsoft.Resources/resourceGroups@2024-03-01' = {
  name: rgName
  location: location
}

// Deploy all resources into the resource group
module resourcesModule 'modules/resources.bicep' = {
  name: 'resources-deployment'
  scope: rg
  params: {
    prefix: prefix
    vnetName: vnetName
    addressSpaces: addressSpaces
    vmName: vmName
    subnets: subnets
    ghostedSubnetAddressPrefix: ghostedSubnetAddressPrefix
    nsgRules: nsgRules
    dscInstallWindowsFeaturesUri: dscInstallWindowsFeaturesUri
    hvHostSetupScriptUri: hvHostSetupScriptUri
    location: location
    vmpassword: vmpassword
  }
}

// Outputs
output resourceGroupName string = rg.name
output vmName string = vmName
output publicIpAddress string = resourcesModule.outputs.publicIpAddress
