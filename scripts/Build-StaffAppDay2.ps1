<#
.SYNOPSIS
  Plans the Day 2 staff app slice (HS-01, LQ-03 to LQ-05).
.DESCRIPTION
  Read-only by default. The write path is intentionally disabled until the
  generated form and view definitions and app dependencies have been verified.
#>
[CmdletBinding()]
param(
    [switch] $WhatIf,
    [switch] $Apply
)

$ErrorActionPreference = 'Stop'
if ($WhatIf -and $Apply) { throw 'Specify either -WhatIf or -Apply, not both.' }
if ($Apply) {
    throw 'Apply is not implemented. Do not use this script to change the environment.'
}

$helper = Join-Path $PSScriptRoot 'Invoke-Dataverse.ps1'
$solutionName = 'ncsau_NCSStudentJourneyPhase2v2'
$appId = 'c6ddc2d2-d5f0-f111-84eb-6045bd40e647'
$logDir = Join-Path $PSScriptRoot '..\logs'
if (-not (Test-Path -LiteralPath $logDir)) {
    New-Item -ItemType Directory -Path $logDir | Out-Null
}
$logPath = Join-Path $logDir ("staffapp-day2-{0}.log" -f (Get-Date -Format 'yyyyMMdd-HHmmss'))
function Write-Plan([string] $Message) {
    $line = '{0} {1}' -f (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'), $Message
    Add-Content -LiteralPath $logPath -Value $line
    Write-Host $line
}
function Get-Records([string] $Path) {
    $response = & $helper -Path $Path -Raw
    if ($response.PSObject.Properties['@odata.nextLink']) {
        throw "The query returned multiple pages; refusing an incomplete plan: $Path"
    }
    if (-not $response.PSObject.Properties['value']) {
        throw "The query did not return a collection: $Path"
    }
    return @($response.value)
}

Write-Plan 'WHATIF: read-only discovery. No environment changes will be made.'
Write-Plan 'WARNING: this is a planning-only script. -Apply is not implemented.'
$solution = @(Get-Records "solutions?`$select=solutionid,uniquename&`$filter=uniquename eq '$solutionName'")
if ($solution.Count -ne 1) { throw "Expected one target solution, found $($solution.Count)." }
$app = & $helper -Path "appmodules($appId)?`$select=appmoduleid,uniquename,name" -Raw
if ($app.uniquename -cne 'ncsau_AdmissionsWorkspace') { throw 'App ID does not match the expected app.' }
$solutionId = $solution[0].solutionid
$components = @(Get-Records "solutioncomponents?`$select=objectid,componenttype&`$filter=_solutionid_value eq $solutionId and (componenttype eq 60 or componenttype eq 26)")
$forms = @(Get-Records "systemforms/Microsoft.Dynamics.CRM.RetrieveUnpublishedMultiple()?`$select=formid,name,objecttypecode,type,formxml&`$filter=(objecttypecode eq 'lead' or objecttypecode eq 'ncsau_recommendation' or objecttypecode eq 'ncsau_scoringrule') and (type eq 2 or type eq 7)")
$views = @(Get-Records "savedqueries/Microsoft.Dynamics.CRM.RetrieveUnpublishedMultiple()?`$select=savedqueryid,name,returnedtypecode,querytype,fetchxml&`$filter=(returnedtypecode eq 'lead' or returnedtypecode eq 'ncsau_recommendation' or returnedtypecode eq 'ncsau_scoringrule') and querytype eq 0")
$lead = & $helper -Path "EntityDefinitions(LogicalName='lead')?`$select=LogicalName,IsQuickCreateEnabled&`$expand=Attributes(`$select=LogicalName,AttributeType),OneToManyRelationships(`$select=SchemaName,ReferencingEntity,ReferencingAttribute)" -Raw
$template = @($forms | Where-Object { $_.objecttypecode -eq 'lead' -and $_.type -eq 2 -and $_.formxml } | Select-Object -First 1)
if ($template.Count -ne 1) { throw 'No existing Lead main form is available to inspect.' }
$templateXml = [xml]$template[0].formxml
if (-not $templateXml.SelectSingleNode('//control[@datafieldname]')) { throw 'Lead main form has no field controls.' }
Write-Plan "Lead form template: $($template[0].name) ($($template[0].formid)); control classes and structure available."

function Test-Owned([string] $Id, [int] $Type) {
    return @($components | Where-Object { $_.objectid -eq $Id -and $_.componenttype -eq $Type }).Count -gt 0
}
function Plan-Form([string] $Table, [string] $Name, [int] $Type, [string] $AutoName) {
    $existing = @($forms | Where-Object { $_.objecttypecode -eq $Table -and $_.name -eq $Name })
    if ($existing.Count -gt 0) {
        Write-Plan "SKIP form $Table / ${Name}: name already exists; preserve unchanged."
        return
    }
    $auto = @($forms | Where-Object { $_.objecttypecode -eq $Table -and $_.type -eq $Type -and $_.name -eq $AutoName })
    if ($AutoName -and $auto.Count -eq 1 -and (Test-Owned $auto[0].formid 60)) {
        Write-Plan "UPDATE form $Table / $AutoName -> ${Name}: direct target solution membership confirmed."
    } else {
        Write-Plan "CREATE form $Table / ${Name}: auto-created candidate is not confirmed as a target solution component."
    }
}
function Plan-View([string] $Table, [string] $Name, [string] $AutoName) {
    $existing = @($views | Where-Object { $_.returnedtypecode -eq $Table -and $_.name -eq $Name })
    if ($existing.Count -gt 0) {
        Write-Plan "SKIP view $Table / ${Name}: name already exists; preserve unchanged."
        return
    }
    $auto = @($views | Where-Object { $_.returnedtypecode -eq $Table -and $_.name -eq $AutoName })
    if ($AutoName -and $auto.Count -eq 1 -and (Test-Owned $auto[0].savedqueryid 26)) {
        Write-Plan "UPDATE view $Table / $AutoName -> ${Name}: direct target solution membership confirmed."
    } else {
        Write-Plan "CREATE view $Table / ${Name}: auto-created candidate is not confirmed as a target solution component."
    }
}

Plan-Form 'lead' 'Prospect 360' 2 ''
if ($lead.IsQuickCreateEnabled -eq $true) {
    Plan-Form 'lead' 'Prospect Quick Create' 7 ''
} else {
    Write-Plan 'SKIP form lead / Prospect Quick Create: Quick Create is not enabled. Record this in section 8 of docs\EXISTING_COMPONENTS.md before applying.'
}
Plan-Form 'ncsau_recommendation' 'Next Best Action' 2 'Information'
Plan-Form 'ncsau_scoringrule' 'Intent Scoring Rule' 2 'Information'
Plan-View 'lead' 'Hot Prospects' ''
Plan-View 'lead' 'Adviser Action Required' ''
Plan-View 'ncsau_recommendation' 'Proposed Actions' 'Active Next Best Actions'
Plan-View 'ncsau_recommendation' 'Accepted or Modified Actions' 'Inactive Next Best Actions'
Plan-View 'ncsau_scoringrule' 'Active Scoring Rules' 'Active Intent Scoring Rules'
Plan-View 'ncsau_scoringrule' 'Inactive Scoring Rules' 'Inactive Intent Scoring Rules'

$leadFields = @(
    'subject','firstname','lastname','emailaddress1','mobilephone','companyname','ownerid',
    'ncsau_engagementstage','ncsau_applicanttype','ncsau_primaryprogram','ncsau_intendedintake',
    'ncsau_studypreference','ncsau_intentscore','ncsau_intentband','ncsau_scorecalculatedon',
    'ncsau_scoredrivers','ncsau_ainextaction','ncsau_followuprequired','ncsau_followupdue',
    'ncsau_marketingconsent','ncsau_advisercontactrequested','ncsau_consentstatus',
    'ncsau_aiconversationsummary','ncsau_aisessionid','ncsau_entrypageurl',
    'ncsau_leadcapturemethod','ncsau_leadcapturetimestamp','ncsau_lastmeaningfulengagement'
)
foreach ($field in $leadFields) {
    if (@($lead.Attributes | Where-Object LogicalName -eq $field).Count -eq 0) {
        Write-Plan "MISSING lead field ${field}: omit from form; assess impact on views."
    }
}
foreach ($table in @('ncsau_engagementevent','ncsau_programinterest','ncsau_recommendation','ncsau_recruitmentfollowup')) {
    $relationships = @($lead.OneToManyRelationships | Where-Object { $_.ReferencingEntity -eq $table -and $_.ReferencingAttribute -eq 'ncsau_lead' })
    if ($relationships.Count -ne 1) {
        Write-Plan "SKIP subgrid ${table}: expected one relationship through ncsau_lead; found $($relationships.Count)."
    } else {
        Write-Plan "Relationship $table : $($relationships[0].SchemaName)."
    }
}
$followupViews = @(Get-Records "savedqueries?`$select=name,fetchxml&`$filter=returnedtypecode eq 'ncsau_recruitmentfollowup' and querytype eq 0")
$dueSorted = @($followupViews | Where-Object {
    $fetch = [xml]$_.fetchxml
    $null -ne $fetch.SelectSingleNode('/fetch/entity/order[@attribute="ncsau_duedate" and (@descending="false" or not(@descending))]')
})
if ($dueSorted.Count -eq 0) {
    Write-Plan 'SKIP Recruitment Follow-ups subgrid: no view sorted by due date ascending; omission approved in A29.'
} else {
    Write-Plan "Recruitment Follow-ups has $($dueSorted.Count) candidate due-date-sorted view(s)."
}
$intent = & $helper -Path "EntityDefinitions(LogicalName='lead')/Attributes(LogicalName='ncsau_intentband')/Microsoft.Dynamics.CRM.PicklistAttributeMetadata?`$select=LogicalName&`$expand=OptionSet,GlobalOptionSet" -Raw
$hot = @($intent.OptionSet.Options | Where-Object { @($_.Label.LocalizedLabels | Where-Object { $_.Label -eq 'Hot' -and $_.LanguageCode -eq 1033 }).Count -gt 0 })
if ($hot.Count -ne 1) { throw "Expected one Hot option, found $($hot.Count)." }
Write-Plan "Hot option resolved from metadata: $($hot[0].Value)."
Write-Plan 'PLAN AddAppComponents: new or renamed forms and views only. Sitemap and form order remain unchanged.'
Write-Plan 'PLAN PublishXml: lead, ncsau_recommendation, ncsau_scoringrule and the app module only. Publishing lead can also publish pending Lead changes.'
Write-Plan 'BLOCKED: form/view XML generation, app selection, publish and validation after publish are not implemented. Do not run -Apply.'
$validation = & $helper -Path "ValidateApp(AppModuleId=$appId)" -Raw
foreach ($issue in @($validation.AppValidationResponse.ValidationIssueList)) {
    Write-Plan ("CURRENT VALIDATION {0}: {1} {2}" -f $issue.ErrorType, $issue.DisplayName, $issue.Message)
    foreach ($required in @($issue.RequiredComponents)) {
        Write-Plan ("  Required: {0} ({1})" -f $required.DisplayName, $required.SchemaName)
    }
}
Write-Plan "Plan log: $logPath"
