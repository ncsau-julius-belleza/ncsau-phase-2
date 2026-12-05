<#
.SYNOPSIS
  Repairs the Admissions Workspace app shell: fixes the sitemap entries and adds the sitemap tables to the app.

.DESCRIPTION
  Day 2 slice, step 1 follow-up (HS-01, FR-ASM-001). Read-only unless -Apply is given.
  Changes only components owned by the target solution: app ncsau_AdmissionsWorkspace and its sitemap.
  - Sitemap: Applications points to ncsau_application (not the system 'application' table);
    Recruitment > Adviser Actions first entry points to ncsau_recommendation (Next Best Actions);
    Support > Adviser Handover gets Open Admissions Cases (incident) and Agent Action Log (ncsau_agentactionlog);
    the two Lead entries are titled Hot Prospects and All Prospects.
  - App: AddAppComponents for every table in the sitemap, plus contact (related records and quick views).
  - Publishes only this app module and this sitemap (never PublishAllXml), then runs ValidateApp.
  No table, form, view or existing component is changed.

.EXAMPLE
  .\scripts\Repair-AdmissionsWorkspaceApp.ps1            # plan only
  .\scripts\Repair-AdmissionsWorkspaceApp.ps1 -Apply     # write, publish, validate
#>
[CmdletBinding()]
param([switch] $Apply)

$ErrorActionPreference = 'Stop'
$helper    = Join-Path $PSScriptRoot 'Invoke-Dataverse.ps1'
$appId     = 'c6ddc2d2-d5f0-f111-84eb-6045bd40e647'
$sitemapId = '05d070d1-d5f0-f111-84eb-6045bd40ec28'
$logDir    = Join-Path $PSScriptRoot '..\logs'
if (-not (Test-Path $logDir)) { New-Item -ItemType Directory -Path $logDir | Out-Null }
$logPath = Join-Path $logDir ("appshell-repair-{0}.log" -f (Get-Date -Format 'yyyyMMdd-HHmmss'))

