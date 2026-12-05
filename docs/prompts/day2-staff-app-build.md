# Copilot prompt: Day 2 staff app build (forms and views)

Version 4, 6 December 2026. Scope: forms, views, form and view selection in the app, publish and validate. Written for a colleague to run end to end while the project lead works on flows and agents.

**What the colleague needs**
- A clone of `ncsau-julius-belleza/ncsau-phase-2` (private; ask Julius for access), VS Code with GitHub Copilot, PowerShell 7 and `Az.Accounts` (`Install-Module Az.Accounts -Scope CurrentUser`, then `Connect-AzAccount`).
- System Customiser or System Administrator in https://ncsaueducationdemo.crm6.dynamics.com/.
- To read first: `.github/copilot-instructions.md` (hard rules), `docs/ui/model-driven-app.md`, `docs/ui/sitemap.md`, `docs/ASSUMPTIONS.md` A29.

**Before you start**
1. Confirm the app repair has been applied: `.\scripts\Repair-AdmissionsWorkspaceApp.ps1` should plan 0 sitemap changes and 0 tables to add. If not, run it with `-Apply` and check the end of the output no longer says "App does not reference at least one entity".
2. Agree with the project lead that nobody else is editing or publishing `lead`, `ncsau_recommendation` or `ncsau_scoringrule` while this runs (concurrent publishes cause `0x80071151` and can overwrite work).
3. Open the repository in VS Code, open Copilot Chat in **Agent** mode, and paste everything below the line.
4. Approve terminal commands when asked. Copilot stops after each `-WhatIf`; reply `apply` only when the plan looks right (no updates to anything except the auto-created Next Best Action and Intent Scoring Rule forms; missing fields reported).
5. If anything fails, paste the error (or the log name in `logs/`) to Julius, who can check it with Claude.
6. When finished, commit the script, log and doc changes on a branch and raise a pull request (push as your own account; do not commit secrets).

---

Complete `scripts/Build-StaffAppDay2.ps1` so it builds the Day 2 slice of the staff app through the Web API. Follow `.github/copilot-instructions.md` hard rules 1 and 3, `docs/ui/model-driven-app.md` (sections `lead - Prospect 360`, `ncsau_Recommendation - Next Best Action`, `ncsau_ScoringRule - Intent Scoring Rule`) and `docs/ASSUMPTIONS.md` A29.

## Constraints
- The Dataverse MCP server is blocked by policy and `copilot-instructions.md` is out of date on that point. Use only `scripts/Invoke-Dataverse.ps1`: GET is free; any write needs `-AllowWrite`; pass `-SolutionUniqueName ncsau_NCSStudentJourneyPhase2v2` on every create.
- Default is `-WhatIf` (read only, print plan). `-Apply` writes. Stop after `-WhatIf` and wait for me.
- Idempotent: skip any form or view whose name already exists on that table; log every create, update and skip to `logs/staffapp-day2-<timestamp>.log`.
- Retry on `0x80071151` (customisation lock), 5 attempts, 20 seconds apart.
- PowerShell: never test `.length` or `.count` on a parsed JSON object (use `$obj.PSObject.Properties['length']`); in single-quoted strings use plain `"`, never `\"`.
- Never PATCH an existing lead form or view. Never change table settings (for example `IsQuickCreateEnabled`), the default form, or form order. Never call `PublishAllXml`. Do not change `scripts/Repair-AdmissionsWorkspaceApp.ps1` or the sitemap except the optional step 6.
- App id `c6ddc2d2-d5f0-f111-84eb-6045bd40e647`; sitemap id `05d070d1-d5f0-f111-84eb-6045bd40ec28`.
- Precondition: abort if `ValidateApp` still reports "App does not reference at least one entity".

## Resolving names
- Resolve every field's logical name and attribute type from `EntityDefinitions(LogicalName='<table>')/Attributes`. Use `src/schema/schema.json` for the new columns' schema names. Lead standard fields: Topic `subject`, First Name `firstname`, Last Name `lastname`, Email `emailaddress1`, Mobile Phone `mobilephone`, Company `companyname`, Owner `ownerid`.
- If a field in the spec does not exist, leave it out and report it in the plan. Do not create columns.
- Resolve option values from metadata, never hard-code: `ncsau_intentband` Hot (expected 150820000), and the Recommendation Status options Proposed, Accepted, Modified.
- Subgrid relationships (already confirmed): `ncsau_engagementevent_lead_lead`, `ncsau_programinterest_lead_lead`, `ncsau_recommendation_lead`. Omit Recruitment Follow-ups (A29).
- Get each custom table's `ObjectTypeCode` from metadata for `layoutxml` (lead is 4).

