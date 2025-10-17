@description('Name of the subnet')
param subnetName string

@description('Name of the virtual network')
param vnetName string

@description('Route Table ID')
param routeTableId string

resource vnet 'Microsoft.Network/virtualNetworks@2023-11-01' existing = {
  name: vnetName
}

resource subnet 'Microsoft.Network/virtualNetworks/subnets@2023-11-01' existing = {
  parent: vnet
  name: subnetName
}

resource subnetRouteTableAssociation 'Microsoft.Network/virtualNetworks/subnets@2023-11-01' = {
  parent: vnet
  name: subnetName
  properties: {
    addressPrefix: subnet.properties.addressPrefix
    routeTable: {
      id: routeTableId
    }
    networkSecurityGroup: subnet.properties.?networkSecurityGroup != null ? {
      id: subnet.properties.networkSecurityGroup.id
    } : null
  }
}
