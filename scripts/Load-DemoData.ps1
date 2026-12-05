<#
.SYNOPSIS
Loads demo data for NCS Student Journey Phase 2 v2 (docs/DESIGN.md 0.2 section 9).

.DESCRIPTION
-ConfigurationOnly creates the reference data: 6 program intakes, 16 checklist rules,
9 eligibility rules, 2 approved pathways and 8 intent scoring rules.

- Reuses the existing program records NCS-PMT-101, NCS-AI-301 and NCS-CLD-101 (matched by
  ncsau_programcode). Program records are never created or changed.
- All reads and writes go through Invoke-Dataverse.ps1. Writes use -AllowWrite; data rows do
  not need MSCRM.SolutionUniqueName.
- Idempotent: every row is matched by its primary name column. An existing row is skipped and
  never updated.
- No option values are hard-coded. Every choice value (including ncsau_eventtype on
  ncsau_engagementevent and the local intake campus) is resolved by label from live metadata.
- Lookup navigation properties and entity set names are also read from metadata.
- Run with -WhatIf to plan only. Without -WhatIf the script re-plans, asks for confirmation,
  then creates only the rows marked CREATE. Any BLOCKED line stops the apply.

-Personas (Alex Morgan, Priya Sharma, Sam Nguyen) is not implemented yet.

.EXAMPLE
.\scripts\Load-DemoData.ps1 -ConfigurationOnly -WhatIf
.\scripts\Load-DemoData.ps1 -ConfigurationOnly
#>
[CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'High')]
param(
    [switch] $ConfigurationOnly,
    [switch] $Personas
)

$ErrorActionPreference = 'Stop'
$environment = 'https://ncsaueducationdemo.crm6.dynamics.com'
$apiRoot = "$environment/api/data/v9.2/"
$helper = Join-Path $PSScriptRoot 'Invoke-Dataverse.ps1'

if ($Personas) { throw '-Personas is not implemented yet. Load the configuration data first.' }
if (-not $ConfigurationOnly) { throw 'Specify -ConfigurationOnly. Persona loading is a later step.' }

# ------------------------------------------------------------------ helpers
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

function ConvertTo-ODataString([string] $Value) {
    # OData string literal with doubled quotes (Pre-Master's), then URL-encoded.
    [Uri]::EscapeDataString("'" + $Value.Replace("'", "''") + "'")
}

$logDir = Join-Path $PSScriptRoot '..\logs'
$planLog = Join-Path $logDir 'demodata-plan-latest.log'
New-Item -ItemType Directory -Force -Path $logDir -WhatIf:$false | Out-Null
Set-Content -LiteralPath $planLog -Value "Configuration data plan $(Get-Date -Format u)" -WhatIf:$false

$counts = [ordered]@{ Create = 0; Skip = 0; Blocked = 0; Info = 0 }
function Write-Plan([string] $Action, [string] $Kind, [string] $Name, [string] $Detail = '') {
    $script:counts[$Action]++
    $line = "{0,-7} {1,-18} {2} {3}" -f $Action.ToUpperInvariant(), $Kind, $Name, $Detail
    switch ($Action) {
        'Blocked' { Write-Host $line -ForegroundColor Yellow }
        'Info'    { Write-Host $line -ForegroundColor DarkGray }
        default   { Write-Host $line }
    }
    Add-Content -LiteralPath $planLog -Value $line -WhatIf:$false
}

# ------------------------------------------------------------------ metadata
$tableMeta = @{}
function Get-TableMeta([string] $Table) {
    if ($script:tableMeta.ContainsKey($Table)) { return $script:tableMeta[$Table] }
    $e = Get-Dv "EntityDefinitions(LogicalName='$Table')?`$select=LogicalName,EntitySetName,PrimaryIdAttribute,PrimaryNameAttribute"
    if (-not $e.EntitySetName -or -not $e.PrimaryNameAttribute -or -not $e.PrimaryIdAttribute) {
        throw "Incomplete metadata for $Table."
    }
    $attrs = @{}
    foreach ($a in (Get-DvCollection "EntityDefinitions(LogicalName='$Table')/Attributes?`$select=LogicalName,AttributeType")) {
        $attrs[$a.LogicalName] = $a
    }
    $nav = @{}
    foreach ($r in (Get-DvCollection "EntityDefinitions(LogicalName='$Table')/ManyToOneRelationships?`$select=ReferencingAttribute,ReferencingEntityNavigationPropertyName,ReferencedEntity")) {
        $nav["$($r.ReferencingAttribute)|$($r.ReferencedEntity)"] = $r.ReferencingEntityNavigationPropertyName
    }
    $meta = [pscustomobject]@{
        Table = $Table; SetName = $e.EntitySetName; IdAttr = $e.PrimaryIdAttribute
        NameAttr = $e.PrimaryNameAttribute; Attributes = $attrs; Nav = $nav
    }
    $script:tableMeta[$Table] = $meta
    $meta
}