## 1. Forms

**FormXML recipe.** GET the lead "Information" form (`systemforms(9886ead0-4fcc-4747-9a18-08e7a9a6de71)?$select=formxml`) read-only as a reference. Build new formxml with this shape (new GUIDs in braces for every tab, section and cell id):

```xml
<form>
  <tabs>
    <tab name="tab_summary" id="{guid}" expanded="true" showlabel="true" verticallayout="true">
      <labels><label description="Summary" languagecode="1033" /></labels>
      <columns><column width="100%"><sections>
        <section name="sec_prospect" id="{guid}" showlabel="true" showbar="false" columns="1">
          <labels><label description="Prospect" languagecode="1033" /></labels>
          <rows>
            <row><cell id="{guid}"><labels><label description="Topic" languagecode="1033" /></labels>
              <control id="subject" classid="{4273EDBD-AC1D-40d3-9FB2-095C621B552D}" datafieldname="subject" disabled="false" />
            </cell></row>
          </rows>
        </section>
      </sections></column></columns>
    </tab>
  </tabs>
</form>
```

Control `classid` by attribute type. Prefer the classid used for the same type in the reference form; fall back to these:
| Attribute type | classid |
|---|---|
| String (text) | {4273EDBD-AC1D-40d3-9FB2-095C621B552D} |
| String, email format | {ADA2203E-B4CD-49be-9DDF-234642B43B52} |
| String, phone format | {8C10015A-B339-4982-9474-A95FE05631A5} |
| String, URL format | {71716B6C-711E-476c-8AB8-5D11542BFB47} |
| Memo | {E0DECE4B-6FC8-4a8f-A065-082708572369} |
| Integer | {C6D124CA-7EDA-4a60-AEA9-7FB8D318B68F} |
| DateTime | {5B773807-9FB2-42db-97C3-7A91EFF8ADFF} |
| Picklist, State, Status | {3EF39988-22BB-4f0b-BBBE-64B5A3748AEE} |
| Boolean | {67FAC785-CD58-4f9f-ABB3-4B7DDC6ED5ED} |
| Lookup, Owner, Customer | {270BD3DB-D9AF-4782-9025-509E298DEC0A} |

Subgrid cell (`rowspan="6"`), with `ViewId` set to the target table's default public view (`isdefault eq true and querytype eq 0`):
```xml
<cell id="{guid}" rowspan="6" colspan="1" showlabel="true">
  <labels><label description="Engagement Events" languagecode="1033" /></labels>
  <control id="sg_engagementevents" classid="{E7A81278-8635-4D9E-8D4D-59480B391C5B}" indicationOfSubgrid="true">
    <parameters>
      <TargetEntityType>ncsau_engagementevent</TargetEntityType>
      <RelationshipName>ncsau_engagementevent_lead_lead</RelationshipName>
      <ViewId>{default-view-guid}</ViewId><ViewIds>{default-view-guid}</ViewIds>
      <IsUserView>false</IsUserView><RecordsPerPage>5</RecordsPerPage><AutoExpand>Fixed</AutoExpand>
      <EnableQuickFind>false</EnableQuickFind><EnableViewPicker>false</EnableViewPicker>
      <EnableJumpBar>false</EnableJumpBar><ChartGridMode>Grid</ChartGridMode><EnableChartPicker>false</EnableChartPicker>
    </parameters>
  </control>
</cell>
```
Timeline: copy the timeline (or notes) cell from the reference form unchanged except for a new cell id. If the reference form has none, leave the timeline out and report it.

Create with POST `systemforms`: `objecttypecode`, `type` (2 main, 7 quick create), `name`, `description` ("Day 2 staff app; HS-01"), `formxml`, `formactivationstate` 1, `formpresentation` 1.

**1a. Prospect 360** (new, `lead`, type 2): Summary tab (sections Prospect, Journey, Score and action, Consent), Engagement tab (Timeline, subgrids Engagement Events, Next Best Actions, Program Interests), Conversation tab, exactly as in the spec.

**1b. Prospect Quick Create** (new, `lead`, type 7): only if `EntityDefinitions(LogicalName='lead')?$select=IsQuickCreateEnabled` is true; one tab, one section, the spec's Quick Create fields. If false, skip and add a row to `docs/EXISTING_COMPONENTS.md` section 8.

