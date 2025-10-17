@description('Name of the network interface')
param nicName string

@description('Location for the network interface')
param location string

@description('Subnet ID for the network interface')
param subnetId string

@description('Private IP address')
param privateIpAddress string

@description('Public IP address ID (optional)')
param publicIpAddressId string = ''

@description('Enable accelerated networking')
param acceleratedNetworking bool = false

resource nic 'Microsoft.Network/networkInterfaces@2023-11-01' = {
  name: nicName
  location: location
  properties: {
    enableAcceleratedNetworking: acceleratedNetworking
    ipConfigurations: [
      {
        name: '${nicName}-ipconfig'
        properties: {
          subnet: {
            id: subnetId
          }
          privateIPAllocationMethod: 'Static'
          privateIPAddress: privateIpAddress
          publicIPAddress: !empty(publicIpAddressId) ? {
            id: publicIpAddressId
          } : null
        }
      }
    ]
  }
}

output nicId string = nic.id
output privateIpAddress string = nic.properties.ipConfigurations[0].properties.privateIPAddress
