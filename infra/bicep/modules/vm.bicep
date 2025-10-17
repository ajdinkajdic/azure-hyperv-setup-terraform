@description('Name of the virtual machine')
param vmName string

@description('Location for the virtual machine')
param location string

@description('Size of the virtual machine')
param vmSize string

@description('Admin username')
param adminUsername string

@description('Admin password')
@secure()
param adminPassword string

@description('Network interface IDs')
param nicIds array

@description('OS disk name')
param osDiskName string

@description('Data disk ID')
param dataDiskId string

@description('Storage account URI for boot diagnostics')
param storageAccountUri string

resource vm 'Microsoft.Compute/virtualMachines@2023-09-01' = {
  name: vmName
  location: location
  properties: {
    hardwareProfile: {
      vmSize: vmSize
    }
    osProfile: {
      computerName: vmName
      adminUsername: adminUsername
      adminPassword: adminPassword
    }
    storageProfile: {
      imageReference: {
        publisher: 'MicrosoftWindowsServer'
        offer: 'WindowsServer'
        sku: '2022-datacenter'
        version: 'latest'
      }
      osDisk: {
        name: osDiskName
        caching: 'ReadWrite'
        createOption: 'FromImage'
        managedDisk: {
          storageAccountType: 'Standard_LRS'
        }
      }
      dataDisks: [
        {
          lun: 0
          name: split(dataDiskId, '/')[8]
          createOption: 'Attach'
          caching: 'ReadOnly'
          managedDisk: {
            id: dataDiskId
          }
        }
      ]
    }
    networkProfile: {
      networkInterfaces: [for (nicId, i) in nicIds: {
        id: nicId
        properties: {
          primary: i == 0
        }
      }]
    }
    diagnosticsProfile: {
      bootDiagnostics: {
        enabled: true
        storageUri: storageAccountUri
      }
    }
  }
}

output vmId string = vm.id
output vmName string = vm.name
