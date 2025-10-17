using './main.bicep'

param artifactsLocation = 'https://raw.githubusercontent.com/crgarcia12/migrate-modernize-lab/main/'
param location = 'swedencentral'
param hostvmsize = 'Standard_D4s_v3'
param vmpassword = readEnvironmentVariable('VM_PASSWORD', '')