**1c. Next Best Action** (`ncsau_recommendation`) and **1d. Intent Scoring Rule** (`ncsau_scoringrule`). These are 2 of the 9 new tables created by our schema script in the target solution, so their auto-created main form ("Information", type 2) is ours and may be updated. PATCH that form's `name` and `formxml` per the spec. Label the Reasoning cell "Reasoning (AI-generated, verify before use)". If no auto-created main form exists, create a new one instead. Do not create Quick Create forms on these tables in this step.

## 2. Views
Create new public views (POST `savedqueries`: `name`, `returnedtypecode`, `querytype` 0, `isdefault` false, `fetchxml`, `layoutxml`). Leave the auto-created views unchanged. Every fetchxml must include the primary id attribute. `layoutxml` shape:
```xml
<grid name="resultset" object="4" jump="fullname" select="1" icon="1" preview="1">
  <row name="result" id="leadid"><cell name="subject" width="200" /><cell name="fullname" width="150" /></row>
</grid>
```
- `lead` **Hot Prospects**: columns per spec; filter `statecode` = 0 and `ncsau_intentband` = Hot; order `ncsau_intentscore` desc, `modifiedon` desc.
- `lead` **Adviser Action Required**: filter `statecode` = 0 and (`ncsau_followuprequired` = 1 or `ncsau_advisercontactrequested` = 1); order `ncsau_followupdue` asc, `ncsau_intentscore` desc.
- `lead` **Dormant Prospects**: filter `statecode` = 0 and `ncsau_lastmeaningfulengagement` operator `olderthan-x-days` value 30; order asc.
- `ncsau_recommendation` **Proposed Actions** (Status = Proposed, `createdon` asc) and **Accepted or Modified Actions** (Status in Accepted, Modified; Decided On desc).
- `ncsau_scoringrule` **Active Scoring Rules** (Is Active = Yes) and **Inactive Scoring Rules** (Is Active = No), both ordered by Event Type Label asc.

## 3. Form selection and views in the app
POST `AddAppComponents` with `AppId` and components:
- forms: `{"@odata.type":"Microsoft.Dynamics.CRM.systemform","formid":"<id>"}` for Prospect 360, Prospect Quick Create (if made), Next Best Action, Intent Scoring Rule;
- views: `{"@odata.type":"Microsoft.Dynamics.CRM.savedquery","savedqueryid":"<id>"}` for every view in step 2, **plus each of the three tables' existing default public view** (adding a view to the app does not modify it), so the All Prospects page still has an active-leads view.
Adding specific forms or views restricts the app to them for that table; that is the intent. Do not set any form as the table default.

## 4. Publish only touched components
POST `PublishXml` with:
`<importexportxml><entities><entity>lead</entity><entity>ncsau_recommendation</entity><entity>ncsau_scoringrule</entity></entities><appmodules><appmodule>{c6ddc2d2-d5f0-f111-84eb-6045bd40e647}</appmodule></appmodules><sitemaps><sitemap>{05d070d1-d5f0-f111-84eb-6045bd40ec28}</sitemap></sitemaps></importexportxml>`
Log that publishing `lead` can also publish pending Lead changes by the other team.

## 5. Validate
GET `ValidateApp(AppModuleId=c6ddc2d2-d5f0-f111-84eb-6045bd40e647)` and log every issue and required component.

## 6. Optional: Hot Prospects page
If straightforward, set the Recruitment > Prospects "Hot Prospects" SubArea in the sitemap to open the Hot Prospects view (PATCH `sitemaps(...)` `sitemapxml`; change only that SubArea), then publish the sitemap only. If not straightforward, skip and report it; staff can pick the view from the view selector.

## Process
1. Implement, run `-WhatIf`, show me the plan (every create, update, skip and missing field). Stop.
2. When I reply `apply`, run `-Apply`, then show the validation result.
3. Add a row to `docs/BUILD_LOG.md` (Australian English, DD Month YYYY, no em dashes) and log any skips in `docs/EXISTING_COMPONENTS.md` section 8.
4. Tell me to check in the app: open Alex Morgan's lead and expect Prospect 360 with score 85, band Hot, drivers shown and nine engagement events; the Hot Prospects view lists Alex Morgan (85) and Priya Sharma (80); Adviser Action Required and Proposed Actions open without errors; Active Scoring Rules lists the 8 scoring rules; Next Best Action and Intent Scoring Rule records open in their renamed forms.
