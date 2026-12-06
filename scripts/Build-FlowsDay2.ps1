#Requires -Version 7.0
<#
.SYNOPSIS
  Builds the Day 2 cloud flows F1 to F3 and their Dataverse connection reference
  in the NCS Student Journey Phase 2 v2 solution.

.DESCRIPTION
  Written by Claude on 6 December 2026 from docs/flows/F1-calculate-intent-score.md,
  F2-generate-next-best-action.md, F3-action-recommendation.md and src/prompts/F2-next-best-action.md,
  using the operation shapes in docs/flows/reference-shapes.json.

  Every table, column, lookup navigation property, text length and choice value is resolved
  from live Dataverse metadata at run time, so nothing is hard-coded except labels.

  Modes
    (default)   PLAN: read-only. Resolves metadata, generates docs/flows/F1.json, F2.json, F3.json,
                runs static checks and prints what would be created. Writes nothing to Dataverse.
    -Apply      Creates the connection reference (unbound) and the three flows in Draft, inside the
                target solution. Skips anything that already exists; never modifies existing components.
    -Activate   After you have bound the connection reference in the portal: turns the three flows on.

  F2 is created with a "PLACEHOLDER_Run_a_prompt" Compose. Until you replace it, F2 runs on the
  consent-safe rules fallback, so the flows can be tested end to end before the prompt is wired in.

  Rules respected: no Publish All, no publishing at all, no changes to existing flows or connection
  references, no lead readiness or follow-up-required writes (A30), Organisation scope triggers.

.EXAMPLE
  .\scripts\Build-FlowsDay2.ps1             # plan
  .\scripts\Build-FlowsDay2.ps1 -Apply      # create in Draft
  .\scripts\Build-FlowsDay2.ps1 -Activate   # turn on after binding the connection
#>
[CmdletBinding()]
param(
    [switch] $Apply,
    [switch] $Activate,
    [string] $SolutionUniqueName = 'ncsau_NCSStudentJourneyPhase2v2',
    [string] $ConnectionReferenceLogicalName = 'ncsau_sj2v2_dataverse',
    [string] $ConnectionReferenceDisplayName = 'NCS SJ Phase 2 v2 Dataverse',
    [string] $PromptVersion = '1.0.0',
    [string] $PromptModelId = '743b93c2-8b4f-4825-94dd-ee4eeb40503d'
)
# 6 December 2026: latest_activity_timestamp is sent as 'dd MMMM yyyy h:mm tt AEST'. An ISO 8601 value makes
# AI Builder Run a prompt fail with 'Error deserializing request' (InvalidInferenceInput).

$ErrorActionPreference = 'Stop'
$root   = Split-Path $PSScriptRoot -Parent
$dv     = Join-Path $PSScriptRoot 'Invoke-Dataverse.ps1'
$logDir = Join-Path $root 'logs'
$outDir = Join-Path $root 'docs/flows'
New-Item -ItemType Directory -Force -Path $logDir, $outDir | Out-Null
$logPath = Join-Path $logDir ('flows-day2-{0}.log' -f (Get-Date -Format 'yyyyMMdd-HHmmss'))
Start-Transcript -Path $logPath | Out-Null

$mode = if ($Activate) { 'ACTIVATE' } elseif ($Apply) { 'APPLY' } else { 'PLAN' }
Write-Host "Build-FlowsDay2 mode: $mode  |  solution: $SolutionUniqueName  |  log: $logPath"

$FlowNames = [ordered]@{
    F1 = 'NCS SJ2 - Calculate Intent Score'
    F2 = 'NCS SJ2 - Generate Next Best Action'
    F3 = 'NCS SJ2 - Action Recommendation'
}
$FlowSpecs = @{
    F1 = 'docs/flows/F1-calculate-intent-score.md'
    F2 = 'docs/flows/F2-generate-next-best-action.md and src/prompts/F2-next-best-action.md'
    F3 = 'docs/flows/F3-action-recommendation.md'
}

# ------------------------------------------------------------------------------------------------
# Dataverse helper with retry on concurrent customisation (0x80071151)
# ------------------------------------------------------------------------------------------------
function Invoke-DV {
    param([string]$Path, [string]$Method = 'GET', [object]$Body, [switch]$InSolution, [switch]$ReturnEntityId)
    $p = @{ Path = $Path; Method = $Method }
    if ($null -ne $Body)      { $p.Body = $Body }
    if ($Method -ne 'GET')    { $p.AllowWrite = $true }
    if ($InSolution)          { $p.SolutionUniqueName = $SolutionUniqueName }
    if ($ReturnEntityId)      { $p.ReturnEntityId = $true }
    for ($i = 1; $i -le 6; $i++) {
        try { return (& $dv @p) }
        catch {
            if ($_.Exception.Message -match '0x80071151' -and $i -lt 6) {
                Write-Host "  Concurrent customisation (0x80071151), retry $i in $(5 * $i)s"
                Start-Sleep -Seconds (5 * $i); continue
            }
            throw
        }
    }
}
function Rows($r) { @($r | Where-Object { $null -ne $_ }) }

function Activate-Flows {
    $cr = Rows (Invoke-DV -Path ("connectionreferences?`$select=connectionreferenceid,connectionid&`$filter=connectionreferencelogicalname eq '$ConnectionReferenceLogicalName'"))
    if ($cr.Length -eq 0) { throw "Connection reference $ConnectionReferenceLogicalName not found. Run -Apply first." }
    if ([string]::IsNullOrEmpty($cr[0].connectionid)) {
        throw "Connection reference $ConnectionReferenceLogicalName has no connection yet. Open it in the solution, select a Microsoft Dataverse connection, save, then re-run -Activate."
    }
    foreach ($k in $FlowNames.Keys) {
        $n = $FlowNames[$k]
        $wf = Rows (Invoke-DV -Path ("workflows?`$select=workflowid,statecode&`$filter=category eq 5 and name eq '$n'"))
        if ($wf.Length -eq 0) { Write-Host "  [$k] not found: $n"; continue }
        if ($wf[0].statecode -eq 1) { Write-Host "  [$k] already on: $n"; continue }
        try {
            Invoke-DV -Path "workflows($($wf[0].workflowid))" -Method PATCH -Body '{"statecode":1,"statuscode":2}' | Out-Null
            Write-Host "  [$k] turned on: $n"
        } catch {
            Write-Host "  [$k] ACTIVATION FAILED: $n"
            Write-Host $_.Exception.Message
        }
    }
}