function Write-Log([string] $Message) {
    $line = "{0} {1}" -f (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'), $Message
    Write-Host $line
    Add-Content -Path $logPath -Value $line
}

function Invoke-Write([hashtable] $Params) {
    for ($attempt = 1; $attempt -le 5; $attempt++) {
        try { return & $helper @Params -AllowWrite }
        catch {
            if ($_.Exception.Message -match '0x80071151' -and $attempt -lt 5) {
                Write-Log "Customisation lock (0x80071151); retry $attempt of 4 in 20 seconds."
                Start-Sleep -Seconds 20
            } else { throw }
        }
    }
}

function New-ShortId { ([guid]::NewGuid().ToString('N')).Substring(0, 8) }

function Set-SubAreaTitle([System.Xml.XmlElement] $SubArea, [string] $Title) {
    $doc = $SubArea.OwnerDocument
    $existing = $SubArea.SelectSingleNode('Titles')
    if ($existing) { [void]$SubArea.RemoveChild($existing) }
    $titles = $doc.CreateElement('Titles')
    $t = $doc.CreateElement('Title')
    $t.SetAttribute('LCID', '1033')
    $t.SetAttribute('Title', $Title)
    [void]$titles.AppendChild($t)
    if ($SubArea.HasChildNodes) { [void]$SubArea.InsertBefore($titles, $SubArea.FirstChild) } else { [void]$SubArea.AppendChild($titles) }
}

function Get-Group([xml] $Xml, [string] $AreaTitle, [string] $GroupTitle) {
    foreach ($area in $Xml.SelectNodes('/SiteMap/Area')) {
        $at = $area.SelectSingleNode('Titles/Title')
        if (-not $at -or $at.GetAttribute('Title') -ne $AreaTitle) { continue }
        foreach ($group in $area.SelectNodes('Group')) {
            $gt = $group.SelectSingleNode('Titles/Title')
            if ($gt -and $gt.GetAttribute('Title') -eq $GroupTitle) { return $group }
        }
    }
    throw "Sitemap group not found: $AreaTitle > $GroupTitle"
}

Write-Log ($(if ($Apply) { 'APPLY: changes the app and sitemap in ncsau_NCSStudentJourneyPhase2v2.' } else { 'WHATIF: read-only. Re-run with -Apply to write.' }))

# 1. Sitemap
$sm  = & $helper -Path "sitemaps($sitemapId)?`$select=sitemapxml,sitemapnameunique"
if ($sm.sitemapnameunique -ne 'ncsau_AdmissionsWorkspace') { throw "Unexpected sitemap: $($sm.sitemapnameunique)" }
[xml]$xml = $sm.sitemapxml
$changes = 0

foreach ($sub in @($xml.SelectNodes('//SubArea[@Entity="application"]'))) {
    Write-Log "FIX sitemap: SubArea $($sub.GetAttribute('Id')) Entity application -> ncsau_application (title Applications)."
    $sub.SetAttribute('Entity', 'ncsau_application'); Set-SubAreaTitle $sub 'Applications'; $changes++
}

$adviser = Get-Group $xml 'Recruitment' 'Adviser Actions'
if (-not $adviser.SelectSingleNode('SubArea[@Entity="ncsau_recommendation"]')) {
    $wrong = $adviser.SelectSingleNode('SubArea[@Entity="ncsau_pathwayrecommendation"]')
    if ($wrong) {
        Write-Log "FIX sitemap: Recruitment > Adviser Actions SubArea $($wrong.GetAttribute('Id')) ncsau_pathwayrecommendation -> ncsau_recommendation (Next Best Actions)."
        $wrong.SetAttribute('Entity', 'ncsau_recommendation'); Set-SubAreaTitle $wrong 'Next Best Actions'; $changes++
    } else {
        throw 'Adviser Actions has neither ncsau_recommendation nor ncsau_pathwayrecommendation; check the sitemap manually.'
    }
} else { Write-Log 'SKIP sitemap: Next Best Actions already points to ncsau_recommendation.' }

$template = $xml.SelectSingleNode('//SubArea[@Entity="ncsau_scoringrule"]')
if (-not $template) { throw 'No template SubArea (ncsau_scoringrule) found.' }
$handover = Get-Group $xml 'Support' 'Adviser Handover'
foreach ($entry in @(@{ Entity = 'incident'; Title = 'Open Admissions Cases' }, @{ Entity = 'ncsau_agentactionlog'; Title = 'Agent Action Log' })) {
    if ($handover.SelectSingleNode("SubArea[@Entity='$($entry.Entity)']")) { Write-Log "SKIP sitemap: $($entry.Title) already present."; continue }
    $new = $template.CloneNode($true)
    $new.SetAttribute('Id', "NewSubArea_$(New-ShortId)")
    $new.SetAttribute('Entity', $entry.Entity)
    foreach ($attr in 'ViewId','Url','DefaultDashboard') { if ($new.HasAttribute($attr)) { $new.RemoveAttribute($attr) } }
    Set-SubAreaTitle $new $entry.Title
    [void]$handover.AppendChild($new)
    Write-Log "ADD sitemap: Support > Adviser Handover > $($entry.Title) ($($entry.Entity))."; $changes++
}

$prospects = Get-Group $xml 'Recruitment' 'Prospects'
$leadSubs = @($prospects.SelectNodes('SubArea[@Entity="lead"]'))
$leadTitles = @('Hot Prospects', 'All Prospects')
for ($i = 0; $i -lt [Math]::Min($leadSubs.Count, 2); $i++) {
    $current = $leadSubs[$i].SelectSingleNode('Titles/Title')
    if ($current -and $current.GetAttribute('Title') -eq $leadTitles[$i]) { continue }
    Set-SubAreaTitle $leadSubs[$i] $leadTitles[$i]; $changes++
    Write-Log "FIX sitemap: Lead SubArea $($i + 1) titled $($leadTitles[$i]) (the Hot Prospects view is attached once it exists)."
}

# 2. Tables for the app
$entities = @($xml.SelectNodes('//SubArea[@Entity]') | ForEach-Object { $_.GetAttribute('Entity') }) + 'contact' | Sort-Object -Unique
Write-Log ("Tables required by the app ({0}): {1}" -f $entities.Count, ($entities -join ', '))

$app = & $helper -Path "appmodules($appId)?`$select=uniquename,appmoduleidunique"
if ($app.uniquename -ne 'ncsau_AdmissionsWorkspace') { throw "Unexpected app: $($app.uniquename)" }
$existing = @(& $helper -Path "appmodulecomponents?`$select=objectid,componenttype&`$filter=componenttype eq 1 and _appmoduleidunique_value eq $($app.appmoduleidunique)")
$existingIds = @($existing | ForEach-Object { "$($_.objectid)".ToLower() })

$toAdd = @()
foreach ($e in $entities) {
    try { $meta = & $helper -Path "EntityDefinitions(LogicalName='$e')?`$select=MetadataId,LogicalName" }
    catch { throw "Table '$e' in the sitemap does not exist. Fix the sitemap first." }
    if ($existingIds -contains "$($meta.MetadataId)".ToLower()) { Write-Log "SKIP app: $e already in the app." }
    else { $toAdd += [pscustomobject]@{ LogicalName = $e; MetadataId = $meta.MetadataId }; Write-Log "ADD app: table $e." }
}

if (-not $Apply) {
    Write-Log "PLAN: $changes sitemap change(s), $($toAdd.Count) table(s) to add, then PublishXml (this app and sitemap only) and ValidateApp."
    Write-Log "Plan log: $logPath"
    return
}

# 3. Write
if ($changes -gt 0) {
    Invoke-Write @{ Path = "sitemaps($sitemapId)"; Method = 'PATCH'; Body = @{ sitemapxml = $xml.OuterXml } } | Out-Null
    Write-Log "DONE sitemap updated ($changes change(s))."
}
if ($toAdd.Count -gt 0) {
    $components = @($toAdd | ForEach-Object { @{ '@odata.type' = 'Microsoft.Dynamics.CRM.entity'; entityid = "$($_.MetadataId)" } })
    Invoke-Write @{ Path = 'AddAppComponents'; Method = 'POST'; Body = @{ AppId = $appId; Components = $components } } | Out-Null
    Write-Log "DONE AddAppComponents: $($toAdd.Count) table(s)."
}
$publish = "<importexportxml><appmodules><appmodule>{$appId}</appmodule></appmodules><sitemaps><sitemap>{$sitemapId}</sitemap></sitemaps></importexportxml>"
Invoke-Write @{ Path = 'PublishXml'; Method = 'POST'; Body = @{ ParameterXml = $publish } } | Out-Null
Write-Log 'DONE PublishXml: app module and sitemap only.'

$validation = & $helper -Path "ValidateApp(AppModuleId=$appId)" -Raw
$issues = @($validation.AppValidationResponse.ValidationIssueList)
if ($issues.Count -eq 0 -or -not $issues[0]) { Write-Log 'VALIDATION: no issues.' }
foreach ($issue in $issues) {
    if (-not $issue) { continue }
    Write-Log ("VALIDATION {0}: {1} {2}" -f $issue.ErrorType, $issue.DisplayName, $issue.Message)
    foreach ($required in @($issue.RequiredComponents)) { if ($required) { Write-Log ("  Required: {0} ({1})" -f $required.DisplayName, $required.SchemaName) } }
}
Write-Log "Log: $logPath"
