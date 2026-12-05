<#
.SYNOPSIS
Repairs text and multiline text columns that Ensure-DataverseSchema.ps1 created with MaxLength 1.

.DESCRIPTION
Cause: the schema script tested "if ($Column.length)". PowerShell gives every scalar object an
intrinsic Length of 1, so columns without an explicit length in schema.json were created with
MaxLength 1 instead of the defaults (text 200, multiline text 10,000). The schema script is fixed;
this script repairs the columns already created.

Safety rules:
- Only columns listed in src/schema/schema.json with type String or Memo are considered.
- A column is changed only if its current MaxLength is exactly 1 AND either the column is a
  component of ncsau_NCSStudentJourneyPhase2v2, or its table is a new table (not "existing" in
  schema.json) that is in the solution with all subcomponents. Columns owned by the Phase Two
  team are never touched.
- MaxLength is only increased. No other property changes.
- Publishes only the touched tables (never PublishAllXml).
- All calls go through Invoke-Dataverse.ps1. Run with -WhatIf first.

.EXAMPLE
.\scripts\Repair-TextColumnLengths.ps1 -WhatIf
.\scripts\Repair-TextColumnLengths.ps1
#>
[CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'High')]
param(
    [string] $SchemaPath = (Join-Path $PSScriptRoot '..\src\schema\schema.json')
)

$ErrorActionPreference = 'Stop'
$environment = 'https://ncsaueducationdemo.crm6.dynamics.com'
$apiRoot = "$environment/api/data/v9.2/"
$helper = Join-Path $PSScriptRoot 'Invoke-Dataverse.ps1'
$solutionName = 'ncsau_NCSStudentJourneyPhase2v2'
$schema = Get-Content -LiteralPath $SchemaPath -Raw | ConvertFrom-Json

function Get-Dv([string] $Path) { & $helper -Path $Path -Raw -EnvironmentUrl $environment }
function Get-DvCollection([string] $Path) {
    $next = $Path
    do {
        $page = Get-Dv $next
        if ($null -eq $page.value) { throw "Expected a collection: $next" }
        foreach ($item in $page.value) { $item }
        $next = $page.'@odata.nextLink'
        if ($next) {
            if (-not $next.StartsWith($apiRoot, [StringComparison]::OrdinalIgnoreCase)) { throw 'Pagination link outside the environment.' }
            $next = $next.Substring($apiRoot.Length)
        }
    } while ($next)
}
function Invoke-DvWrite([string] $Path, [object] $Body, [string] $Method = 'POST', [hashtable] $Headers = @{}) {
    for ($attempt = 1; $attempt -le 12; $attempt++) {
        try {
            return & $helper -Path $Path -Method $Method -Body $Body -Headers $Headers -AllowWrite -SolutionUniqueName $solutionName -EnvironmentUrl $environment
        } catch {
            $m = $_.Exception.Message
            $locked = $m -match '0x8007115[12]' -or $m -match 'Cannot start the requested operation' -or $m -match 'another \[.*\] running'
            if (-not $locked -or $attempt -eq 12) { throw }
            $wait = [Math]::Min(30 * $attempt, 120)
            Write-Host "Another customisation operation is running; retry in $wait s"
            Start-Sleep -Seconds $wait
        }
    }
}
function Get-PlannedLength([object] $Column) {
    $p = $Column.PSObject.Properties['length']
    if ($p -and $p.Value) { return [int]$p.Value }
    if ($Column.type -eq 'Memo') { return [int]$schema.defaults.memoLength }
    [int]$schema.defaults.textLength
}