$optionCache = @{}
function Get-Options([string] $Table, [string] $Attribute) {
    $key = "$Table.$Attribute"
    if ($script:optionCache.ContainsKey($key)) { return $script:optionCache[$key] }
    $m = Get-Dv "EntityDefinitions(LogicalName='$Table')/Attributes(LogicalName='$Attribute')/Microsoft.Dynamics.CRM.PicklistAttributeMetadata?`$select=LogicalName&`$expand=OptionSet,GlobalOptionSet"
    $set = if ($m.OptionSet -and $m.OptionSet.Options) { $m.OptionSet } else { $m.GlobalOptionSet }
    $options = foreach ($o in $set.Options) {
        $labels = @($o.Label.UserLocalizedLabel.Label) + @($o.Label.LocalizedLabels | ForEach-Object { $_.Label }) |
            Where-Object { $_ } | Select-Object -Unique
        [pscustomobject]@{ Value = [int]$o.Value; Labels = $labels }
    }
    $script:optionCache[$key] = @($options)
    $script:optionCache[$key]
}

function Resolve-Option([string] $Table, [string] $Attribute, [string] $Label) {
    $found = @(Get-Options $Table $Attribute | Where-Object {
        $_.Labels | Where-Object { $_.Trim() -ieq $Label.Trim() }
    })
    if ($found.Count -eq 1) { return $found[0].Value }
    if ($found.Count -eq 0) { throw "No option labelled '$Label' on $Table.$Attribute" }
    throw "More than one option labelled '$Label' on $Table.$Attribute"
}

# ------------------------------------------------------------------ verify target tables
$tables = 'ncsau_program', 'ncsau_programintake', 'ncsau_checklistrule', 'ncsau_eligibilityrule',
          'ncsau_pathway', 'ncsau_scoringrule', 'ncsau_engagementevent'
$missingTable = $false
foreach ($t in $tables) {
    if (-not (Get-TableMeta $t)) { Write-Plan 'Blocked' 'Table' $t 'Table not found'; $missingTable = $true }
}
if ($missingTable) { throw 'Required tables are missing; nothing planned.' }

# ------------------------------------------------------------------ existing programs (read only)
$programMeta = Get-TableMeta 'ncsau_program'
$programs = [ordered]@{
    'NCS-PMT-101' = "Pre-Master's in Technology"
    'NCS-AI-301'  = 'Bachelor Pathway in Artificial Intelligence'
    'NCS-CLD-101' = 'Diploma of Cloud Technology'
}
$programIds = @{}
foreach ($code in $programs.Keys) {
    $programRows = @(Get-DvCollection "$($programMeta.SetName)?`$select=$($programMeta.IdAttr),ncsau_name,ncsau_programcode,statecode&`$filter=ncsau_programcode eq $(ConvertTo-ODataString $code)")
    if ($programRows.Count -ne 1 -or $programRows[0].ncsau_name -cne $programs[$code] -or $programRows[0].statecode -ne 0) {
        Write-Plan 'Blocked' 'Program' $code "Expected one active record named '$($programs[$code])'; found $($programRows.Count). Programs are not created or changed."
        continue
    }
    $programIds[$code] = $programRows[0].($programMeta.IdAttr)
    Write-Plan 'Info' 'Program (reuse)' "$code $($programRows[0].ncsau_name)" "id $($programIds[$code]); unchanged"
}

