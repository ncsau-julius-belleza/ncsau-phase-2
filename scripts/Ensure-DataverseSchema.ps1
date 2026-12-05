<#
.SYNOPSIS
Plans and applies the additive schema in DESIGN.md 0.2 (HS-02, HS-05, AI-08).
.DESCRIPTION
All discovery and verification are GETs through Invoke-Dataverse.ps1.
Run with -WhatIf to plan only. Run without -WhatIf to apply: the script re-plans,
asks for confirmation, then creates only components that do not exist, in order:
global choices, new tables, existing-table inclusions, columns, relationships, keys,
then publishes only the touched tables and choices (never PublishAllXml).
Every create carries MSCRM.SolutionUniqueName for the target solution. Safe to re-run.
The Admissions Officer column security profile and append-only roles are separate work.
#>
[CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'High')]
param(
    [string] $SchemaPath = (Join-Path $PSScriptRoot '..\src\schema\schema.json')
)

$ErrorActionPreference = 'Stop'
$environment = 'https://ncsaueducationdemo.crm6.dynamics.com'
$apiRoot = "$environment/api/data/v9.2/"
$helper = Join-Path $PSScriptRoot 'Invoke-Dataverse.ps1'
$schema = Get-Content -LiteralPath $SchemaPath -Raw | ConvertFrom-Json
$solutionName = 'ncsau_NCSStudentJourneyPhase2v2'
if ($schema.solution -cne $solutionName -or $schema.publisher -cne 'ncsau' -or
    $schema.optionValuePrefix -ne 15082) {
    throw 'The manifest does not identify the approved solution and publisher prefix.'
}

$counts = @{ Create = 0; Include = 0; Skip = 0; Blocked = 0 }
$plan = [System.Collections.Generic.List[object]]::new()

function Get-Dv([string] $Path) {
    & $helper -Path $Path -Raw -EnvironmentUrl $environment
}

function Get-DvCollection([string] $Path) {
    $next = $Path
    do {
        $page = Get-Dv $next
        if ($null -eq $page.value) { throw "Expected a collection: $next" }
        foreach ($item in $page.value) { $item }
        $next = $page.'@odata.nextLink'
        if ($next) {
            if (-not $next.StartsWith($apiRoot, [StringComparison]::OrdinalIgnoreCase)) {
                throw 'The Dataverse pagination link points outside the approved environment.'
            }
            $next = $next.Substring($apiRoot.Length)
        }
    } while ($next)
}

# PowerShell gives every scalar an intrinsic Length of 1, so never test $Column.length directly.
function Get-PlannedLength([object] $Column) {
    $p = $Column.PSObject.Properties['length']
    if ($p -and $p.Value) { return [int]$p.Value }
    if ($Column.type -eq 'Memo') { return [int]$schema.defaults.memoLength }
    [int]$schema.defaults.textLength
}

function Add-Plan([string] $Action, [string] $Kind, [string] $Name, [string] $Detail) {
    $script:counts[$Action]++
    $entry = [pscustomobject]@{ Action = $Action; Kind = $Kind; Name = $Name; Detail = $Detail }
    $script:plan.Add($entry)
    $line = "{0,-7} {1,-13} {2} {3}" -f $Action.ToUpperInvariant(), $Kind, $Name, $Detail
    if ($Action -eq 'Blocked') { Write-Host $line -ForegroundColor Yellow } else { Write-Host $line }
    $planLog = Join-Path $PSScriptRoot '..\logs\schema-plan-latest.log'
    if (-not $script:planLogStarted) { New-Item -ItemType Directory -Force -Path (Split-Path $planLog) -WhatIf:$false | Out-Null; Set-Content -LiteralPath $planLog -Value "Plan $(Get-Date -Format u)" -WhatIf:$false; $script:planLogStarted = $true }
    Add-Content -LiteralPath $planLog -Value $line -WhatIf:$false
}

function Relation-Name([string] $Table, [object] $Column) {
    "ncsau_$($Table.ToLowerInvariant() -replace '^ncsau_', '')_$($Column.name.ToLowerInvariant() -replace '^ncsau_', '')"
}