try {
    if ($Activate) { Activate-Flows; return }

    # --------------------------------------------------------------------------------------------
    # Metadata resolution
    # --------------------------------------------------------------------------------------------
    $Meta     = @{}
    $OptCache = @{}
    $Missing  = [System.Collections.Generic.List[string]]::new()
    $Warnings = [System.Collections.Generic.List[string]]::new()
    $Used     = [System.Collections.Generic.SortedSet[string]]::new()

    function Get-TableMeta([string]$t) {
        if ($Meta.ContainsKey($t)) { return $Meta[$t] }
        $q = "EntityDefinitions(LogicalName='$t')?" + '$select=LogicalName,EntitySetName,PrimaryIdAttribute,PrimaryNameAttribute&$expand=Attributes($select=LogicalName,AttributeType,SchemaName),ManyToOneRelationships($select=ReferencingAttribute,ReferencingEntityNavigationPropertyName,ReferencedEntity)'
        $e = Invoke-DV -Path $q
        $attrs = @{}; foreach ($a in @($e.Attributes)) { $attrs[$a.LogicalName] = $a }
        $nav = @{};   foreach ($r in @($e.ManyToOneRelationships)) { $nav["$($r.ReferencingAttribute)|$($r.ReferencedEntity)"] = $r.ReferencingEntityNavigationPropertyName }
        $len = @{}
        foreach ($cast in 'StringAttributeMetadata', 'MemoAttributeMetadata') {
            $rows = Rows (Invoke-DV -Path ("EntityDefinitions(LogicalName='$t')/Attributes/Microsoft.Dynamics.CRM.$cast" + '?$select=LogicalName,MaxLength'))
            foreach ($r in $rows) { $len[$r.LogicalName] = [int]$r.MaxLength }
        }
        $m = [pscustomobject]@{ Name = $t; Set = $e.EntitySetName; Id = $e.PrimaryIdAttribute; Attr = $attrs; Nav = $nav; Len = $len }
        $Meta[$t] = $m
        return $m
    }
    function Col([string]$t, [string]$c) {
        $m = Get-TableMeta $t
        if (-not $m.Attr.ContainsKey($c)) { $Missing.Add("column $t.$c"); return $null }
        [void]$Used.Add("$t.$c ($($m.Attr[$c].AttributeType))")
        return $m.Attr[$c]
    }
    function IsLookup($a) { $a.AttributeType -in 'Lookup', 'Owner', 'Customer' }
    function IsChoice($a) { $a.AttributeType -in 'Picklist', 'State', 'Status' }
    function Get-Options([string]$t, [string]$c) {
        $k = "$t.$c"
        if ($OptCache.ContainsKey($k)) { return $OptCache[$k] }
        $a = Col $t $c
        $opts = @{}
        if ($null -ne $a) {
            $cast = switch ($a.AttributeType) { 'Picklist' { 'PicklistAttributeMetadata' } 'State' { 'StateAttributeMetadata' } 'Status' { 'StatusAttributeMetadata' } default { $null } }
            if (-not $cast) { $Missing.Add("$k is $($a.AttributeType), expected a choice") }
            else {
                $r = Invoke-DV -Path ("EntityDefinitions(LogicalName='$t')/Attributes(LogicalName='$c')/Microsoft.Dynamics.CRM.$cast" + '?$select=LogicalName&$expand=OptionSet($select=Options),GlobalOptionSet($select=Options)')
                $set = if ($r.OptionSet) { $r.OptionSet } else { $r.GlobalOptionSet }
                foreach ($o in @($set.Options)) {
                    $lbl = $o.Label.UserLocalizedLabel.Label
                    if ($lbl) { $opts[$lbl] = [int]$o.Value }
                }
            }
        }
        $OptCache[$k] = $opts
        return $opts
    }
    function Opt([string]$t, [string]$c, [string]$label, [switch]$Optional) {
        $o = Get-Options $t $c
        if ($o.ContainsKey($label)) { return $o[$label] }
        $msg = "option '$label' on $t.$c (available: $($o.Keys -join ', '))"
        if ($Optional) { $Warnings.Add($msg) } else { $Missing.Add($msg) }
        return $null
    }
    function Sel([string]$t, [string[]]$cols) {
        $out = foreach ($c in $cols) {
            $a = Col $t $c
            if ($null -ne $a -and (IsLookup $a)) { "_$($c)_value" } else { $c }
        }
        $out -join ','
    }
    function Lit([string]$s) { "'" + $s.Replace("'", "''") + "'" }
    function FV([string]$src, [string]$col) {
        # Formatted label when the connector returns it, otherwise the raw value as text
        "coalesce(${src}?['${col}@OData.Community.Display.V1.FormattedValue'], string(${src}?['${col}']))"
    }

    # Writers: add one column to a CreateRecord / UpdateRecord parameter set, by live attribute type.
    function Set-Col([System.Collections.IDictionary]$P, [string]$t, [string]$c, [string]$expr, [string]$target) {
        $a = Col $t $c
        if ($null -eq $a) { $P["item/$c"] = 'MISSING'; return }
        if ($a.AttributeType -eq 'Owner') {
            $P['item/ownerid@odata.bind'] = "@concat('systemusers(', $expr, ')')"; return
        }
        if (IsLookup $a) {
            if (-not $target) { throw "Lookup $t.$c needs a target table" }
            $nav = (Get-TableMeta $t).Nav["$c|$target"]
            if (-not $nav) { $Missing.Add("navigation property for $t.$c to $target"); $nav = $c }
            $set = (Get-TableMeta $target).Set
            $P["item/$nav@odata.bind"] = "@concat('${set}(', $expr, ')')"; return
        }
        if ($a.AttributeType -in 'String', 'Memo') {
            $n = (Get-TableMeta $t).Len[$c]; if (-not $n) { $n = 2000 }
            $P["item/$c"] = "@take(string($expr), $n)"; return
        }
        $P["item/$c"] = "@$expr"
    }
    function Set-Label([System.Collections.IDictionary]$P, [string]$t, [string]$c, [string]$labelExpr, [string[]]$labels) {
        $a = Col $t $c
        if ($null -eq $a) { $P["item/$c"] = 'MISSING'; return }
        if (IsChoice $a) {
            $map = [ordered]@{}
            foreach ($l in $labels) { $map[$l] = Opt $t $c $l }
            $json = ($map | ConvertTo-Json -Compress).Replace("'", "''")
            $P["item/$c"] = "@json('$json')?[$labelExpr]"
        } else { Set-Col $P $t $c $labelExpr }
    }
    function Set-Const([System.Collections.IDictionary]$P, [string]$t, [string]$c, [string]$label, [switch]$Optional) {
        $a = Col $t $c
        if ($null -eq $a) { if (-not $Optional) { $P["item/$c"] = 'MISSING' }; return }
        if (IsChoice $a) {
            $v = Opt $t $c $label -Optional:$Optional
            if ($null -ne $v) { $P["item/$c"] = $v }
        } else { Set-Col $P $t $c (Lit $label) }
    }

    # --------------------------------------------------------------------------------------------
    # Flow definition builders
    # --------------------------------------------------------------------------------------------
    $CONN = 'shared_commondataserviceforapps'
    $API  = '/providers/Microsoft.PowerApps/apis/shared_commondataserviceforapps'
    $AUTH = '@parameters(''$authentication'')'
    $OpsUsed = [System.Collections.Generic.HashSet[string]]::new()

    function Op([string]$opId, [System.Collections.IDictionary]$params) {
        [void]$OpsUsed.Add($opId)
        [ordered]@{ type = 'OpenApiConnection'; inputs = [ordered]@{ host = [ordered]@{ connectionName = $CONN; operationId = $opId; apiId = $API }; parameters = $params; authentication = $AUTH } }
    }
    function DvGet([string]$t, [string]$idExpr, [string]$select) {
        $p = [ordered]@{ entityName = (Get-TableMeta $t).Set; recordId = "@$idExpr" }
        if ($select) { $p['$select'] = $select }
        Op 'GetItem' $p
    }
    function DvList([string]$t, [string]$filter, [string]$select, [string]$orderby, [int]$top) {
        $p = [ordered]@{ entityName = (Get-TableMeta $t).Set }
        if ($select)  { $p['$select']  = $select }
        if ($filter)  { $p['$filter']  = $filter }
        if ($orderby) { $p['$orderby'] = $orderby }
        if ($top)     { $p['$top']     = $top }
        Op 'ListRecords' $p
    }
    function DvCreate([string]$t, [System.Collections.IDictionary]$P) {
        $op = [ordered]@{ entityName = (Get-TableMeta $t).Set }
        foreach ($k in $P.Keys) { $op[$k] = $P[$k] }
        Op 'CreateRecord' $op
    }
    function DvUpdate([string]$t, [string]$idExpr, [System.Collections.IDictionary]$P) {
        $op = [ordered]@{ entityName = (Get-TableMeta $t).Set; recordId = "@$idExpr" }
        foreach ($k in $P.Keys) { $op[$k] = $P[$k] }
        Op 'UpdateRecord' $op
    }
    function Compose($inputs) { [ordered]@{ type = 'Compose'; inputs = $inputs } }
    function InitVar([string]$name, [string]$type, $value) {
        $v = [ordered]@{ name = $name; type = $type; value = $value }
        if ($type -eq 'array') { $v['value'] = [System.Collections.ArrayList]::new() }
        [ordered]@{ type = 'InitializeVariable'; inputs = [ordered]@{ variables = @($v) } }
    }
    function SetVar([string]$name, $value)    { [ordered]@{ type = 'SetVariable'; inputs = [ordered]@{ name = $name; value = $value } } }
    function IncVar([string]$name, $value)    { [ordered]@{ type = 'IncrementVariable'; inputs = [ordered]@{ name = $name; value = $value } } }
    function AppendVar([string]$name, $value) { [ordered]@{ type = 'AppendToArrayVariable'; inputs = [ordered]@{ name = $name; value = $value } } }
    function Query([string]$from, [string]$where) { [ordered]@{ type = 'Query'; inputs = [ordered]@{ from = $from; where = $where } } }
    function Terminate([string]$message) { [ordered]@{ type = 'Terminate'; inputs = [ordered]@{ runStatus = 'Failed'; runError = [ordered]@{ code = 'FlowFailed'; message = $message } } } }
    function Scope([System.Collections.IDictionary]$actions) { [ordered]@{ type = 'Scope'; actions = $actions } }
    function ForEachA([string]$expr, [System.Collections.IDictionary]$actions) {
        [ordered]@{ type = 'Foreach'; foreach = $expr; actions = $actions; runtimeConfiguration = [ordered]@{ concurrency = [ordered]@{ repetitions = 1 } } }
    }
    function IfA([string]$cond, [System.Collections.IDictionary]$yes, [System.Collections.IDictionary]$no) {
        if ($null -eq $no) { $no = [ordered]@{} }
        [ordered]@{ type = 'If'; expression = [ordered]@{ and = @([ordered]@{ equals = @("@$cond", $true) }) }; actions = $yes; 'else' = [ordered]@{ actions = $no } }
    }
    function RA([System.Collections.IDictionary]$action, [string]$after, [string[]]$statuses) {
        $action['runAfter'] = [ordered]@{ $after = $statuses }; $action
    }
    function Seq([object[]]$pairs) {
        $d = [ordered]@{}; $prev = $null
        for ($i = 0; $i -lt $pairs.Length; $i += 2) {
            $n = $pairs[$i]; $a = $pairs[$i + 1]
            if (-not $a.Contains('runAfter')) {
                $a['runAfter'] = if ($prev) { [ordered]@{ $prev = @('Succeeded') } } else { [ordered]@{} }
            }
            $d[$n] = $a; $prev = $n
        }
        $d
    }
    function Trigger([int]$message, [string]$t, [string]$filterCols, [string]$filterExpr, [string[]]$conditions, [int]$runs) {
        [void]$OpsUsed.Add('SubscribeWebhookTrigger')
        $p = [ordered]@{ 'subscriptionRequest/message' = $message; 'subscriptionRequest/entityname' = $t; 'subscriptionRequest/scope' = 4 }
        if ($filterCols) { $p['subscriptionRequest/filteringattributes'] = $filterCols }
        if ($filterExpr) { $p['subscriptionRequest/filterexpression'] = $filterExpr }
        $tr = [ordered]@{ type = 'OpenApiConnectionWebhook'; inputs = [ordered]@{ host = [ordered]@{ connectionName = $CONN; operationId = 'SubscribeWebhookTrigger'; apiId = $API }; parameters = $p; authentication = $AUTH } }
        if ($conditions) { $tr['conditions'] = @($conditions | ForEach-Object { [ordered]@{ expression = $_ } }) }
        if ($runs) { $tr['runtimeConfiguration'] = [ordered]@{ concurrency = [ordered]@{ runs = $runs } } }
        $tr
    }
    function ClientData([System.Collections.IDictionary]$trigger, [System.Collections.IDictionary]$actions) {
        [ordered]@{
            properties = [ordered]@{
                connectionReferences = [ordered]@{ $CONN = [ordered]@{ runtimeSource = 'embedded'; connection = [ordered]@{ connectionReferenceLogicalName = $ConnectionReferenceLogicalName }; api = [ordered]@{ name = $CONN } } }
                definition = [ordered]@{
                    '$schema'      = 'https://schema.management.azure.com/providers/Microsoft.Logic/schemas/2016-06-01/workflowdefinition.json#'
                    contentVersion = '1.0.0.0'
                    parameters     = [ordered]@{ '$connections' = [ordered]@{ defaultValue = @{}; type = 'Object' }; '$authentication' = [ordered]@{ defaultValue = @{}; type = 'SecureObject' } }
                    triggers       = [ordered]@{ 'When_a_row_is_added_modified_or_deleted' = $trigger }
                    actions        = $actions
                }
            }
            schemaVersion = '1.0.0.0'
        }
    }
    function LogParams([string]$flowName, [string]$actionLabel, [string]$leadIdExpr, [string]$nameExpr, [string]$inputExpr, [string]$outcomeExpr, [string]$confExpr, [switch]$WithPrompt) {
        $P = [ordered]@{}
        Set-Col   $P 'ncsau_agentactionlog' 'ncsau_agentactionlogname' "concat($(Lit "$flowName - "), $nameExpr, ' - ', utcNow())"
        Set-Const $P 'ncsau_agentactionlog' 'ncsau_agent' '1 Lead Qualification'
        Set-Const $P 'ncsau_agentactionlog' 'ncsau_action' $actionLabel -Optional
        Set-Col   $P 'ncsau_agentactionlog' 'ncsau_lead' $leadIdExpr 'lead'
        Set-Col   $P 'ncsau_agentactionlog' 'ncsau_inputsummary' $inputExpr
        Set-Col   $P 'ncsau_agentactionlog' 'ncsau_outcome' "concat($(Lit "$actionLabel | "), $outcomeExpr)"
        Set-Col   $P 'ncsau_agentactionlog' 'ncsau_confidence' $confExpr
        Set-Col   $P 'ncsau_agentactionlog' 'ncsau_correlationid' "workflow()?['run']?['name']"
        if ($WithPrompt) { Set-Col $P 'ncsau_agentactionlog' 'ncsau_promptversion' (Lit $PromptVersion) }
        $P
    }

    Write-Host "`nResolving live metadata..."
    $T_LEAD = 'lead'; $T_EVT = 'ncsau_engagementevent'; $T_RULE = 'ncsau_scoringrule'
    $T_REC = 'ncsau_recommendation'; $T_FU = 'ncsau_recruitmentfollowup'; $T_LOG = 'ncsau_agentactionlog'
    foreach ($t in $T_LEAD, $T_EVT, $T_RULE, $T_REC, $T_FU, $T_LOG, 'contact', 'systemuser', 'ncsau_program') { [void](Get-TableMeta $t) }

    $HOT  = Opt $T_LEAD 'ncsau_intentband' 'Hot'
    $WARM = Opt $T_LEAD 'ncsau_intentband' 'Warm'
    $COLD = Opt $T_LEAD 'ncsau_intentband' 'Cold'
    $GRANTED  = Opt $T_LEAD 'ncsau_marketingconsent' 'Granted'
    $PROPOSED = Opt $T_REC 'ncsau_status' 'Proposed'
    $ACCEPTED = Opt $T_REC 'ncsau_status' 'Accepted'
    $MODIFIED = Opt $T_REC 'ncsau_status' 'Modified'
    $ACTIONS  = @('Start Application', 'Arrange Adviser Contact', 'Send Program Information', 'Request Missing Consent', 'Re-engage')
    $RUNID    = "workflow()?['run']?['name']"
    $NL       = "decodeUriComponent('%0A')"
    foreach ($c in 'ncsau_lead', 'ncsau_eventtype', 'ncsau_eventtimestamp', 'statecode') { [void](Col $T_EVT $c) }
    foreach ($c in 'ncsau_lead', 'ncsau_status') { [void](Col $T_REC $c) }
    [void](Col $T_FU 'ncsau_lead'); [void](Col $T_FU 'ncsau_duedate')

    # ============================================================================================
    # F1  NCS SJ2 - Calculate Intent Score
    # ============================================================================================
    $f1Lead = "triggerOutputs()?['body/_ncsau_lead_value']"
    $f1Ts   = "coalesce(triggerOutputs()?['body/ncsau_eventtimestamp'], triggerOutputs()?['body/createdon'])"
    function F1LeadUpdate([bool]$score, [bool]$band) {
        $P = [ordered]@{}
        if ($score) { Set-Col $P $T_LEAD 'ncsau_intentscore' "outputs('Score')" }
        if ($band)  { Set-Col $P $T_LEAD 'ncsau_intentband'  "outputs('Band')" }
        Set-Col $P $T_LEAD 'ncsau_scoredrivers' "outputs('Drivers')"
        Set-Col $P $T_LEAD 'ncsau_scorecalculatedon' 'utcNow()'
        Set-Col $P $T_LEAD 'ncsau_lastmeaningfulengagement' $f1Ts
        $P
    }
    $f1Try = Seq @(
        'Get_Lead', (DvGet $T_LEAD $f1Lead (Sel $T_LEAD @('fullname', 'ncsau_intentscore', 'ncsau_intentband', 'ncsau_scoredrivers'))),
        'List_Scoring_Rules', (DvList $T_RULE 'ncsau_isactive eq true' (Sel $T_RULE @('ncsau_eventtype', 'ncsau_points', 'ncsau_maxoccurrences', 'ncsau_eventtypelabel', 'ncsau_isactive')) '' 0),
        'List_Lead_Events', (DvList $T_EVT "_ncsau_lead_value eq @{$f1Lead} and statecode eq 0" (Sel $T_EVT @('ncsau_eventtype', 'ncsau_eventtimestamp', 'createdon')) '' 0),
        'For_each_rule', (ForEachA "@outputs('List_Scoring_Rules')?['body/value']" (Seq @(
            'Filter_rule_events', (Query "@outputs('List_Lead_Events')?['body/value']" "@equals(item()?['ncsau_eventtype'], items('For_each_rule')?['ncsau_eventtype'])"),
            'Rule_Award', (Compose "@mul(coalesce(items('For_each_rule')?['ncsau_points'], 0), min(length(body('Filter_rule_events')), coalesce(items('For_each_rule')?['ncsau_maxoccurrences'], length(body('Filter_rule_events')))))"),
            'Add_award', (IncVar 'IntentScore' "@outputs('Rule_Award')"),
            'If_positive_award', (IfA "greater(outputs('Rule_Award'), 0)" (Seq @(
                'Append_driver', (AppendVar 'ScoreDrivers' "@{coalesce(items('For_each_rule')?['ncsau_eventtypelabel'], string(items('For_each_rule')?['ncsau_eventtype']))}: +@{outputs('Rule_Award')}")
            )) $null)
        ))),
        'Score', (Compose "@max(0, min(100, variables('IntentScore')))"),
        'Band', (Compose "@if(greaterOrEquals(outputs('Score'), 70), $HOT, if(greaterOrEquals(outputs('Score'), 40), $WARM, $COLD))"),
        'Drivers', (Compose "@join(variables('ScoreDrivers'), '; ')"),
        'If_score_changed', (IfA "not(equals(outputs('Score'), coalesce(body('Get_Lead')?['ncsau_intentscore'], -1)))" (Seq @(
            'If_band_changed', (IfA "not(equals(outputs('Band'), coalesce(body('Get_Lead')?['ncsau_intentband'], -1)))" (Seq @(
                'Update_Lead_score_and_band', (DvUpdate $T_LEAD $f1Lead (F1LeadUpdate $true $true))
            )) (Seq @(
                'Update_Lead_score', (DvUpdate $T_LEAD $f1Lead (F1LeadUpdate $true $false))
            )))
        )) (Seq @(
            'Update_Lead_timestamps_only', (DvUpdate $T_LEAD $f1Lead (F1LeadUpdate $false $false))
        ))),
        'Create_Action_Log', (DvCreate $T_LOG (LogParams $FlowNames.F1 'Calculate Intent Score' $f1Lead "coalesce(body('Get_Lead')?['fullname'], $f1Lead)" `
            "concat('Engagement event ', triggerOutputs()?['body/ncsau_engagementeventid'], '; event type ', string(triggerOutputs()?['body/ncsau_eventtype']))" `
            "concat('Score ', string(outputs('Score')), '; band ', string(outputs('Band')), '; drivers ', outputs('Drivers'))" '1'))
    )
    $f1Catch = Seq @(
        'Get_Lead_for_failure_log', (DvGet $T_LEAD $f1Lead 'fullname'),
        'Create_Failure_Log', (RA (DvCreate $T_LOG (LogParams $FlowNames.F1 'Calculate Intent Score' $f1Lead "coalesce(body('Get_Lead_for_failure_log')?['fullname'], $f1Lead)" `
            "concat('Engagement event ', triggerOutputs()?['body/ncsau_engagementeventid'])" "concat('FAILED; lead score not changed; ', string(result('Try')))" '0')) 'Get_Lead_for_failure_log' @('Succeeded', 'Failed')),
        'Terminate_Failed', (RA (Terminate 'Calculate Intent Score failed. See the Agent Action Log and the Try scope.') 'Create_Failure_Log' @('Succeeded', 'Failed', 'Skipped', 'TimedOut'))
    )
    $f1Actions = Seq @(
        'Init_IntentScore', (InitVar 'IntentScore' 'integer' 0),
        'Init_ScoreDrivers', (InitVar 'ScoreDrivers' 'array' $null),
        'Try', (Scope $f1Try),
        'Catch', (RA (Scope $f1Catch) 'Try' @('Failed', 'TimedOut'))
    )
    $f1Trigger = Trigger 1 $T_EVT '' '' @("@and(not(empty(triggerOutputs()?['body/_ncsau_lead_value'])), not(equals(triggerOutputs()?['body/ncsau_eventtype'], null)), equals(triggerOutputs()?['body/statecode'], 0))") 0

    # ============================================================================================
    # F2  NCS SJ2 - Generate Next Best Action
    # ============================================================================================
    $f2Lead = "triggerOutputs()?['body/leadid']"
    $L = "body('Get_Lead')"
    $E = "first(outputs('Get_Latest_Event')?['body/value'])"
    $PO = "outputs('Prompt_Output')"
    $actionList = 'createArray(' + (($ACTIONS | ForEach-Object { Lit $_ }) -join ', ') + ')'
    $FALLBACK_TEXT = 'Rules fallback: intent band and adviser-contact request did not permit a validated AI recommendation.'
    $OVERRIDE_TEXT = 'Consent override: marketing consent is not Granted, so only Request Missing Consent, or Arrange Adviser Contact when the student requested it, is permitted.'

    function RecWrite([string]$actionExpr, [string]$reasonExpr, [switch]$Create, [string]$leadExpr, [string]$nameExpr) {
        $P = [ordered]@{}
        if ($Create) {
            Set-Col $P $T_REC 'ncsau_name' "concat('Next Best Action - ', $nameExpr)"
            Set-Col $P $T_REC 'ncsau_lead' $leadExpr 'lead'
            Set-Const $P $T_REC 'ncsau_status' 'Proposed'
        }
        Set-Label $P $T_REC 'ncsau_recommendedaction' $actionExpr $ACTIONS
        Set-Col $P $T_REC 'ncsau_reasoning' $reasonExpr
        $P
    }
    $recId = (Get-TableMeta $T_REC).Id
    $contactWrite = [ordered]@{}; Set-Col $contactWrite $T_REC 'ncsau_contact' "${L}?['_parentcontactid_value']" 'contact'

    $f2Try = Seq @(
        'Get_Lead', (DvGet $T_LEAD $f2Lead (Sel $T_LEAD @('fullname', 'ncsau_intentscore', 'ncsau_intentband', 'ncsau_engagementstage', 'ncsau_marketingconsent', 'ncsau_advisercontactrequested', 'ncsau_primaryprogram', 'ncsau_scoredrivers', 'parentcontactid'))),
        'Get_Latest_Event', (DvList $T_EVT "_ncsau_lead_value eq @{$f2Lead} and statecode eq 0" (Sel $T_EVT @('ncsau_eventtype', 'ncsau_eventtimestamp', 'createdon')) 'ncsau_eventtimestamp desc,createdon desc' 1),
        'Prompt_Inputs', (Compose ([ordered]@{
            intent_score              = "@{${L}?['ncsau_intentscore']}"
            intent_band               = "@{$(FV $L 'ncsau_intentband')}"
            engagement_stage          = "@{$(FV $L 'ncsau_engagementstage')}"
            latest_activity_type      = "@{if(empty($E), 'None', $(FV $E 'ncsau_eventtype'))}"
            latest_activity_timestamp = "@{if(empty(coalesce(${E}?['ncsau_eventtimestamp'], ${E}?['createdon'], '')), 'Not recorded', concat(convertFromUtc(coalesce(${E}?['ncsau_eventtimestamp'], ${E}?['createdon'], utcNow()), 'E. Australia Standard Time', 'dd MMMM yyyy h:mm tt'), ' AEST'))}"
            marketing_consent         = "@{coalesce(${L}?['ncsau_marketingconsent@OData.Community.Display.V1.FormattedValue'], 'Not Given')}"
            adviser_contact_requested = "@{if(equals(${L}?['ncsau_advisercontactrequested'], true), 'true', 'false')}"
            primary_program           = "@{coalesce(${L}?['_ncsau_primaryprogram_value@OData.Community.Display.V1.FormattedValue'], '')}"
            score_drivers             = "@{coalesce(${L}?['ncsau_scoredrivers'], '')}"
        })),
        'PLACEHOLDER_Run_a_prompt', (Compose ([ordered]@{
            note          = 'PLACEHOLDER. Add the AI Builder Run a prompt action after this step, select the F2 prompt, map the nine inputs from Prompt_Inputs, then change Prompt_Output to the prompt structured output. Until then F2 uses the rules fallback.'
            promptModelId = $PromptModelId
            promptInputs  = "@outputs('Prompt_Inputs')"
            promptOutput  = $null
        })),
        'Prompt_Output', (Compose "@outputs('PLACEHOLDER_Run_a_prompt')?['promptOutput']"),
        'Is_Valid', (Compose "@and(contains($actionList, coalesce(${PO}?['recommended_action'], '')), not(empty(coalesce(${PO}?['reasoning'], ''))), greaterOrEquals(float(coalesce(${PO}?['confidence'], -1)), 0), lessOrEquals(float(coalesce(${PO}?['confidence'], 2)), 1), equals(${PO}?['sensitive_data_requested'], false))"),
        'Consent_Granted', (Compose "@equals(${L}?['ncsau_marketingconsent'], $GRANTED)"),
        'Adviser_Requested', (Compose "@equals(${L}?['ncsau_advisercontactrequested'], true)"),
        'Fallback_Action', (Compose "@if(outputs('Adviser_Requested'), 'Arrange Adviser Contact', if(not(outputs('Consent_Granted')), 'Request Missing Consent', if(equals(${L}?['ncsau_intentband'], $HOT), 'Start Application', 'Send Program Information')))"),
        'Candidate_Action', (Compose "@if(outputs('Is_Valid'), ${PO}?['recommended_action'], outputs('Fallback_Action'))"),
        'Consent_Override', (Compose "@and(not(outputs('Consent_Granted')), not(or(equals(outputs('Candidate_Action'), 'Request Missing Consent'), and(equals(outputs('Candidate_Action'), 'Arrange Adviser Contact'), outputs('Adviser_Requested')))))"),
        'Final_Action', (Compose "@if(outputs('Consent_Override'), 'Request Missing Consent', outputs('Candidate_Action'))"),
        'Final_Reasoning', (Compose "@if(outputs('Consent_Override'), $(Lit $OVERRIDE_TEXT), if(outputs('Is_Valid'), concat('[AI-generated] ', coalesce(${PO}?['reasoning'], '')), $(Lit $FALLBACK_TEXT)))"),
        'Final_Confidence', (Compose "@if(and(outputs('Is_Valid'), not(outputs('Consent_Override'))), float(coalesce(${PO}?['confidence'], 0)), 0)"),
        'Find_Proposed', (DvList $T_REC "_ncsau_lead_value eq @{$f2Lead} and ncsau_status eq $PROPOSED and statecode eq 0" $recId '' 1),
        'If_Proposed_exists', (IfA "greater(length(outputs('Find_Proposed')?['body/value']), 0)" (Seq @(
            'Update_Recommendation', (DvUpdate $T_REC "first(outputs('Find_Proposed')?['body/value'])?['$recId']" (RecWrite "outputs('Final_Action')" "outputs('Final_Reasoning')")),
            'Set_RecId_existing', (SetVar 'RecId' "@{first(outputs('Find_Proposed')?['body/value'])?['$recId']}")
        )) (Seq @(
            'Create_Recommendation', (DvCreate $T_REC (RecWrite "outputs('Final_Action')" "outputs('Final_Reasoning')" -Create -leadExpr $f2Lead -nameExpr "coalesce(${L}?['fullname'], $f2Lead)")),
            'Set_RecId_new', (SetVar 'RecId' "@{outputs('Create_Recommendation')?['body/$recId']}")
        ))),
        'If_Lead_has_contact', (IfA "not(empty(${L}?['_parentcontactid_value']))" (Seq @(
            'Set_Recommendation_contact', (DvUpdate $T_REC "variables('RecId')" $contactWrite)
        )) $null),
        'Create_Action_Log', (DvCreate $T_LOG (LogParams $FlowNames.F2 'Generate Next Best Action' $f2Lead "coalesce(${L}?['fullname'], $f2Lead)" `
            "concat('Score ', string(${L}?['ncsau_intentscore']), '; band ', outputs('Prompt_Inputs')?['intent_band'], '; stage ', outputs('Prompt_Inputs')?['engagement_stage'], '; latest activity ', outputs('Prompt_Inputs')?['latest_activity_type'], ' at ', outputs('Prompt_Inputs')?['latest_activity_timestamp'])" `
            "concat('Action ', outputs('Final_Action'), '; confidence ', string(outputs('Final_Confidence')), if(outputs('Is_Valid'), '; validated AI output', '; rules fallback'), if(outputs('Consent_Override'), concat('; consent override applied (suggested: ', string(outputs('Candidate_Action')), ')'), ''), '; recommendation ', variables('RecId'))" `
            "outputs('Final_Confidence')" -WithPrompt))
    )
    $tb = "triggerOutputs()?['body/{0}']"
    $f2CatchAction = "if(equals($($tb -f 'ncsau_advisercontactrequested'), true), 'Arrange Adviser Contact', if(not(equals($($tb -f 'ncsau_marketingconsent'), $GRANTED)), 'Request Missing Consent', if(equals($($tb -f 'ncsau_intentband'), $HOT), 'Start Application', 'Send Program Information')))"
    $f2CatchReason = Lit "Rules fallback after a flow error: $FALLBACK_TEXT"
    $f2CatchName = "coalesce($($tb -f 'fullname'), $f2Lead)"
    $f2Catch = Seq @(
        'Catch_Fallback_Action', (Compose "@$f2CatchAction"),
        'Catch_Find_Proposed', (DvList $T_REC "_ncsau_lead_value eq @{$f2Lead} and ncsau_status eq $PROPOSED and statecode eq 0" $recId '' 1),
        'Catch_If_Proposed_exists', (IfA "greater(length(outputs('Catch_Find_Proposed')?['body/value']), 0)" (Seq @(
            'Catch_Update_Recommendation', (DvUpdate $T_REC "first(outputs('Catch_Find_Proposed')?['body/value'])?['$recId']" (RecWrite "outputs('Catch_Fallback_Action')" $f2CatchReason))
        )) (Seq @(
            'Catch_Create_Recommendation', (DvCreate $T_REC (RecWrite "outputs('Catch_Fallback_Action')" $f2CatchReason -Create -leadExpr $f2Lead -nameExpr $f2CatchName))
        ))),
        'Catch_Failure_Log', (RA (DvCreate $T_LOG (LogParams $FlowNames.F2 'Generate Next Best Action' $f2Lead $f2CatchName `
            "concat('Score ', string($($tb -f 'ncsau_intentscore')), '; band ', string($($tb -f 'ncsau_intentband')))" `
            "concat('FAILED; consent-safe fallback ', outputs('Catch_Fallback_Action'), ' written as Proposed; ', string(result('Try')))" '0' -WithPrompt)) 'Catch_If_Proposed_exists' @('Succeeded', 'Failed', 'Skipped', 'TimedOut')),
        'Catch_If_fallback_or_log_failed', (RA (IfA "or(not(equals(actions('Catch_If_Proposed_exists')?['status'], 'Succeeded')), not(equals(actions('Catch_Failure_Log')?['status'], 'Succeeded')))" (Seq @(
            'Terminate_Failed', (Terminate 'Generate Next Best Action failed and the fallback recommendation or log could not be written.')
        )) $null) 'Catch_Failure_Log' @('Succeeded', 'Failed', 'Skipped', 'TimedOut'))
    )
    $f2Actions = Seq @(
        'Init_RecId', (InitVar 'RecId' 'string' ''),
        'Try', (Scope $f2Try),
        'Catch', (RA (Scope $f2Catch) 'Try' @('Failed', 'TimedOut'))
    )
    [void](Col $T_LEAD 'ncsau_intentscore')
    $f2Trigger = Trigger 3 $T_LEAD 'ncsau_intentscore,ncsau_intentband' "(ncsau_intentband eq $HOT or ncsau_intentband eq $WARM)" $null 1

    # ============================================================================================
    # F3  NCS SJ2 - Action Recommendation
    # ============================================================================================
    $f3Rec = "triggerOutputs()?['body/$recId']"
    $R = "body('Get_Recommendation')"
    $adviser = "triggerOutputs()?['body/_modifiedby_value']"
    $f3Lead = "${R}?['_ncsau_lead_value']"
    $fuId = (Get-TableMeta $T_FU).Id
    $isMod = "equals(triggerOutputs()?['body/ncsau_status'], $MODIFIED)"
    $f3Name = "coalesce(body('Get_Lead')?['fullname'], $f3Lead)"

    $fuUpdate = [ordered]@{}
    Set-Col $fuUpdate $T_FU 'ncsau_nextaction' "outputs('Action_Text')"
    Set-Col $fuUpdate $T_FU 'ncsau_notes' "concat(coalesce(first(outputs('Find_FollowUp')?['body/value'])?['ncsau_notes'], ''), $NL, outputs('Note_Line'))"
    Set-Col $fuUpdate $T_FU 'ownerid' $adviser 'systemuser'

    $fuCreate = [ordered]@{}
    Set-Col   $fuCreate $T_FU 'ncsau_name' "concat('Follow-up - ', $f3Name, ' - ', outputs('Action_Text'))"
    Set-Col   $fuCreate $T_FU 'ncsau_lead' $f3Lead 'lead'
    Set-Col   $fuCreate $T_FU 'ncsau_nextaction' "outputs('Action_Text')"
    Set-Col   $fuCreate $T_FU 'ncsau_notes' "outputs('Note_Line')"
    Set-Col   $fuCreate $T_FU 'ownerid' $adviser 'systemuser'
    Set-Col   $fuCreate $T_FU 'ncsau_duedate' "formatDateTime(addDays(utcNow(), 2), 'yyyy-MM-dd')"
    Set-Const $fuCreate $T_FU 'ncsau_followupstatus' 'Not Started'
    Set-Const $fuCreate $T_FU 'ncsau_followuptype' 'Call'

    $fuProgram = [ordered]@{}; Set-Col $fuProgram $T_FU 'ncsau_program' "body('Get_Lead')?['_ncsau_primaryprogram_value']" 'ncsau_program'

    $recLink = [ordered]@{}
    Set-Col $recLink $T_REC 'ncsau_followup' "variables('FollowUpId')" $T_FU
    Set-Col $recLink $T_REC 'ncsau_decidedby' $adviser 'systemuser'
    Set-Col $recLink $T_REC 'ncsau_decidedon' 'utcNow()'

    $f3Try = Seq @(
        'Get_Recommendation', (DvGet $T_REC $f3Rec (Sel $T_REC @('ncsau_name', 'ncsau_lead', 'ncsau_contact', 'ncsau_recommendedaction', 'ncsau_advisernote', 'ncsau_status'))),
        'Get_Lead', (DvGet $T_LEAD $f3Lead (Sel $T_LEAD @('fullname', 'ncsau_primaryprogram'))),
        'Action_Text', (Compose "@if(and($isMod, not(empty(coalesce(${R}?['ncsau_advisernote'], '')))), ${R}?['ncsau_advisernote'], $(FV $R 'ncsau_recommendedaction'))"),
        'Note_Line', (Compose "@concat(formatDateTime(utcNow(), 'dd MMMM yyyy'), if($isMod, ' Modified', ' Accepted'), ' by ', coalesce(triggerOutputs()?['body/_modifiedby_value@OData.Community.Display.V1.FormattedValue'], 'adviser'), ': ', outputs('Action_Text'), '. Adviser note: ', coalesce(${R}?['ncsau_advisernote'], '(none)'))"),
        'Find_FollowUp', (DvList $T_FU "_ncsau_lead_value eq @{$f3Lead} and statecode eq 0" (Sel $T_FU @('ncsau_notes')) 'ncsau_duedate asc' 1),
        'If_FollowUp_exists', (IfA "greater(length(outputs('Find_FollowUp')?['body/value']), 0)" (Seq @(
            'Update_FollowUp', (DvUpdate $T_FU "first(outputs('Find_FollowUp')?['body/value'])?['$fuId']" $fuUpdate),
            'Set_FollowUpId_existing', (SetVar 'FollowUpId' "@{first(outputs('Find_FollowUp')?['body/value'])?['$fuId']}")
        )) (Seq @(
            'Create_FollowUp', (DvCreate $T_FU $fuCreate),
            'Set_FollowUpId_new', (SetVar 'FollowUpId' "@{outputs('Create_FollowUp')?['body/$fuId']}"),
            'If_Lead_has_program', (IfA "not(empty(body('Get_Lead')?['_ncsau_primaryprogram_value']))" (Seq @(
                'Set_FollowUp_program', (DvUpdate $T_FU "variables('FollowUpId')" $fuProgram)
            )) $null)
        ))),
        'Link_Recommendation', (DvUpdate $T_REC $f3Rec $recLink),
        'Create_Action_Log', (DvCreate $T_LOG (LogParams $FlowNames.F3 'Action Recommendation Accepted or Modified' $f3Lead $f3Name `
            "concat('Recommendation ', $f3Rec, '; action ', outputs('Action_Text'), if($isMod, ' (Modified)', ' (Accepted)'))" `
            "concat('Follow-up ', variables('FollowUpId'), '; lead readiness and follow-up-required update skipped (A30)')" '1'))
    )
    $f3CatchLead = "triggerOutputs()?['body/_ncsau_lead_value']"
    $f3Catch = Seq @(
        'Get_Lead_for_failure_log', (DvGet $T_LEAD $f3CatchLead 'fullname'),
        'Create_Failure_Log', (RA (DvCreate $T_LOG (LogParams $FlowNames.F3 'Action Recommendation Accepted or Modified' $f3CatchLead "coalesce(body('Get_Lead_for_failure_log')?['fullname'], $f3CatchLead)" `
            "concat('Recommendation ', $f3Rec)" "concat('FAILED; recommendation status not reverted; retry by re-saving the status; ', string(result('Try')))" '0')) 'Get_Lead_for_failure_log' @('Succeeded', 'Failed')),
        'Terminate_Failed', (RA (Terminate 'Action Recommendation failed. Staff retry required; see the Agent Action Log.') 'Create_Failure_Log' @('Succeeded', 'Failed', 'Skipped', 'TimedOut'))
    )
    $f3Actions = Seq @(
        'Init_FollowUpId', (InitVar 'FollowUpId' 'string' ''),
        'Try', (Scope $f3Try),
        'Catch', (RA (Scope $f3Catch) 'Try' @('Failed', 'TimedOut'))
    )
    $f3Trigger = Trigger 3 $T_REC 'ncsau_status' "(ncsau_status eq $ACCEPTED or ncsau_status eq $MODIFIED)" $null 0

    $Flows = [ordered]@{
        F1 = ClientData $f1Trigger $f1Actions
        F2 = ClientData $f2Trigger $f2Actions
        F3 = ClientData $f3Trigger $f3Actions
    }

    # --------------------------------------------------------------------------------------------
    # Static checks
    # --------------------------------------------------------------------------------------------
    Write-Host "`nStatic checks"
    $fail = $false
    $refPath = Join-Path $outDir 'reference-shapes.json'
    $refOps = @()
    if (Test-Path $refPath) {
        $refText = Get-Content $refPath -Raw -Encoding utf8
        $refOps = [regex]::Matches($refText, '"operationId"\s*:\s*"([^"]+)"') | ForEach-Object { $_.Groups[1].Value } | Sort-Object -Unique
    }
    foreach ($op in $OpsUsed) {
        if ($refOps -contains $op) { Write-Host "  OK   operation $op is in reference-shapes.json" }
        else { Write-Host "  FAIL operation $op not found in reference-shapes.json"; $fail = $true }
    }
    function Get-Names([System.Collections.IDictionary]$actions, [System.Collections.Generic.HashSet[string]]$set) {
        foreach ($k in $actions.Keys) {
            [void]$set.Add($k); $a = $actions[$k]
            if ($a.Contains('actions')) { Get-Names $a['actions'] $set }
            if ($a.Contains('else'))    { Get-Names $a['else']['actions'] $set }
        }
    }
    $Json = @{}
    foreach ($k in $Flows.Keys) {
        $text = $Flows[$k] | ConvertTo-Json -Depth 60
        $Json[$k] = $text
        try { $null = $text | ConvertFrom-Json -Depth 60; Write-Host "  OK   $k definition parses as JSON ($($text.Length) characters)" }
        catch { Write-Host "  FAIL $k definition does not parse: $($_.Exception.Message)"; $fail = $true }
        $names = [System.Collections.Generic.HashSet[string]]::new()
        Get-Names $Flows[$k].properties.definition.actions $names
        $vars = [regex]::Matches($text, '"type":\s*"InitializeVariable"[\s\S]*?"name":\s*"([^"]+)"') | ForEach-Object { $_.Groups[1].Value }
        foreach ($m in [regex]::Matches($text, "(?:outputs|body|items|result|actions)\('([^']+)'\)")) {
            if (-not $names.Contains($m.Groups[1].Value)) { Write-Host "  FAIL $k references unknown action '$($m.Groups[1].Value)'"; $fail = $true }
        }
        foreach ($m in [regex]::Matches($text, "variables\('([^']+)'\)")) {
            if ($vars -notcontains $m.Groups[1].Value) { Write-Host "  FAIL $k uses uninitialised variable '$($m.Groups[1].Value)'"; $fail = $true }
        }
        if ($text -match '"MISSING"') { Write-Host "  FAIL $k contains unresolved columns"; $fail = $true }
        $file = Join-Path $outDir "$k.json"
        Set-Content -Path $file -Value $text -Encoding utf8
        Write-Host "  Saved $file"
    }
    if ($Missing.Count -gt 0) {
        $fail = $true
        Write-Host "`n  FAIL unresolved metadata:"
        $Missing | Sort-Object -Unique | ForEach-Object { Write-Host "    - $_" }
    }
    if ($Warnings.Count -gt 0) {
        Write-Host "`n  WARN optional values omitted (the label is still written into ncsau_outcome):"
        $Warnings | Sort-Object -Unique | ForEach-Object { Write-Host "    - $_" }
    }

    Write-Host "`nResolved values"
    Write-Host "  Intent band Hot/Warm/Cold: $HOT / $WARM / $COLD"
    Write-Host "  Consent Granted: $GRANTED"
    Write-Host "  Recommendation Proposed/Accepted/Modified: $PROPOSED / $ACCEPTED / $MODIFIED"
    Write-Host ("  Entity sets: " + (($Meta.Values | Sort-Object Name | ForEach-Object { "$($_.Name)=$($_.Set)" }) -join ', '))
    Write-Host "  Columns used:"
    $Used | ForEach-Object { Write-Host "    $_" }

    Write-Host "`nComponents"
    Write-Host "  Connection reference: $ConnectionReferenceLogicalName ($ConnectionReferenceDisplayName), Microsoft Dataverse, unbound"
    foreach ($k in $FlowNames.Keys) { Write-Host "  Cloud flow $k : $($FlowNames[$k]) (Draft)" }

    if ($fail) { throw 'Static checks failed. Nothing was written to Dataverse. Send this log to Claude.' }
    if (-not $Apply) { Write-Host "`nPLAN complete. Nothing was written to Dataverse. Review docs/flows/F1.json to F3.json, then run with -Apply."; return }

    # --------------------------------------------------------------------------------------------
    # Apply
    # --------------------------------------------------------------------------------------------
    Write-Host "`nAPPLY"
    $cr = Rows (Invoke-DV -Path ("connectionreferences?`$select=connectionreferenceid,connectionid&`$filter=connectionreferencelogicalname eq '$ConnectionReferenceLogicalName'"))
    if ($cr.Length -gt 0) {
        Write-Host "  SKIP connection reference $ConnectionReferenceLogicalName exists ($($cr[0].connectionreferenceid)); not modified"
    } else {
        $body = [ordered]@{
            connectionreferencelogicalname = $ConnectionReferenceLogicalName
            connectionreferencedisplayname = $ConnectionReferenceDisplayName
            connectorid = $API
            description = 'Dataverse connection for NCS SJ2 flows F1 to F3. Bind a connection in the portal before turning the flows on.'
        } | ConvertTo-Json
        $id = Invoke-DV -Path 'connectionreferences' -Method POST -Body $body -InSolution -ReturnEntityId
        Write-Host "  CREATED connection reference $ConnectionReferenceLogicalName ($id)"
    }
    foreach ($k in $FlowNames.Keys) {
        $n = $FlowNames[$k]
        $wf = Rows (Invoke-DV -Path ("workflows?`$select=workflowid&`$filter=category eq 5 and name eq '$n'"))
        if ($wf.Length -gt 0) { Write-Host "  SKIP [$k] $n exists ($($wf[0].workflowid)); not modified. Log this in EXISTING_COMPONENTS.md section 8."; continue }
        $body = [ordered]@{
            name          = $n
            category      = 5
            type          = 1
            primaryentity = 'none'
            description   = "Built by scripts/Build-FlowsDay2.ps1 from $($FlowSpecs[$k])."
            clientdata    = ($Flows[$k] | ConvertTo-Json -Depth 60 -Compress)
        } | ConvertTo-Json -Depth 5
        try {
            $id = Invoke-DV -Path 'workflows' -Method POST -Body $body -InSolution -ReturnEntityId
            $chk = Invoke-DV -Path "workflows($id)?`$select=name,statecode,statuscode"
            Write-Host "  CREATED [$k] $n ($id) statecode $($chk.statecode) (0 = Draft)"
        } catch {
            Write-Host "  FAILED [$k] $n"
            Write-Host $_.Exception.Message
        }
    }
    Write-Host @"

Next steps (manual):
  1. make.powerapps.com > Solutions > NCS Student Journey Phase 2 v2 > Connection references >
     $ConnectionReferenceDisplayName > select or create a Microsoft Dataverse connection (as Julius) > Save.
  2. Run: .\scripts\Build-FlowsDay2.ps1 -Activate
  3. Later: open F2 in the designer and replace PLACEHOLDER_Run_a_prompt with Run a prompt.
"@
}
finally {
    Stop-Transcript | Out-Null
}