# Show intakes that already exist for these programs (for example from the Phase Two team).
$intakeMeta = Get-TableMeta 'ncsau_programintake'
foreach ($code in $programIds.Keys) {
    $existing = @(Get-DvCollection "$($intakeMeta.SetName)?`$select=$($intakeMeta.NameAttr)&`$filter=_ncsau_program_value eq $($programIds[$code])")
    foreach ($row in $existing) { Write-Plan 'Info' 'Existing intake' "$code" "'$($row.($intakeMeta.NameAttr))'" }
}

# ------------------------------------------------------------------ row specifications
# Field kinds: Text, Int, Bool, Date (yyyy-MM-dd), Choice (by label), Lookup (program code),
# Auto (value written according to the live column type; used for the existing AcademicYear).
$rows = [System.Collections.Generic.List[object]]::new()
function Add-Row([string] $Kind, [string] $Table, [string] $Name, [object[]] $Fields) {
    $script:rows.Add([pscustomobject]@{ Kind = $Kind; Table = $Table; Name = $Name; Fields = $Fields })
}
function F([string] $Attr, [string] $Type, $Value) { [pscustomobject]@{ Attr = $Attr; Type = $Type; Value = $Value } }

# 1. Program intakes (6). Section 9 gives months only; start and close dates are demo assumptions (A26).
$intakes = @(
    @{ Code = 'NCS-PMT-101'; Campus = 'NCS AU MEL' },
    @{ Code = 'NCS-AI-301';  Campus = 'NCS AU MEL' },
    @{ Code = 'NCS-CLD-101'; Campus = 'NCS AU SYD' }
)
$terms = @(
    @{ Label = 'February 2027'; Start = '2027-02-22'; Close = '2027-01-25' },
    @{ Label = 'July 2027';     Start = '2027-07-19'; Close = '2027-06-21' }
)
foreach ($i in $intakes) {
    foreach ($term in $terms) {
        Add-Row 'Program intake' 'ncsau_programintake' "$($i.Code) $($term.Label) $($i.Campus)" @(
            (F 'ncsau_program' 'Lookup' $i.Code),
            (F 'ncsau_academicyear' 'Auto' '2027'),
            (F 'ncsau_campus' 'Choice' $i.Campus),
            (F 'ncsau_startdate' 'Date' $term.Start),
            (F 'ncsau_applicationclosedate' 'Date' $term.Close),
            (F 'ncsau_isopen' 'Bool' $true)
        )
    }
}

# 2. Checklist rules (16): International x 3 documents, Domestic x 2 documents, on each course;
#    CV optional for Pre-Master's (all applicant types).
$guidance = @{
    'Academic Transcript' = 'Upload your most recent academic transcript showing all subjects and results.'
    'Identity Document'   = 'Upload a clear copy of the photo page of your passport or another government-issued identity document.'
    'English Test Result' = 'Upload your English test result (for example IELTS Academic) showing overall and band scores.'
    'CV'                  = 'Optional: upload your CV, including any work experience in technology.'
}
foreach ($code in $programs.Keys) {
    foreach ($spec in @(
        @{ Applicant = 'International'; Docs = 'Academic Transcript', 'Identity Document', 'English Test Result' },
        @{ Applicant = 'Domestic';      Docs = 'Academic Transcript', 'Identity Document' })) {
        foreach ($doc in $spec.Docs) {
            Add-Row 'Checklist rule' 'ncsau_checklistrule' "$code $($spec.Applicant) $doc" @(
                (F 'ncsau_program' 'Lookup' $code),
                (F 'ncsau_applicanttype' 'Choice' $spec.Applicant),
                (F 'ncsau_documenttype' 'Choice' $doc),
                (F 'ncsau_ismandatory' 'Bool' $true),
                (F 'ncsau_guidance' 'Text' $guidance[$doc]),
                (F 'ncsau_effectivefrom' 'Date' '2026-01-01'),
                (F 'ncsau_version' 'Text' '1')
            )
        }
    }
}
Add-Row 'Checklist rule' 'ncsau_checklistrule' 'NCS-PMT-101 All applicants CV (optional)' @(
    (F 'ncsau_program' 'Lookup' 'NCS-PMT-101'),
    (F 'ncsau_documenttype' 'Choice' 'CV'),
    (F 'ncsau_ismandatory' 'Bool' $false),
    (F 'ncsau_guidance' 'Text' $guidance['CV']),
    (F 'ncsau_effectivefrom' 'Date' '2026-01-01'),
    (F 'ncsau_version' 'Text' '1')
)

