<#
.SYNOPSIS
  Minimal Dataverse Web API helper for use without the Dataverse MCP server.

.DESCRIPTION
  Gets a token for the demo environment with Az.Accounts (interactive sign-in, no secrets stored)
  and calls the Dataverse Web API v9.2. Read-only by default: GET requests run freely; any other
  method requires -AllowWrite so a script cannot change the environment by accident.

.EXAMPLE
  # One-time setup
  Install-Module Az.Accounts -Scope CurrentUser
  Connect-AzAccount            # sign in with your demo environment account

  # Who am I
  .\scripts\Invoke-Dataverse.ps1 -Path "WhoAmI"

  # Describe a table and its columns
  .\scripts\Invoke-Dataverse.ps1 -Path "EntityDefinitions(LogicalName='edu_courseapplication')?`$select=LogicalName,DisplayName,OwnershipType&`$expand=Attributes(`$select=LogicalName,AttributeType,RequiredLevel)"

  # List custom tables with the ncsau prefix.
  # Metadata queries do not support startswith or contains: filter on IsCustomEntity, then filter in PowerShell.
  .\scripts\Invoke-Dataverse.ps1 -Path "EntityDefinitions?`$select=LogicalName&`$filter=IsCustomEntity eq true" |
    Where-Object LogicalName -like 'ncsau_*' | Sort-Object LogicalName | Select-Object LogicalName

  # Check whether one table exists (returns 404 error if it does not)
  .\scripts\Invoke-Dataverse.ps1 -Path "EntityDefinitions(LogicalName='ncsau_application')?`$select=LogicalName"

  # Global choices (same rule: filter in PowerShell)
  .\scripts\Invoke-Dataverse.ps1 -Path "GlobalOptionSetDefinitions?`$select=Name" | Where-Object Name -like 'ncsau_*'

  # Query rows
  .\scripts\Invoke-Dataverse.ps1 -Path "ncsau_programs?`$select=ncsau_name,ncsau_programcode&`$top=50"

  # Check a solution
  .\scripts\Invoke-Dataverse.ps1 -Path "solutions?`$select=uniquename,friendlyname,version&`$filter=uniquename eq 'ncsau_NCSStudentJourneyPhase2v2'"
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory)] [string] $Path,
    [ValidateSet('GET','POST','PATCH','PUT','DELETE')] [string] $Method = 'GET',
    [object] $Body,
    [string] $SolutionUniqueName,
    [hashtable] $Headers = @{},
    [switch] $AllowWrite,
    [string] $EnvironmentUrl = 'https://ncsaueducationdemo.crm6.dynamics.com',
    [switch] $Raw,
    [switch] $ReturnEntityId
)

$ErrorActionPreference = 'Stop'

if ($Method -ne 'GET' -and -not $AllowWrite) {
    throw "Method $Method changes the environment. Re-run with -AllowWrite after reviewing the request."
}

if (-not (Get-Module -ListAvailable -Name Az.Accounts)) {
    throw "Az.Accounts is not installed. Run: Install-Module Az.Accounts -Scope CurrentUser"
}
Import-Module Az.Accounts -ErrorAction Stop
if (-not (Get-AzContext)) { Connect-AzAccount | Out-Null }

$tokenResult = Get-AzAccessToken -ResourceUrl $EnvironmentUrl
$token = $tokenResult.Token
if ($token -is [System.Security.SecureString]) {
    $token = [System.Net.NetworkCredential]::new('', $token).Password
}

$requestHeaders = @{
    Authorization      = "Bearer $token"
    Accept             = 'application/json'
    'OData-MaxVersion' = '4.0'
    'OData-Version'    = '4.0'
    Prefer             = 'odata.include-annotations="OData.Community.Display.V1.FormattedValue"'
}
if ($SolutionUniqueName) { $requestHeaders['MSCRM.SolutionUniqueName'] = $SolutionUniqueName }
foreach ($k in $Headers.Keys) { $requestHeaders[$k] = $Headers[$k] }

$uri = "$($EnvironmentUrl.TrimEnd('/'))/api/data/v9.2/$($Path.TrimStart('/'))"
$params = @{ Uri = $uri; Method = $Method; Headers = $requestHeaders }
if ($null -ne $Body) {
    $params.Body = if ($Body -is [string]) { $Body } else { $Body | ConvertTo-Json -Depth 30 }
    $params.ContentType = 'application/json; charset=utf-8'
}

try {
    $responseHeaders = $null
    $result = Invoke-RestMethod @params -ResponseHeadersVariable responseHeaders
} catch {
    $detail = $_.ErrorDetails.Message
    throw "Dataverse request failed: $Method $uri`n$detail"
}

if ($ReturnEntityId) {
    # Creates return the new record or metadata id in the OData-EntityId header
    $entityIdHeader = if ($responseHeaders) { @($responseHeaders['OData-EntityId'])[0] } else { $null }
    if ($entityIdHeader -and $entityIdHeader -match '\(([0-9a-fA-F-]{36})\)\s*$') { return $Matches[1] }
    return $null
}
if ($Raw) { return $result }
if ($result.PSObject.Properties.Name -contains 'value') { $result.value } else { $result }
