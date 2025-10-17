@description('Prefix for resource naming')
param prefix string

@description('Virtual network name')
param vnetName string

@description('Address spaces for the virtual network')
param addressSpaces array

@description('Virtual machine name')
param vmName string

@description('Subnets configuration')
param subnets array

@description('Ghosted subnet address prefix')
param ghostedSubnetAddressPrefix string

@description('NSG rules configuration')
param nsgRules object

@description('DSC configuration URI')
param dscInstallWindowsFeaturesUri string

@description('HV Host setup script URI')
param hvHostSetupScriptUri string

@description('Location for all resources')
param location string

@secure()
@description('Admin password for the virtual machine')
param vmpassword string

var uniqueNsgNames = union(map(subnets, subnet => subnet.nsgName), [])

// Network Security Groups - Create first
module nsgModule 'nsg.bicep' = [for nsgName in uniqueNsgNames: {
  name: 'nsg-${nsgName}-deployment'
  params: {
    nsgName: '${vmName}-${nsgName}'
    location: location
    securityRules: contains(nsgRules, nsgName) ? nsgRules[nsgName] : []
  }
}]

// Route Table - Create before VNet
module routeTableModule 'routetable.bicep' = {
  name: 'routetable-deployment'
  params: {
    routeTableName: 'udr-${vnetName}-azurevms'
    location: location
    routes: [
      {
        name: 'Nested-VMs'
        addressPrefix: ghostedSubnetAddressPrefix
        nextHopType: 'VirtualAppliance'
        nextHopIpAddress: '172.100.1.4'
      }
    ]
  }
}

// Virtual Network with NSG and Route Table references
resource vnet 'Microsoft.Network/virtualNetworks@2023-11-01' = {
  name: vnetName
  location: location
  properties: {
    addressSpace: {
      addressPrefixes: addressSpaces
    }
    subnets: [
      {
        name: subnets[0].name
        properties: {
          addressPrefix: subnets[0].addressPrefix
          networkSecurityGroup: {
            id: nsgModule[indexOf(uniqueNsgNames, subnets[0].nsgName)].outputs.nsgId
          }
        }
      }
      {
        name: subnets[1].name
        properties: {
          addressPrefix: subnets[1].addressPrefix
          networkSecurityGroup: {
            id: nsgModule[indexOf(uniqueNsgNames, subnets[1].nsgName)].outputs.nsgId
          }
        }
      }
      {
        name: subnets[2].name
        properties: {
          addressPrefix: subnets[2].addressPrefix
          networkSecurityGroup: {
            id: nsgModule[indexOf(uniqueNsgNames, subnets[2].nsgName)].outputs.nsgId
          }
        }
      }
      {
        name: subnets[3].name
        properties: {
          addressPrefix: subnets[3].addressPrefix
          networkSecurityGroup: {
            id: nsgModule[indexOf(uniqueNsgNames, subnets[3].nsgName)].outputs.nsgId
          }
          routeTable: {
            id: routeTableModule.outputs.routeTableId
          }
        }
      }
    ]
  }
  dependsOn: [
    nsgModule
  ]
}

// Public IP
module publicIpModule 'publicip.bicep' = {
  name: 'publicip-deployment'
  params: {
    publicIpName: '${vmName}-ip'
    location: location
  }
}

// Network Interface - Primary
resource nicPrimary 'Microsoft.Network/networkInterfaces@2023-11-01' = {
  name: '${vmName}-nic-primary'
  location: location
  properties: {
    enableAcceleratedNetworking: false
    ipConfigurations: [
      {
        name: 'ipconfig1'
        properties: {
          primary: true
          subnet: {
            id: vnet.properties.subnets[0].id
          }
          privateIPAllocationMethod: 'Static'
          privateIPAddress: '172.100.0.4'
          publicIPAddress: {
            id: publicIpModule.outputs.publicIpId
          }
        }
      }
    ]
  }
}

// Network Interface - Secondary
resource nicSecondary 'Microsoft.Network/networkInterfaces@2023-11-01' = {
  name: '${vmName}-nic-secondary'
  location: location
  properties: {
    enableAcceleratedNetworking: true
    ipConfigurations: [
      {
        name: 'ipconfig1'
        properties: {
          primary: true
          subnet: {
            id: vnet.properties.subnets[1].id
          }
          privateIPAllocationMethod: 'Static'
          privateIPAddress: '172.100.1.4'
        }
      }
    ]
  }
}

// Storage Account for boot diagnostics
module storageModule 'storage.bicep' = {
  name: 'storage-deployment'
  params: {
    storageAccountName: replace('${prefix}-diag', '-', '')
    location: location
  }
}

// Managed Disk
module diskModule 'disk.bicep' = {
  name: 'disk-deployment'
  params: {
    diskName: '${vmName}-disk1'
    location: location
    diskSizeGB: 1024
  }
}

// Virtual Machine
module vmModule 'vm.bicep' = {
  name: 'vm-deployment'
  params: {
    vmName: vmName
    location: location
    vmSize: 'Standard_E16_v3'
    adminUsername: 'adminuser'
    adminPassword: vmpassword
    nicIds: [
      nicPrimary.id
      nicSecondary.id
    ]
    osDiskName: '${vmName}-os'
    dataDiskId: diskModule.outputs.diskId
    storageAccountUri: storageModule.outputs.primaryBlobEndpoint
  }
}

// VM Extension - DSC
module vmExtensionDscModule 'vm-extension-dsc.bicep' = {
  name: 'vm-extension-dsc-deployment'
  params: {
    vmName: vmName
    location: location
    dscUri: dscInstallWindowsFeaturesUri
  }
  dependsOn: [
    vmModule
  ]
}

// VM Extension - Custom Script
module vmExtensionScriptModule 'vm-extension-script.bicep' = {
  name: 'vm-extension-script-deployment'
  params: {
    vmName: vmName
    location: location
    scriptUri: hvHostSetupScriptUri
    nic1IpAddress: '172.100.0.4'
    nic2IpAddress: '172.100.1.4'
    ghostedSubnetPrefix: ghostedSubnetAddressPrefix
    virtualNetworkPrefix: addressSpaces[0]
  }
  dependsOn: [
    vmModule
    vmExtensionDscModule
  ]
}

output publicIpAddress string = publicIpModule.outputs.publicIpAddress
output vmId string = vmModule.outputs.vmId