# 3. Eligibility rules (9). Section 9 rows with two evidence fields (EnglishOverall / EnglishMinBand)
#    are split into one rule per evidence field so each rule has a single comparable value.
$eligibility = @(
    @('NCS-PMT-101', 'Academic Entry',   'QualificationLevel', 'At Least', 'Bachelor', 'Completed bachelor degree or higher.'),
    @('NCS-PMT-101', 'English Language', 'EnglishOverall',     'At Least', '6.5', 'IELTS Academic overall 6.5 or equivalent.'),
    @('NCS-PMT-101', 'English Language', 'EnglishMinBand',     'At Least', '6.0', 'No IELTS Academic band below 6.0.'),
    @('NCS-PMT-101', 'Identity',         'IdentityDocument',   'Exists',   'Accepted', 'An accepted identity document is on file.'),
    @('NCS-AI-301',  'Academic Entry',   'AggregateScore',     'At Least', '70', 'Secondary aggregate score (for example ATAR) of 70 or higher.'),
    @('NCS-AI-301',  'English Language', 'EnglishOverall',     'At Least', '6.0', 'IELTS Academic overall 6.0 or equivalent.'),
    @('NCS-AI-301',  'English Language', 'EnglishMinBand',     'At Least', '5.5', 'No IELTS Academic band below 5.5.'),
    @('NCS-CLD-101', 'Academic Entry',   'QualificationLevel', 'At Least', 'Secondary', 'Completed secondary schooling (Year 12) or higher.'),
    @('NCS-CLD-101', 'English Language', 'EnglishOverall',     'At Least', '5.5', 'IELTS Academic overall 5.5 or equivalent.')
)
foreach ($r in $eligibility) {
    Add-Row 'Eligibility rule' 'ncsau_eligibilityrule' "$($r[0]) $($r[1]) $($r[2]) v1" @(
        (F 'ncsau_program' 'Lookup' $r[0]),
        (F 'ncsau_ruletype' 'Choice' $r[1]),
        (F 'ncsau_description' 'Text' $r[5]),
        (F 'ncsau_evidencefield' 'Text' $r[2]),
        (F 'ncsau_operator' 'Choice' $r[3]),
        (F 'ncsau_requiredvalue' 'Text' $r[4]),
        (F 'ncsau_ismandatory' 'Bool' $true),
        (F 'ncsau_version' 'Text' '1'),
        (F 'ncsau_effectivefrom' 'Date' '2026-01-01'),
        (F 'ncsau_policyreference' 'Text' 'Demo admissions policy v1 (fictitious)')
    )
}

# 4. Approved pathways (2).
Add-Row 'Pathway' 'ncsau_pathway' "Pre-Master's in Technology to Bachelor Pathway in Artificial Intelligence" @(
    (F 'ncsau_targetprogram' 'Lookup' 'NCS-PMT-101'),
    (F 'ncsau_pathwayprogram' 'Lookup' 'NCS-AI-301'),
    (F 'ncsau_pathwaytype' 'Choice' 'Packaged'),
    (F 'ncsau_addressesruletype' 'Choice' 'Academic Entry'),
    (F 'ncsau_entryrequirementsummary' 'Text' 'Secondary aggregate score of 70 or higher; IELTS Academic 6.0 overall with no band below 5.5.'),
    (F 'ncsau_progressionoutcome' 'Text' "Successful completion meets the academic entry requirement for Pre-Master's in Technology."),
    (F 'ncsau_isactive' 'Bool' $true)
)
Add-Row 'Pathway' 'ncsau_pathway' "Pre-Master's in Technology to Diploma of Cloud Technology" @(
    (F 'ncsau_targetprogram' 'Lookup' 'NCS-PMT-101'),
    (F 'ncsau_pathwayprogram' 'Lookup' 'NCS-CLD-101'),
    (F 'ncsau_pathwaytype' 'Choice' 'Alternative Course'),
    (F 'ncsau_addressesruletype' 'Choice' 'Academic Entry'),
    (F 'ncsau_entryrequirementsummary' 'Text' 'Completed secondary schooling; IELTS Academic 5.5 overall.'),
    (F 'ncsau_progressionoutcome' 'Text' 'Alternative course for applicants without a bachelor degree; builds cloud skills towards further study.'),
    (F 'ncsau_isactive' 'Bool' $true)
)

