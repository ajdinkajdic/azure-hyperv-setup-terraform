@description('Name of the virtual machine')
param vmName string

@description('Location for the extension')
param location string

@description('Script URI')
param scriptUri string

@description('NIC1 IP Address')
param nic1IpAddress string

@description('NIC2 IP Address')
param nic2IpAddress string

@description('Ghosted subnet prefix')
param ghostedSubnetPrefix string

@description('Virtual network prefix')
param virtualNetworkPrefix string

resource vm 'Microsoft.Compute/virtualMachines@2023-09-01' existing = {
  name: vmName
}

resource vmExtensionScript 'Microsoft.Compute/virtualMachines/extensions@2023-09-01' = {
  parent: vm
  name: '${vmName}-vmext-hyperv'
  location: location
  properties: {
    publisher: 'Microsoft.Compute'
    type: 'CustomScriptExtension'
    typeHandlerVersion: '1.9'
    settings: {
      fileUris: [
        scriptUri
      ]
      commandToExecute: 'powershell -ExecutionPolicy Unrestricted -File hvhostsetup.ps1 -NIC1IPAddress ${nic1IpAddress} -NIC2IPAddress ${nic2IpAddress} -GhostedSubnetPrefix ${ghostedSubnetPrefix} -VirtualNetworkPrefix ${virtualNetworkPrefix}'
    }
  }
}

output extensionName string = vmExtensionScript.name