# Components of the target solution (componenttype 2 = attribute)
$solution = @(Get-DvCollection "solutions?`$select=solutionid&`$filter=uniquename eq '$solutionName'")
if ($solution.Count -ne 1) { throw "Solution $solutionName not found." }
$ours = [System.Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
foreach ($c in (Get-DvCollection "solutioncomponents?`$select=objectid&`$filter=_solutionid_value eq $($solution[0].solutionid) and componenttype eq 2")) {
    [void]$ours.Add([string]$c.objectid)
}
# Tables in the solution with all subcomponents (rootcomponentbehavior 0). New tables created in
# the solution are recorded this way, so their columns are not listed one by one. Existing tables
# were added without subcomponents and do not qualify here.
$wholeTables = [System.Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
foreach ($c in (Get-DvCollection "solutioncomponents?`$select=objectid,rootcomponentbehavior&`$filter=_solutionid_value eq $($solution[0].solutionid) and componenttype eq 1")) {
    if ($c.rootcomponentbehavior -eq 0) { [void]$wholeTables.Add([string]$c.objectid) }
}
Write-Host "Solution $solutionName has $($ours.Count) column components and $($wholeTables.Count) tables with all subcomponents."
$tableIds = @{}

$plan = [System.Collections.Generic.List[object]]::new()
$counts = @{ Fix = 0; Skip = 0; Blocked = 0 }
foreach ($table in $schema.tables) {
    $logicalTable = $table.name.ToLowerInvariant()
    foreach ($column in $table.columns | Where-Object { $_.type -in 'String', 'Memo' }) {
        $logical = $column.name.ToLowerInvariant()
        $type = if ($column.type -eq 'Memo') { 'MemoAttributeMetadata' } else { 'StringAttributeMetadata' }
        $want = Get-PlannedLength $column
        try {
            $a = Get-Dv "EntityDefinitions(LogicalName='$logicalTable')/Attributes(LogicalName='$logical')/Microsoft.Dynamics.CRM.${type}?`$select=LogicalName,MetadataId,MaxLength"
        } catch {
            Write-Host ("BLOCKED {0}.{1} not found as {2}" -f $logicalTable, $logical, $type) -ForegroundColor Yellow
            $counts.Blocked++; continue
        }
        if ($a.MaxLength -ne 1) {
            Write-Host ("SKIP    {0}.{1} MaxLength={2}" -f $logicalTable, $logical, $a.MaxLength) -ForegroundColor DarkGray
            $counts.Skip++; continue
        }
        if (-not $tableIds.ContainsKey($logicalTable)) {
            $tableIds[$logicalTable] = [string](Get-Dv "EntityDefinitions(LogicalName='$logicalTable')?`$select=MetadataId").MetadataId
        }
        $isNewTable = -not ($table.PSObject.Properties['existing'] -and $table.existing)
        $owned = $ours.Contains([string]$a.MetadataId) -or ($isNewTable -and $wholeTables.Contains($tableIds[$logicalTable]))
        if (-not $owned) {
            Write-Host ("BLOCKED {0}.{1} MaxLength=1 but not a component of {2}; not touched" -f $logicalTable, $logical, $solutionName) -ForegroundColor Yellow
            $counts.Blocked++; continue
        }
        Write-Host ("FIX     {0}.{1} {2} MaxLength 1 -> {3}" -f $logicalTable, $logical, $type.Replace('AttributeMetadata', ''), $want)
        $plan.Add([pscustomobject]@{ Table = $logicalTable; Column = $logical; Type = $type; Want = $want })
        $counts.Fix++
    }
}
Write-Host ''
Write-Host ("Summary: {0} fix, {1} skip, {2} blocked" -f $counts.Fix, $counts.Skip, $counts.Blocked)

if ($WhatIfPreference) { return }
if ($plan.Count -eq 0) { Write-Host 'Nothing to repair.'; return }
if (-not $PSCmdlet.ShouldProcess($solutionName, "Increase MaxLength on $($plan.Count) columns and publish the touched tables")) { return }

$logDir = Join-Path $PSScriptRoot '..\logs'
New-Item -ItemType Directory -Force -Path $logDir | Out-Null
$log = Join-Path $logDir ("textlength-repair-{0}.log" -f (Get-Date -Format 'yyyyMMdd-HHmmss'))
$touched = [System.Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)

foreach ($item in $plan) {
    # Retrieve the full definition, change only MaxLength, and PUT it back.
    $def = Get-Dv "EntityDefinitions(LogicalName='$($item.Table)')/Attributes(LogicalName='$($item.Column)')/Microsoft.Dynamics.CRM.$($item.Type)"
    $body = [ordered]@{}
    foreach ($p in $def.PSObject.Properties) {
        if ($p.Name -like '@odata.*' -or $p.Name -like '*@odata.*') { continue }
        $body[$p.Name] = $p.Value
    }
    $body['@odata.type'] = "Microsoft.Dynamics.CRM.$($item.Type)"
    $body['MaxLength'] = $item.Want
    Invoke-DvWrite "EntityDefinitions(LogicalName='$($item.Table)')/Attributes(LogicalName='$($item.Column)')" $body 'PUT' @{ 'MSCRM.MergeLabels' = 'true' } | Out-Null
    [void]$touched.Add($item.Table)
    $line = "{0:u} UPDATED {1}.{2} MaxLength={3}" -f (Get-Date), $item.Table, $item.Column, $item.Want
    Add-Content -LiteralPath $log -Value $line
    Write-Host $line
}

foreach ($t in $touched) {
    Invoke-DvWrite 'PublishXml' @{ ParameterXml = "<importexportxml><entities><entity>$t</entity></entities></importexportxml>" } | Out-Null
    $line = "{0:u} PUBLISHED {1}" -f (Get-Date), $t
    Add-Content -LiteralPath $log -Value $line
    Write-Host $line
}

# Verify
$bad = 0
foreach ($item in $plan) {
    $a = Get-Dv "EntityDefinitions(LogicalName='$($item.Table)')/Attributes(LogicalName='$($item.Column)')/Microsoft.Dynamics.CRM.$($item.Type)?`$select=MaxLength"
    if ($a.MaxLength -ne $item.Want) { $bad++; Write-Host ("NOT YET {0}.{1} MaxLength={2}" -f $item.Table, $item.Column, $a.MaxLength) -ForegroundColor Yellow }
}
Write-Host "Repaired $($plan.Count - $bad) of $($plan.Count) columns. Log: $log"
Write-Host 'Next: re-run with -WhatIf (expect 0 fix), then re-run Load-DemoData.ps1 -ConfigurationOnly.'