# 5. Intent scoring rules (8). Event type value looked up by label on ncsau_engagementevent.ncsau_eventtype.
$scoring = @(
    @('Conversation Started', 5, 1), @('Program Viewed', 5, 3), @('Program Compared', 10, 1),
    @('Admissions Question', 10, 1), @('Entry Requirement Question', 10, 1), @('Consent Accepted', 5, 1),
    @('Lead Captured', 20, 1), @('Application Intent', 25, 1)
)
foreach ($s in $scoring) {
    Add-Row 'Scoring rule' 'ncsau_scoringrule' $s[0] @(
        (F 'ncsau_eventtype' 'EventType' $s[0]),
        (F 'ncsau_eventtypelabel' 'Text' $s[0]),
        (F 'ncsau_points' 'Int' $s[1]),
        (F 'ncsau_maxoccurrences' 'Int' $s[2]),
        (F 'ncsau_isactive' 'Bool' $true)
    )
}

# ------------------------------------------------------------------ plan
function Build-Body([object] $Row) {
    $meta = Get-TableMeta $Row.Table
    $body = [ordered]@{ $meta.NameAttr = $Row.Name }
    $shown = [System.Collections.Generic.List[string]]::new()
    $problems = [System.Collections.Generic.List[string]]::new()
    foreach ($f in $Row.Fields) {
        $attr = $meta.Attributes[$f.Attr]
        if (-not $attr) { $problems.Add("column $($f.Attr) not found"); continue }
        try {
            switch ($f.Type) {
                'Lookup' {
                    $target = 'ncsau_program'
                    $nav = $meta.Nav["$($f.Attr)|$target"]
                    if (-not $nav) { throw "no relationship $($f.Attr) -> $target" }
                    if (-not $programIds.ContainsKey($f.Value)) { throw "program $($f.Value) not resolved" }
                    $body["$nav@odata.bind"] = "/$($programMeta.SetName)($($programIds[$f.Value]))"
                    $shown.Add("$($f.Attr)=$($f.Value)")
                }
                'Choice' {
                    $v = Resolve-Option $Row.Table $f.Attr $f.Value
                    $body[$f.Attr] = $v
                    $shown.Add("$($f.Attr)=$($f.Value) ($v)")
                }
                'EventType' {
                    $v = Resolve-Option 'ncsau_engagementevent' 'ncsau_eventtype' $f.Value
                    $body[$f.Attr] = $v
                    $shown.Add("$($f.Attr)=$v")
                }
                'Auto' {
                    switch ($attr.AttributeType) {
                        { $_ -in 'String', 'Memo' } { $body[$f.Attr] = [string]$f.Value; $shown.Add("$($f.Attr)='$($f.Value)'") }
                        'Integer'  { $body[$f.Attr] = [int]$f.Value; $shown.Add("$($f.Attr)=$($f.Value)") }
                        'Picklist' { $v = Resolve-Option $Row.Table $f.Attr $f.Value; $body[$f.Attr] = $v; $shown.Add("$($f.Attr)=$($f.Value) ($v)") }
                        default    { throw "Unsupported type $($attr.AttributeType) for $($f.Attr)" }
                    }
                }
                'Int'  { $body[$f.Attr] = [int]$f.Value; $shown.Add("$($f.Attr)=$($f.Value)") }
                'Bool' { $body[$f.Attr] = [bool]$f.Value; $shown.Add("$($f.Attr)=$([bool]$f.Value)") }
                'Date' { $body[$f.Attr] = $f.Value; $shown.Add("$($f.Attr)=$($f.Value)") }
                'Text' { $body[$f.Attr] = [string]$f.Value; $shown.Add("$($f.Attr)='$($f.Value)'") }
                default { throw "Unsupported field type $($f.Type)" }
            }
        } catch {
            $problems.Add($_.Exception.Message)
        }
    }
    [pscustomobject]@{ Body = $body; Shown = ($shown -join '; '); Problems = $problems }
}

