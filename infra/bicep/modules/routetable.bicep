@description('Name of the route table')
param routeTableName string

@description('Location for the route table')
param location string

@description('Routes configuration')
param routes array

resource routeTable 'Microsoft.Network/routeTables@2023-11-01' = {
  name: routeTableName
  location: location
  properties: {
    routes: [for route in routes: {
      name: route.name
      properties: {
        addressPrefix: route.addressPrefix
        nextHopType: route.nextHopType
        nextHopIpAddress: route.?nextHopIpAddress
      }
    }]
  }
}

output routeTableId string = routeTable.id
