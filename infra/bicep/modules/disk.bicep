@description('Name of the managed disk')
param diskName string

@description('Location for the disk')
param location string

@description('Disk size in GB')
param diskSizeGB int

resource disk 'Microsoft.Compute/disks@2023-10-02' = {
  name: diskName
  location: location
  sku: {
    name: 'Standard_LRS'
  }
  properties: {
    creationData: {
      createOption: 'Empty'
    }
    diskSizeGB: diskSizeGB
  }
}

output diskId string = disk.id