function Find-Existing([object] $Row) {
    $meta = Get-TableMeta $Row.Table
    @(Get-DvCollection "$($meta.SetName)?`$select=$($meta.IdAttr)&`$filter=$($meta.NameAttr) eq $(ConvertTo-ODataString $Row.Name)")
}

$toCreate = [System.Collections.Generic.List[object]]::new()
$plannedNames = @{}
foreach ($row in $rows) {
    $key = "$($row.Table)|$($row.Name)"
    if ($plannedNames.ContainsKey($key)) { throw "Duplicate planned name: $key" }
    $plannedNames[$key] = $true
    $existing = Find-Existing $row
    if ($existing.Count -gt 1) {
        Write-Plan 'Blocked' $row.Kind $row.Name "$($existing.Count) rows have this name; resolve duplicates."
        continue
    }
    if ($existing.Count -eq 1) {
        Write-Plan 'Skip' $row.Kind $row.Name 'exists; values not checked or changed'
        continue
    }
    $built = Build-Body $row
    if ($built.Problems.Count) {
        Write-Plan 'Blocked' $row.Kind $row.Name ($built.Problems -join '; ')
        continue
    }
    Write-Plan 'Create' $row.Kind $row.Name "[$($built.Shown)]"
    $toCreate.Add([pscustomobject]@{ Row = $row; Body = $built.Body })
}

Write-Host ''
Write-Host 'Intake dates are demo assumptions (A26): starts 22 February and 19 July 2027, applications close 25 January and 21 June 2027; intakes are open.'
Write-Host 'Name checks cover visible rows only and are not atomic; confirm full row visibility and avoid concurrent loaders.'
Write-Host ("Summary: {0} create, {1} skip, {2} blocked ({3} rows in design)" -f $counts.Create, $counts.Skip, $counts.Blocked, $rows.Count)
Add-Content -LiteralPath $planLog -WhatIf:$false -Value @(
    'Intake dates are demo assumptions (A26): starts 22 February and 19 July 2027, applications close 25 January and 21 June 2027; intakes are open.'
    'Name checks cover visible rows only and are not atomic; confirm full row visibility and avoid concurrent loaders.'
    ("Summary: {0} create, {1} skip, {2} blocked ({3} rows in design)" -f $counts.Create, $counts.Skip, $counts.Blocked, $rows.Count)
)
Write-Host "Plan written to $planLog"

if ($counts.Blocked) { throw 'Resolve the BLOCKED lines before any writes.' }
if ($WhatIfPreference) { return }
if ($toCreate.Count -eq 0) { Write-Host 'Nothing to apply.'; return }
if (-not $PSCmdlet.ShouldProcess($environment, "Create $($toCreate.Count) configuration rows")) { return }

# ------------------------------------------------------------------ apply
$applyLog = Join-Path $logDir ("demodata-apply-{0}.log" -f (Get-Date -Format 'yyyyMMdd-HHmmss'))
$created = 0
foreach ($item in $toCreate) {
    $meta = Get-TableMeta $item.Row.Table
    $existing = @(Find-Existing $item.Row)
    if ($existing.Count -gt 1) { throw "Multiple rows now exist named '$($item.Row.Name)' in $($item.Row.Table)." }
    if ($existing.Count -eq 1) {
        $line = "{0:u} SKIP    {1,-18} {2} (created since plan)" -f (Get-Date), $item.Row.Kind, $item.Row.Name
    } else {
        $id = & $helper -Path $meta.SetName -Method POST -Body $item.Body -AllowWrite -ReturnEntityId -EnvironmentUrl $environment
        $created++
        $line = "{0:u} CREATED {1,-18} {2} {3}" -f (Get-Date), $item.Row.Kind, $item.Row.Name, $id
    }
    Add-Content -LiteralPath $applyLog -Value $line
    Write-Host $line
}
Write-Host "Created $created rows. Log: $applyLog"
Write-Host 'Next: re-run with -ConfigurationOnly -WhatIf (expect 0 creates).'