function Test-DuplicateKey([object] $Key, [object] $TableMeta, [hashtable] $Attributes) {
    $names = @()
    foreach ($name in $Key.columns) {
        $attr = $Attributes[$name.ToLowerInvariant()]
        if (-not $attr) { return 'New key column is not yet present; existing values will be null.' }
        $names += if ($attr.AttributeType -eq 'Lookup') { "_$($name.ToLowerInvariant())_value" } else { $name.ToLowerInvariant() }
    }
    $filter = ($names | ForEach-Object { "$_ ne null" }) -join ' and '
    $path = "$($TableMeta.EntitySetName)?`$select=$($names -join ',')&`$filter=$([uri]::EscapeDataString($filter))"
    $seen = [System.Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
    $total = 0
    foreach ($row in (Get-DvCollection $path)) {
        $values = @($names | ForEach-Object { [string]$row.$_ })
        if (-not $seen.Add(($values -join '|'))) { return 'DUPLICATE visible key values; do not create.' }
        $total++
    }
    return "No duplicates in $total visible non-null rows; global row visibility is not verified."
}

# Verify the solution publisher every time, including WhatIf.
$solutions = @(Get-DvCollection "solutions?`$select=solutionid,uniquename,_publisherid_value&`$filter=uniquename%20eq%20'$solutionName'")
$baseline = @(Get-DvCollection "solutions?`$select=_publisherid_value&`$filter=uniquename%20eq%20'ncsau_EducationStudentEngagement'")
if ($solutions.Count -ne 1 -or $baseline.Count -ne 1 -or
    $solutions[0]._publisherid_value -ne $baseline[0]._publisherid_value) {
    throw 'The target and baseline solutions must exist and share the same publisher.'
}
$publisher = Get-Dv "publishers($($solutions[0]._publisherid_value))?`$select=uniquename,customizationprefix,customizationoptionvalueprefix"
if ($publisher.uniquename -cne 'ncsau' -or $publisher.customizationprefix -cne 'ncsau' -or
    $publisher.customizationoptionvalueprefix -ne $schema.optionValuePrefix) {
    throw "Target publisher or choice prefix differs from the approved ncsau/15082."
}
Write-Host "Verified target solution, shared publisher ncsau and option prefix $($publisher.customizationoptionvalueprefix)."

$entities = @{}
foreach ($entity in (Get-DvCollection 'EntityDefinitions?$select=LogicalName,SchemaName,MetadataId,EntitySetName,OwnershipType,PrimaryNameAttribute,IsAuditEnabled')) {
    $entities[$entity.LogicalName] = $entity
}
$options = @{}
foreach ($option in (Get-DvCollection 'GlobalOptionSetDefinitions?$select=Name,MetadataId,OptionSetType')) {
    if ($option.Name) { $options[$option.Name] = $option }
}
foreach ($choiceName in @('ncsau_applicationtype', 'ncsau_programtype')) {
    if (-not $options.ContainsKey($choiceName)) { throw "Required existing global choice $choiceName not found." }
}

$relationships = @{}
foreach ($relationship in (Get-DvCollection 'RelationshipDefinitions?$select=SchemaName,MetadataId')) {
    if ($relationship.SchemaName) { $relationships[$relationship.SchemaName] = $relationship }
}
$solutionComponents = @{}
foreach ($component in (Get-DvCollection "solutioncomponents?`$select=objectid,componenttype,rootcomponentbehavior&`$filter=_solutionid_value%20eq%20$($solutions[0].solutionid)")) {
    if ($component.componenttype -eq 1) { $solutionComponents[[string]$component.objectid] = $component }
}

$attributeMap = @{}
foreach ($table in $schema.tables) {
    $logical = $table.name.ToLowerInvariant()
    if ($table.existing -and -not $entities.ContainsKey($logical)) { throw "Required existing table $logical not found." }
    $attributeMap[$logical] = @{}
    if ($entities.ContainsKey($logical)) {
        foreach ($attr in (Get-DvCollection "EntityDefinitions(LogicalName='$logical')/Attributes?`$select=LogicalName,SchemaName,MetadataId,AttributeType,AttributeTypeName,RequiredLevel,IsSecured")) {
            $attributeMap[$logical][$attr.LogicalName] = $attr
        }
    }
}

foreach ($choice in $schema.choices) {
    if ($options.ContainsKey($choice.name)) {
        # Compare the existing values with the manifest: identical values and labels mean an earlier run created it.
        $existing = Get-Dv "GlobalOptionSetDefinitions($($options[$choice.name].MetadataId))/Microsoft.Dynamics.CRM.OptionSetMetadata?`$select=Name,Options"
        $actual = @($existing.Options | Sort-Object Value | ForEach-Object { "$($_.Value)=$($_.Label.UserLocalizedLabel.Label)" }) -join '|'
        $i = 0
        $expected = @($choice.labels | ForEach-Object { "$([int]("$($schema.optionValuePrefix)0000") + $i)=$_"; $i++ }) -join '|'
        if ($actual -ceq $expected) {
            Add-Plan 'Skip' 'Choice' $choice.name 'Already exists with identical values and labels.'
        } else {
            Add-Plan 'Skip' 'Choice' $choice.name 'Already exists.'
            Add-Plan 'Blocked' 'Review' $choice.name "Existing values differ from the manifest. Existing: $actual. Expected: $expected."
        }
    } else {
        Add-Plan 'Create' 'Choice' $choice.name ("$($choice.labels.Count) values starting at $($schema.optionValuePrefix)0000")
    }
}
foreach ($table in $schema.tables) {
    $logical = $table.name.ToLowerInvariant()
    if ($entities.ContainsKey($logical)) {
        Add-Plan 'Skip' 'Table' $table.name 'Existing table remains unchanged; add only missing columns.'
        $entity = $entities[$logical]
        if (-not $table.existing) {
            $expectedOwner = if ($table.ownership) { $table.ownership } else { 'UserOwned' }
            if ($entity.OwnershipType -ne $expectedOwner -or -not $entity.IsAuditEnabled.Value -or
                $entity.PrimaryNameAttribute -ne 'ncsau_name') {
                Add-Plan 'Blocked' 'Review' $table.name "Existing ownership=$($entity.OwnershipType), audit=$($entity.IsAuditEnabled.Value), primary name=$($entity.PrimaryNameAttribute); design expects $expectedOwner, auditing and ncsau_Name."
            }
        }
        $inTarget = $solutionComponents.ContainsKey([string]$entity.MetadataId)
        if (-not $table.existing) {
            # A design table found in the environment: it must be ours (already in the target solution, created by an earlier run).
            if ($inTarget) {
                Add-Plan 'Skip' 'Table' $table.name 'Created by an earlier run; already in the target solution with its subcomponents.'
            } else {
                Add-Plan 'Blocked' 'Review' $table.name 'A table with this name exists but is not in the target solution; it was not created by this project. Inspect before proceeding.'
            }
        } elseif (-not $inTarget) {
            Add-Plan 'Include' 'Table' $table.name 'Add to target solution without subcomponents; only new components are included.'
        } elseif ($solutionComponents[[string]$entity.MetadataId].rootcomponentbehavior -ne 1) {
            Add-Plan 'Blocked' 'Review' $table.name 'Existing table is in the target solution with all subcomponents; it should be included without subcomponents. Inspect before proceeding.'
        }
    } else {
        $owner = if ($table.ownership) { $table.ownership } else { 'UserOwned' }
        Add-Plan 'Create' 'Table' $table.name "$owner; auditing enabled; primary name ncsau_Name."
    }
}

$expectedTypes = @{
    String = 'String'; Memo = 'Memo'; Integer = 'Integer'; Decimal = 'Decimal'
    Date = 'DateTime'; DateTime = 'DateTime'; Boolean = 'Boolean'
    Choice = 'Picklist'; LocalChoice = 'Picklist'; MultiChoice = 'Virtual'; Lookup = 'Lookup'
}
foreach ($table in $schema.tables) {
    $logical = $table.name.ToLowerInvariant()
    foreach ($column in $table.columns) {
        $attr = $attributeMap[$logical][$column.name.ToLowerInvariant()]
        if ($attr) {
            $detail = "Existing $($attr.AttributeType); expected $($expectedTypes[$column.type]); unchanged."
            if ($attr.AttributeType -eq 'String') {
                $actual = Get-Dv "EntityDefinitions(LogicalName='$logical')/Attributes(LogicalName='$($attr.LogicalName)')/Microsoft.Dynamics.CRM.StringAttributeMetadata?`$select=SchemaName,MaxLength,FormatName"
                $detail += " Existing maximum length $($actual.MaxLength)."
            }
            Add-Plan 'Skip' 'Column' "$logical.$($column.name)" $detail
            if ($attr.AttributeType -ne $expectedTypes[$column.type]) {
                Add-Plan 'Blocked' 'Review' "$logical.$($column.name)" 'Existing type differs from the design.'
            } elseif ($column.type -eq 'String' -and $actual.MaxLength -lt (Get-PlannedLength $column)) {
                Add-Plan 'Blocked' 'Review' "$logical.$($column.name)" 'Existing text length is shorter than planned.'
            }
        } elseif ($column.type -eq 'Lookup') {
            $mode = if ($column.parental) { 'parental, including cascade delete' } else { 'referential, remove link on delete' }
            $relationName = Relation-Name $logical $column
            if ($relationships.ContainsKey($relationName)) {
                Add-Plan 'Blocked' 'Relationship' $relationName 'Relationship schema name already exists but its expected lookup is absent.'
            } elseif (-not $entities.ContainsKey($column.target) -and
                      -not @($schema.tables | Where-Object { $_.name -ieq $column.target }).Count) {
                Add-Plan 'Blocked' 'Relationship' $relationName "Target $($column.target) does not exist and is not planned."
            } else {
                Add-Plan 'Create' 'Relationship' $relationName "$logical.$($column.name) -> $($column.target); $mode."
            }
        } else {
            $extra = if ($column.choice) { " -> $($column.choice)" } elseif ($column.labels) { " ($($column.labels -join ', '))" } else { '' }
            if ($column.secured) { $extra += '; column security enabled' }
            Add-Plan 'Create' 'Column' "$logical.$($column.name)" "$($column.type)$extra"
        }
    }
}
foreach ($key in $schema.keys) {
    $table = $entities[$key.table]
    $existingKeys = @(Get-DvCollection "EntityDefinitions(LogicalName='$($key.table)')/Keys?`$select=SchemaName,KeyAttributes,EntityKeyIndexStatus")
    $match = @($existingKeys | Where-Object { $_.SchemaName -ieq $key.name })
    if ($match.Count) {
        Add-Plan 'Skip' 'Key' $key.name "Existing key; index status $($match[0].EntityKeyIndexStatus)."
        if ((@($match[0].KeyAttributes | Sort-Object) -join ',') -ne (@($key.columns | Sort-Object) -join ',')) {
            Add-Plan 'Blocked' 'Review' $key.name 'Existing key columns differ from the design.'
        }
    } else {
        $duplicateCheck = Test-DuplicateKey $key $table $attributeMap[$key.table]
        if ($duplicateCheck.StartsWith('DUPLICATE')) {
            Add-Plan 'Blocked' 'Key' $key.name $duplicateCheck
        } else {
            Add-Plan 'Create' 'Key' $key.name "$($key.columns -join ' + '); $duplicateCheck"
        }
    }
}

Write-Host "`nSummary: $($counts.Create) planned creates, $($counts.Include) existing-table inclusions, $($counts.Skip) skips, $($counts.Blocked) blocked reviews."
Write-Host 'Key enforcement begins only after the asynchronous index becomes Active; null key values are not unique.'
Write-Host 'Admissions Officer column security profile and append-only roles are not created by this script.'
if ($WhatIfPreference) { return }
if ($counts.Blocked) { throw 'Resolve the blocked reviews before any writes.' }
if ($counts.Create -eq 0 -and $counts.Include -eq 0) { Write-Host 'Nothing to apply.'; return }
if (-not $PSCmdlet.ShouldProcess($solutionName, "Apply $($counts.Create) creates and $($counts.Include) existing-table inclusions")) { return }

# ---------------------------------------------------------------- apply phase
$logDir = Join-Path $PSScriptRoot '..\logs'
New-Item -ItemType Directory -Force -Path $logDir | Out-Null
$applyLog = Join-Path $logDir ("schema-apply-{0}.log" -f (Get-Date -Format 'yyyyMMdd-HHmmss'))
$applied = @{ Created = 0; Included = 0; Skipped = 0 }
$touchedEntities = [System.Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
$touchedChoices = [System.Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)

function Write-ApplyLog([string] $Action, [string] $Kind, [string] $Name, [string] $Detail = '') {
    $line = "{0:u} {1,-8} {2,-13} {3} {4}" -f (Get-Date), $Action.ToUpperInvariant(), $Kind, $Name, $Detail
    Add-Content -LiteralPath $applyLog -Value $line
    Write-Host $line
}

function Invoke-DvWrite([string] $Path, [object] $Body, [string] $Method = 'POST', [switch] $ReturnEntityId) {
    # Dataverse allows one customisation operation at a time. If another import, publish or
    # ribbon generation is running (0x80071151 / 0x80071152), wait and retry instead of failing.
    $maxAttempts = 12
    for ($attempt = 1; $attempt -le $maxAttempts; $attempt++) {
        try {
            return & $helper -Path $Path -Method $Method -Body $Body -AllowWrite -SolutionUniqueName $solutionName -EnvironmentUrl $environment -ReturnEntityId:$ReturnEntityId
        } catch {
            $message = $_.Exception.Message
            $locked = $message -match '0x8007115[12]' -or $message -match 'Cannot start the requested operation' -or $message -match 'another \[.*\] running'
            if (-not $locked -or $attempt -eq $maxAttempts) { throw }
            $wait = [Math]::Min(30 * $attempt, 120)
            Write-ApplyLog 'Wait' 'Lock' $Path "Another customisation operation is running; retry $attempt of $($maxAttempts - 1) in $wait s"
            Start-Sleep -Seconds $wait
        }
    }
}

function New-Label([string] $Text) {
    @{
        '@odata.type'   = 'Microsoft.Dynamics.CRM.Label'
        LocalizedLabels = @(@{ '@odata.type' = 'Microsoft.Dynamics.CRM.LocalizedLabel'; Label = $Text; LanguageCode = 1033 })
    }
}

function Get-DisplayName([object] $Item) {
    if ($Item.display) { return $Item.display }
    $raw = $Item.name -replace '^ncsau_', ''
    ($raw -creplace '(?<=[a-z0-9])(?=[A-Z])|(?<=[A-Z])(?=[A-Z][a-z])', ' ').Trim()
}

function New-RequiredLevel { @{ Value = $schema.defaults.required; CanBeChanged = $true; ManagedPropertyLogicalName = 'canmodifyrequirementlevelsettings' } }

function New-Options([object[]] $Labels) {
    $i = 0
    foreach ($label in $Labels) {
        @{ Value = [int]("$($schema.optionValuePrefix)0000") + $i; Label = (New-Label $label) }
        $i++
    }
}

function Get-GlobalChoiceId([string] $Name) {
    if ($options.ContainsKey($Name) -and $options[$Name].MetadataId) { return $options[$Name].MetadataId }
    # Newly created choices can take a short while to become visible by name.
    for ($attempt = 1; $attempt -le 6; $attempt++) {
        try {
            $found = Get-Dv "GlobalOptionSetDefinitions(Name='$Name')?`$select=Name,MetadataId"
            if ($found.MetadataId) { $options[$Name] = $found; return $found.MetadataId }
        } catch { }
        $match = @(Get-DvCollection 'GlobalOptionSetDefinitions?$select=Name,MetadataId' | Where-Object { $_.Name -ieq $Name })
        if ($match.Count) { $options[$Name] = $match[0]; return $match[0].MetadataId }
        Write-Host "Waiting for choice $Name to become visible ($attempt of 6)..."
        Start-Sleep -Seconds 10
    }
    throw "Global choice $Name could not be found after creation. Re-run the script; it will skip completed items."
}

function New-AttributeBody([object] $Column) {
    $body = @{
        SchemaName    = $Column.name
        DisplayName   = New-Label (Get-DisplayName $Column)
        RequiredLevel = New-RequiredLevel
    }
    if ($Column.description) { $body.Description = New-Label $Column.description }
    if ($Column.secured) { $body.IsSecured = $true }
    switch ($Column.type) {
        'String' {
            $body['@odata.type'] = 'Microsoft.Dynamics.CRM.StringAttributeMetadata'
            $body.MaxLength = Get-PlannedLength $Column
            $body.FormatName = @{ Value = 'Text' }
        }
        'Memo' {
            $body['@odata.type'] = 'Microsoft.Dynamics.CRM.MemoAttributeMetadata'
            $body.MaxLength = Get-PlannedLength $Column
            $body.Format = 'TextArea'
        }
        'Integer' {
            $body['@odata.type'] = 'Microsoft.Dynamics.CRM.IntegerAttributeMetadata'
            $body.Format = 'None'
            $body.MinValue = if ($null -ne $Column.min) { [int]$Column.min } else { -2147483648 }
            $body.MaxValue = if ($null -ne $Column.max) { [int]$Column.max } else { 2147483647 }
        }
        'Decimal' {
            $body['@odata.type'] = 'Microsoft.Dynamics.CRM.DecimalAttributeMetadata'
            $body.Precision = if ($Column.precision) { [int]$Column.precision } else { [int]$schema.defaults.decimalPrecision }
            $body.MinValue = if ($null -ne $Column.min) { [decimal]$Column.min } else { [decimal]-100000000000 }
            $body.MaxValue = if ($null -ne $Column.max) { [decimal]$Column.max } else { [decimal]100000000000 }
        }
        'Date' {
            $body['@odata.type'] = 'Microsoft.Dynamics.CRM.DateTimeAttributeMetadata'
            $body.Format = 'DateOnly'
            $body.DateTimeBehavior = @{ Value = 'DateOnly' }
        }
        'DateTime' {
            $body['@odata.type'] = 'Microsoft.Dynamics.CRM.DateTimeAttributeMetadata'
            $body.Format = 'DateAndTime'
            $body.DateTimeBehavior = @{ Value = 'UserLocal' }
        }
        'Boolean' {
            $body['@odata.type'] = 'Microsoft.Dynamics.CRM.BooleanAttributeMetadata'
            $body.DefaultValue = $false
            $body.OptionSet = @{
                '@odata.type' = 'Microsoft.Dynamics.CRM.BooleanOptionSetMetadata'
                TrueOption    = @{ Value = 1; Label = (New-Label 'Yes') }
                FalseOption   = @{ Value = 0; Label = (New-Label 'No') }
                OptionSetType = 'Boolean'
            }
        }
        'Choice' {
            $body['@odata.type'] = 'Microsoft.Dynamics.CRM.PicklistAttributeMetadata'
            $body['GlobalOptionSet@odata.bind'] = "/GlobalOptionSetDefinitions($(Get-GlobalChoiceId $Column.choice))"
        }
        'MultiChoice' {
            $body['@odata.type'] = 'Microsoft.Dynamics.CRM.MultiSelectPicklistAttributeMetadata'
            $body['GlobalOptionSet@odata.bind'] = "/GlobalOptionSetDefinitions($(Get-GlobalChoiceId $Column.choice))"
        }
        'LocalChoice' {
            $body['@odata.type'] = 'Microsoft.Dynamics.CRM.PicklistAttributeMetadata'
            $body.OptionSet = @{
                '@odata.type' = 'Microsoft.Dynamics.CRM.OptionSetMetadata'
                IsGlobal      = $false
                OptionSetType = 'Picklist'
                Options       = @(New-Options $Column.labels)
            }
        }
        default { throw "Unsupported column type $($Column.type) for $($Column.name)." }
    }
    return $body
}

function New-Cascade([object] $Column) {
    $mergeable = @('account', 'contact', 'lead', 'incident')
    $merge = if ($mergeable -contains $Column.target.ToLowerInvariant()) { 'Cascade' } else { 'NoCascade' }
    if ($Column.parental) {
        return @{ Assign = 'Cascade'; Delete = 'Cascade'; Merge = $merge; Reparent = 'Cascade'; Share = 'Cascade'; Unshare = 'Cascade'; RollupView = 'NoCascade' }
    }
    @{ Assign = 'NoCascade'; Delete = 'RemoveLink'; Merge = $merge; Reparent = 'NoCascade'; Share = 'NoCascade'; Unshare = 'NoCascade'; RollupView = 'NoCascade' }
}

try {
    # 1. Global choices
    foreach ($choice in $schema.choices) {
        if ($options.ContainsKey($choice.name)) { Write-ApplyLog 'Skip' 'Choice' $choice.name 'exists'; $applied.Skipped++; continue }
        $body = @{
            '@odata.type' = 'Microsoft.Dynamics.CRM.OptionSetMetadata'
            Name          = $choice.name
            DisplayName   = New-Label ((Get-Culture).TextInfo.ToTitleCase((($choice.name -replace '^ncsau_', '') -replace '(?<=.)(?=(type|status|issue|band|result|recommendation|decision|agent|reason|level)$)', ' ')))
            IsGlobal      = $true
            OptionSetType = 'Picklist'
            Options       = @(New-Options $choice.labels)
        }
        try {
            $newId = Invoke-DvWrite 'GlobalOptionSetDefinitions' $body -ReturnEntityId
        } catch {
            if ($_.Exception.Message -notmatch 'already exists|duplicate|is not unique') { throw }
            $newId = $null
            Write-ApplyLog 'Skip' 'Choice' $choice.name 'already exists (created by an earlier run)'
        }
        if ($newId) { $options[$choice.name] = [pscustomobject]@{ Name = $choice.name; MetadataId = $newId } }
        [void](Get-GlobalChoiceId $choice.name)
        [void]$touchedChoices.Add($choice.name)
        if ($newId) { Write-ApplyLog 'Create' 'Choice' $choice.name "$($choice.labels.Count) values; id $newId"; $applied.Created++ }
    }
    if ($touchedChoices.Count) {
        $choiceXml = '<importexportxml><optionsets>' + (($touchedChoices | ForEach-Object { "<optionset>$_</optionset>" }) -join '') + '</optionsets></importexportxml>'
        Invoke-DvWrite 'PublishXml' @{ ParameterXml = $choiceXml } | Out-Null
        Write-ApplyLog 'Publish' 'Choice' "$($touchedChoices.Count) choices" 'published before columns use them'
    }

    # 2. New tables (primary name ncsau_Name, user owned, auditing on)
    foreach ($table in $schema.tables) {
        $logical = $table.name.ToLowerInvariant()
        if ($entities.ContainsKey($logical)) { continue }
        $owner = if ($table.ownership) { $table.ownership } else { 'UserOwned' }
        $body = @{
            '@odata.type'         = 'Microsoft.Dynamics.CRM.EntityMetadata'
            SchemaName            = $table.name
            DisplayName           = New-Label $table.display
            DisplayCollectionName = New-Label $table.plural
            Description           = New-Label "NCS Student Journey Phase 2 v2: $($table.display). See docs/DESIGN.md section 3.4."
            OwnershipType         = $owner
            HasActivities         = $false
            HasNotes              = $false
            IsActivity            = $false
            IsAuditEnabled        = @{ Value = $true; CanBeChanged = $true; ManagedPropertyLogicalName = 'canmodifyauditsettings' }
            Attributes            = @(@{
                '@odata.type' = 'Microsoft.Dynamics.CRM.StringAttributeMetadata'
                SchemaName    = 'ncsau_Name'
                IsPrimaryName = $true
                DisplayName   = New-Label 'Name'
                RequiredLevel = @{ Value = 'ApplicationRequired'; CanBeChanged = $true; ManagedPropertyLogicalName = 'canmodifyrequirementlevelsettings' }
                MaxLength     = [int]$schema.defaults.primaryNameLength
                FormatName    = @{ Value = 'Text' }
            })
        }
        $wasCreated = $true
        try {
            Invoke-DvWrite 'EntityDefinitions' $body | Out-Null
        } catch {
            if ($_.Exception.Message -notmatch 'already exists|duplicate|is not unique') { throw }
            $wasCreated = $false
            Write-ApplyLog 'Skip' 'Table' $table.name 'already exists (created by an earlier run)'
        }
        # Publish the new table straight away so its metadata is visible to the following steps.
        Invoke-DvWrite 'PublishXml' @{ ParameterXml = "<importexportxml><entities><entity>$logical</entity></entities></importexportxml>" } | Out-Null
        $created = $null
        for ($attempt = 1; $attempt -le 8 -and -not $created; $attempt++) {
            try {
                $created = Get-Dv "EntityDefinitions(LogicalName='$logical')?`$select=LogicalName,SchemaName,MetadataId,EntitySetName,OwnershipType,PrimaryNameAttribute,IsAuditEnabled"
            } catch {
                Write-Host "Waiting for table $logical to become visible ($attempt of 8)..."
                Start-Sleep -Seconds 15
            }
        }
        if (-not $created) { throw "Table $logical could not be found after creation and publish. Re-run the script; completed items are skipped." }
        $entities[$logical] = $created
        if (-not $wasCreated) { $attributeMap[$logical] = @{ 'ncsau_name' = $true }; [void]$touchedEntities.Add($logical); continue }
        $attributeMap[$logical] = @{ 'ncsau_name' = $true }
        [void]$touchedEntities.Add($logical)
        Write-ApplyLog 'Create' 'Table' $table.name "$owner, auditing on"
        $applied.Created++
    }

    # 3. Existing tables into the target solution without subcomponents
    foreach ($table in $schema.tables) {
        $logical = $table.name.ToLowerInvariant()
        $entity = $entities[$logical]
        if ($solutionComponents.ContainsKey([string]$entity.MetadataId)) { continue }
        if ($touchedEntities.Contains($logical)) { continue }   # created above with the solution header
        $body = @{
            ComponentId               = $entity.MetadataId
            ComponentType             = 1
            SolutionUniqueName        = $solutionName
            AddRequiredComponents     = $false
            DoNotIncludeSubcomponents = $true
        }
        Invoke-DvWrite 'AddSolutionComponent' $body | Out-Null
        $solutionComponents[[string]$entity.MetadataId] = $true
        Write-ApplyLog 'Include' 'Table' $table.name 'without subcomponents'
        $applied.Included++
    }

    # 4. Columns (non-lookup)
    foreach ($table in $schema.tables) {
        $logical = $table.name.ToLowerInvariant()
        foreach ($column in $table.columns) {
            if ($column.type -eq 'Lookup') { continue }
            if ($attributeMap[$logical][$column.name.ToLowerInvariant()]) { Write-ApplyLog 'Skip' 'Column' "$logical.$($column.name)" 'exists'; $applied.Skipped++; continue }
            Invoke-DvWrite "EntityDefinitions(LogicalName='$logical')/Attributes" (New-AttributeBody $column) | Out-Null
            $attributeMap[$logical][$column.name.ToLowerInvariant()] = $true
            [void]$touchedEntities.Add($logical)
            Write-ApplyLog 'Create' 'Column' "$logical.$($column.name)" $column.type
            $applied.Created++
        }
    }

    # 5. Lookups as one-to-many relationships
    foreach ($table in $schema.tables) {
        $logical = $table.name.ToLowerInvariant()
        foreach ($column in @($table.columns | Where-Object { $_.type -eq 'Lookup' })) {
            if ($attributeMap[$logical][$column.name.ToLowerInvariant()]) { Write-ApplyLog 'Skip' 'Lookup' "$logical.$($column.name)" 'exists'; $applied.Skipped++; continue }
            $relationName = Relation-Name $logical $column
            if ($relationships.ContainsKey($relationName)) { throw "Relationship $relationName exists without its lookup; stopping for review." }
            $body = @{
                '@odata.type'        = 'Microsoft.Dynamics.CRM.OneToManyRelationshipMetadata'
                SchemaName           = $relationName
                ReferencedEntity     = $column.target.ToLowerInvariant()
                ReferencedAttribute  = "$($column.target.ToLowerInvariant())id"
                ReferencingEntity    = $logical
                CascadeConfiguration = New-Cascade $column
                Lookup               = @{
                    '@odata.type' = 'Microsoft.Dynamics.CRM.LookupAttributeMetadata'
                    SchemaName    = $column.name
                    DisplayName   = New-Label (Get-DisplayName $column)
                    RequiredLevel = New-RequiredLevel
                }
            }
            Invoke-DvWrite 'RelationshipDefinitions' $body | Out-Null
            $attributeMap[$logical][$column.name.ToLowerInvariant()] = $true
            $relationships[$relationName] = $true
            [void]$touchedEntities.Add($logical)
            Write-ApplyLog 'Create' 'Relationship' $relationName "$logical.$($column.name) -> $($column.target)"
            $applied.Created++
        }
    }

    # 6. Alternate keys (index builds asynchronously)
    foreach ($key in $schema.keys) {
        $existingKeys = @(Get-DvCollection "EntityDefinitions(LogicalName='$($key.table)')/Keys?`$select=SchemaName")
        if (@($existingKeys | Where-Object { $_.SchemaName -ieq $key.name }).Count) { Write-ApplyLog 'Skip' 'Key' $key.name 'exists'; $applied.Skipped++; continue }
        $body = @{
            SchemaName    = $key.name
            DisplayName   = New-Label (($key.name -replace '^ncsau_ak_', '') -replace '_', ' ')
            KeyAttributes = @($key.columns)
        }
        Invoke-DvWrite "EntityDefinitions(LogicalName='$($key.table)')/Keys" $body | Out-Null
        [void]$touchedEntities.Add($key.table)
        Write-ApplyLog 'Create' 'Key' $key.name ($key.columns -join ' + ')
        $applied.Created++
    }
}
catch {
    Write-ApplyLog 'Failed' 'Error' '-' $_.Exception.Message
    Write-Host "Stopped at the first failure. Components created so far are kept; fix the cause and re-run (completed items are skipped). Log: $applyLog" -ForegroundColor Red
    throw
}
finally {
    # 7. Publish only what this run touched (never PublishAllXml, to avoid publishing other teams' drafts)
    if ($touchedEntities.Count -or $touchedChoices.Count) {
        $xml = '<importexportxml><entities>' + (($touchedEntities | ForEach-Object { "<entity>$_</entity>" }) -join '') +
               '</entities><optionsets>' + (($touchedChoices | ForEach-Object { "<optionset>$_</optionset>" }) -join '') +
               '</optionsets></importexportxml>'
        try {
            Invoke-DvWrite 'PublishXml' @{ ParameterXml = $xml } | Out-Null
            Write-ApplyLog 'Publish' 'Customisation' "$($touchedEntities.Count) tables, $($touchedChoices.Count) choices"
        } catch {
            Write-ApplyLog 'Failed' 'Publish' '-' $_.Exception.Message
        }
    }
}

Write-Host "`nApplied: $($applied.Created) created, $($applied.Included) tables included, $($applied.Skipped) skipped. Log: $applyLog"
Write-Host 'Next: re-run with -WhatIf (expect 0 creates), then check key index status is Active before relying on the keys.'
