# Demo Solution Design: NCS Student Journey Phase 2 v2

Version 0.1, 5 December 2026. Requirement IDs refer to `docs/REQUIREMENTS.md`.

## 1. Design principles
1. Build on the baseline, never change it. New tables, new columns on existing tables, new forms and views, new flows, and new pages are allowed. Changes to an existing Power Pages component or Copilot Studio agent are made on a duplicate named with the suffix `_phase2`; new Power Pages components and agents carry the same suffix.
2. Dataverse stands in for the application platform and student system (C6). Every stand-in is labelled `[MOCK]`.
3. Agents recommend; people decide (FR-CTL-002). No agent or flow writes an assessor decision, offer, or pathway approval.
4. One persona story first. Everything that does not serve the hero scenario (HS-01 to HS-09) is deferred.

## 2. Scope summary
| Stage | Agent | Built for demo | Deferred |
|---|---|---|---|
| Recruit | 1 Lead Qualification | Rules-based intent score, band, drivers, Next Best Action with adviser review | Propensity model, Journeys, Agent 6 outreach |
| Apply | 2 Application Intake | Portal multistep application, checklist, resume, submit, agent topics | Real application platform, SSO with university IdP |
| Documents | 7 Document Quality | AI Builder prompt classification and extraction, mismatch and expiry checks, correction loop | Malware scan, Document Intelligence custom models |
| Assess | 3 Admissions Assessment | Versioned rules, rule results, AI summary, officer decision | Scholarships, RPL, credit transfer |
| Pathway | 8 Alternative Pathway | Pathway catalogue, ranking, explanation, officer acceptance | Credit rules, campus capacity |
| Support | 5 Adviser Handover | Case with full context, queue by reason | Unified routing, SLA, outcome return |
| Retain and Learn | 4 and 9 | Stretch only | Full build |

## 3. Data model

### 3.1 Reused without change
`contact`, `lead`, `ncsau_program` (course), `ncsau_programinterest` (course interest), `ncsau_engagementevent` (engagement signal), `ncsau_chatsession`, `ncsau_recruitmentfollowup` (adviser task), `incident` (case), existing global choices.

### 3.2 New global choices (values from 212480000)
| Choice | Values |
|---|---|
| `ncsau_applicationstatus` | Draft, In Progress, Action Required, Ready to Submit, Submitted, Under Assessment, Assessed, Pathway Recommended, Withdrawn |
| `ncsau_applicanttype` | Domestic, International |
| `ncsau_studylevel` | Foundation, Diploma, Undergraduate, Pre-Master's, Postgraduate Coursework |
| `ncsau_campus` | Melbourne, Sydney, Online |
| `ncsau_documenttype` | Academic Transcript, Completion Certificate, Identity Document, English Test Result, CV, Personal Statement, Other |
| `ncsau_documentstatus` | Pending, Processing, Accepted, Correction Required, Manual Review, Rejected, Superseded |
| `ncsau_checkliststatus` | Missing, Uploaded, Under Review, Action Required, Complete, Waived |
| `ncsau_documentissue` (multi-select) | Name Mismatch, Date of Birth Mismatch, Expired, Unreadable, Missing Pages, Duplicate, Wrong Document Type, Low Confidence |
| `ncsau_intentband` | Hot, Warm, Cold |
| `ncsau_recommendationstatus` | Proposed, Accepted, Modified, Dismissed |
| `ncsau_ruletype` | Academic Entry, English Language, Prerequisite, Identity, Equivalency |
| `ncsau_ruleresult` | Met, Not Met, Insufficient Evidence |
| `ncsau_assessmentrecommendation` | Offer, Conditional Offer, Alternative Pathway, Request Information, Refer for Review |
| `ncsau_assessordecision` | Accept, Modify, Reject |
| `ncsau_pathwaytype` | Foundation, Bridging, Packaged, Alternative Course |
| `ncsau_journeyagent` | 1 Lead Qualification, 2 Application Intake, 3 Admissions Assessment, 4 Student Success, 5 Adviser Handover, 6 Re-engagement, 7 Document Quality, 8 Alternative Pathway, 9 Intervention Effectiveness, Orchestrator |
| `ncsau_handoverreason` | Requested by Student, Low Confidence, Complex Eligibility, Document Exception, Visa or International, Complaint or Sensitive, Deadline Risk |

### 3.3 New columns on existing tables
| Table | Column | Type | Notes |
|---|---|---|---|
| `ncsau_program` | `ncsau_StudyLevel` | Choice `ncsau_studylevel` | Existing `ncsau_programtype` has no Bachelor or Master value; a new column avoids altering the existing choice |
| `lead` | `ncsau_IntentScore` | Whole number 0 to 100 | LQ-03 |
| `lead` | `ncsau_IntentBand` | Choice `ncsau_intentband` | Hot 70 to 100, Warm 40 to 69, Cold 0 to 39 |
| `lead` | `ncsau_ScoreDrivers` | Multiline text | Plain-language list of contributing signals |
| `lead` | `ncsau_ScoreCalculatedOn` | Date and time | |
| `lead` | `ncsau_MarketingConsent` | Choice (Granted, Withdrawn, Not Given) | FR-INT-004; separate from the existing `ncsau_consentstatus` |
| `lead` | `ncsau_AdviserContactRequested` | Yes/No | FR-INT-004 |
| `lead` | `ncsau_LastMeaningfulEngagement` | Date and time | Dormancy view |
| `lead` | `ncsau_ApplicantType` | Choice `ncsau_applicanttype` | Qualification question |
| `contact` | `ncsau_Citizenship` | Text 100 | Pre-population |
| `contact` | `ncsau_CountryOfResidence` | Text 100 | |
| `incident` | `ncsau_Application` | Lookup `ncsau_application` | HO-01 |
| `incident` | `ncsau_OriginatingAgent` | Choice `ncsau_journeyagent` | |
| `incident` | `ncsau_HandoverReason` | Choice `ncsau_handoverreason` | |
| `incident` | `ncsau_ContextSummary` | Multiline text 10,000 | AI-generated, labelled as such |
| `incident` | `ncsau_OutstandingActions` | Multiline text | |
| `incident` | `ncsau_RecommendedNextAction` | Multiline text | |
| `incident` | `ncsau_ChatSession` | Lookup `ncsau_chatsession` | Transcript reference |

### 3.4 New tables
All are user or team owned, auditing on.

**`ncsau_Intake`** (Intake): `ncsau_Name` (primary, for example "Master of IT - July 2027"), `ncsau_Program` (lookup), `ncsau_StartDate`, `ncsau_ApplicationCloseDate`, `ncsau_Campus`, `ncsau_IsOpen` (Yes/No). Alternate key: Program + StartDate + Campus.

**`ncsau_Application`** (Application):
| Column | Type | Notes |
|---|---|---|
| `ncsau_ApplicationReference` | Autonumber `APP-{SEQNUM:6}` | Primary name; seed so the hero record is APP-000123 |
| `ncsau_Contact` | Lookup contact, required | |
| `ncsau_Lead` | Lookup lead | Originating lead |
| `ncsau_Program` | Lookup `ncsau_program`, required | |
| `ncsau_Intake` | Lookup `ncsau_intake`, required | |
| `ncsau_ApplicantType` | Choice | |
| `ncsau_StudyMode` | Choice `ncsau_studypreference` (existing) | |
| `ncsau_Campus` | Choice | |
| `ncsau_Status` | Choice `ncsau_applicationstatus` | Default Draft |
| `ncsau_LastCompletedStep` | Whole number | Resume point (HS-03) |
| `ncsau_CompletionPercent` | Whole number | |
| `ncsau_EligibilityAnswers` | Multiline text (JSON) | FR-APP-004 |
| `ncsau_DeclarationAccepted`, `ncsau_DeclarationAcceptedOn` | Yes/No, Date and time | |
| `ncsau_PrivacyConsent`, `ncsau_PrivacyConsentOn` | Yes/No, Date and time | |
| `ncsau_SubmittedOn` | Date and time | |
| `ncsau_ChatSession` | Lookup `ncsau_chatsession` | Conversation that started it |
| `ncsau_ApplicationChannel` | Choice (Portal, Agent, Adviser) | |
| Alternate key `ncsau_ak_contact_program_intake` | Contact + Program + Intake | Idempotency (AI-08) |

**`ncsau_AcademicHistory`** (Academic History): `ncsau_Name`, `ncsau_Application`, `ncsau_Contact`, `ncsau_Institution`, `ncsau_Qualification`, `ncsau_QualificationLevel` (choice: Secondary, Diploma, Bachelor, Master, Other), `ncsau_Country`, `ncsau_CompletionDate`, `ncsau_ResultSummary`, `ncsau_AggregateScore` (decimal, for example ATAR 86.40), `ncsau_Source` (Applicant Entered, Extracted), `ncsau_SourceDocument` (lookup), `ncsau_Verified` (Yes/No).

**`ncsau_ChecklistRule`** (Checklist Rule): `ncsau_Name`, `ncsau_Program` (optional; blank means all), `ncsau_StudyLevel`, `ncsau_ApplicantType` (blank means all), `ncsau_DocumentType`, `ncsau_IsMandatory`, `ncsau_Guidance` (applicant-facing text), `ncsau_EffectiveFrom`, `ncsau_EffectiveTo`, `ncsau_Version`.

**`ncsau_ChecklistItem`** (Checklist Item): `ncsau_Name`, `ncsau_Application` (parental), `ncsau_ChecklistRule`, `ncsau_DocumentType`, `ncsau_IsMandatory`, `ncsau_Status` (`ncsau_checkliststatus`), `ncsau_DueDate`, `ncsau_ApplicantMessage`, `ncsau_CurrentDocument` (lookup). Alternate key: Application + DocumentType.

**`ncsau_ApplicationDocument`** (Application Document):
| Column | Type | Notes |
|---|---|---|
| `ncsau_Name` | Text | File name |
| `ncsau_Application` | Lookup, parental | |
| `ncsau_ChecklistItem` | Lookup | |
| `ncsau_File` | File, max 10,240 KB | PDF, JPG, PNG, DOCX only (site setting) |
| `ncsau_DeclaredType` | Choice `ncsau_documenttype` | Chosen by applicant |
| `ncsau_ClassifiedType` | Choice `ncsau_documenttype` | From AI |
| `ncsau_ClassificationConfidence` | Decimal 0 to 1 | |
| `ncsau_Status` | Choice `ncsau_documentstatus` | |
| `ncsau_Issues` | Multi-select `ncsau_documentissue` | |
| `ncsau_ApplicantMessage` | Multiline text | Plain-language correction request, no internal risk logic |
| `ncsau_ExtractedName`, `ncsau_ExtractedDateOfBirth`, `ncsau_ExtractedDocumentNumber`, `ncsau_ExtractedExpiryDate`, `ncsau_ExtractedInstitution`, `ncsau_ExtractedQualification`, `ncsau_ExtractedResult`, `ncsau_ExtractedIssueDate` | Text or date | Extracted values for staff verification |
| `ncsau_ExtractionJson` | Multiline text 100,000 | Full extraction with per-field confidence and source location |
| `ncsau_OverallConfidence` | Decimal 0 to 1 | |
| `ncsau_FileHash` | Text 64 | SHA-256 for duplicate detection |
| `ncsau_Version`, `ncsau_IsCurrent`, `ncsau_PreviousVersion` | Whole number, Yes/No, self-lookup | FR-DOC-006 |
| `ncsau_ScanStatus` | Choice (Pending, Clean, Quarantined) | `[MOCK]` always Clean |
| `ncsau_ReviewedBy`, `ncsau_ReviewedOn` | Lookup user, Date and time | |

**`ncsau_EligibilityRule`** (Eligibility Rule): `ncsau_Name`, `ncsau_Program`, `ncsau_RuleType`, `ncsau_Description`, `ncsau_EvidenceField` (for example `QualificationLevel`, `EnglishOverall`, `EnglishMinBand`), `ncsau_Operator` (choice: Equals, At Least, Exists), `ncsau_RequiredValue` (text), `ncsau_IsMandatory`, `ncsau_Version`, `ncsau_EffectiveFrom`, `ncsau_EffectiveTo`, `ncsau_PolicyReference` (URL).

**`ncsau_Assessment`** (Assessment): `ncsau_Name`, `ncsau_Application`, `ncsau_EligibilityOutcome` (choice: All Met, Not Met, Needs Review), `ncsau_EvidenceSummary` (facts only, generated by flow from records), `ncsau_AICommentary` (labelled "AI-generated, verify before use"), `ncsau_Recommendation` (`ncsau_assessmentrecommendation`), `ncsau_RecommendationConfidence`, `ncsau_AssessorDecision` (`ncsau_assessordecision`), `ncsau_FinalOutcome` (`ncsau_assessmentrecommendation`), `ncsau_DecisionRationale`, `ncsau_Conditions`, `ncsau_DecidedBy`, `ncsau_DecidedOn`, `ncsau_RuleSetVersion`, `ncsau_PromptVersion`. Decision columns are secured with column security (Admissions Officer profile).

**`ncsau_RuleResult`** (Rule Result): `ncsau_Name`, `ncsau_Assessment` (parental), `ncsau_EligibilityRule`, `ncsau_RuleVersion`, `ncsau_Result` (`ncsau_ruleresult`), `ncsau_EvidenceValue`, `ncsau_EvidenceDocument` (lookup), `ncsau_Explanation`.

**`ncsau_Pathway`** (Approved Pathway): `ncsau_Name`, `ncsau_TargetProgram` (program the applicant wanted), `ncsau_PathwayProgram` (program offered instead), `ncsau_PathwayType`, `ncsau_AddressesRuleType`, `ncsau_EntryRequirementSummary`, `ncsau_ProgressionOutcome` (for example "Guaranteed entry to Master of IT on completion with credit average"), `ncsau_IsActive`.

**`ncsau_PathwayRecommendation`** (Pathway Recommendation): `ncsau_Name`, `ncsau_Assessment`, `ncsau_Application`, `ncsau_Pathway`, `ncsau_Intake`, `ncsau_Rank`, `ncsau_Explanation` (AI, labelled), `ncsau_StaffDecision` (`ncsau_assessordecision`), `ncsau_StaffRationale`, `ncsau_DecidedBy`, `ncsau_DecidedOn`.

**`ncsau_ScoringRule`** (Intent Scoring Rule): `ncsau_Name`, `ncsau_SignalType` (text matching the existing `ncsau_engagementevent` event type label), `ncsau_Points`, `ncsau_MaxOccurrences`, `ncsau_IsActive`. Seed from Backlog Business Rules sheet: enquiry +20, event +20, repeated course page visits +15, download +10, email engagement +10, application started +25.

**`ncsau_Recommendation`** (Next Best Action): `ncsau_Name`, `ncsau_Lead`, `ncsau_Contact`, `ncsau_RecommendedAction`, `ncsau_Reasoning` (AI, labelled), `ncsau_Status` (`ncsau_recommendationstatus`), `ncsau_AdviserNote`, `ncsau_FollowUp` (lookup `ncsau_recruitmentfollowup`), `ncsau_DecidedBy`, `ncsau_DecidedOn`.

**`ncsau_AgentActionLog`** (Agent Action Log): `ncsau_Name`, `ncsau_Agent` (`ncsau_journeyagent`), `ncsau_Action`, `ncsau_Contact`, `ncsau_Lead`, `ncsau_Application`, `ncsau_Case` (lookup incident), `ncsau_InputSummary` (no sensitive data), `ncsau_Outcome`, `ncsau_Confidence`, `ncsau_CorrelationId`, `ncsau_PromptVersion`. Organisation-owned; append-only via security role (no update or delete for any role except System Administrator).

### 3.5 Entity relationship diagram
```mermaid
erDiagram
  CONTACT ||--o{ LEAD : "existing"
  LEAD }o--|| PROGRAM : "primary program (existing)"
  LEAD ||--o{ ENGAGEMENT_EVENT : "existing"
  LEAD ||--o{ RECOMMENDATION : new
  RECOMMENDATION }o--o| RECRUITMENT_FOLLOWUP : "creates (existing table)"
  PROGRAM ||--o{ INTAKE : new
  CONTACT ||--o{ APPLICATION : new
  APPLICATION }o--|| PROGRAM : ""
  APPLICATION }o--|| INTAKE : ""
  APPLICATION ||--o{ CHECKLIST_ITEM : ""
  CHECKLIST_RULE ||--o{ CHECKLIST_ITEM : ""
  APPLICATION ||--o{ APPLICATION_DOCUMENT : ""
  CHECKLIST_ITEM ||--o{ APPLICATION_DOCUMENT : ""
  APPLICATION ||--o{ ACADEMIC_HISTORY : ""
  APPLICATION ||--o{ ASSESSMENT : ""
  ASSESSMENT ||--o{ RULE_RESULT : ""
  ELIGIBILITY_RULE ||--o{ RULE_RESULT : ""
  PROGRAM ||--o{ ELIGIBILITY_RULE : ""
  ASSESSMENT ||--o{ PATHWAY_RECOMMENDATION : ""
  PATHWAY ||--o{ PATHWAY_RECOMMENDATION : ""
  APPLICATION ||--o{ CASE : "handover (existing incident)"
  APPLICATION ||--o{ AGENT_ACTION_LOG : ""
```

## 4. Document handling (Agent 7)
| Document type | Sample file | Fields extracted | Checks |
|---|---|---|---|
| Academic Transcript | Year 12 Transcript | Name, student ID, institution, qualification, completion status, subjects and results, aggregate score, issue date | Name matches Contact; completion status Completed |
| Completion Certificate | Completion Certificate | Name, qualification, completion date, certificate ID | Name matches; date not in future |
| Identity Document | Passport | Name, date of birth, nationality, document number, expiry | Name and date of birth match Contact; expiry after intake start date |
| English Test Result | English Test Result | Name, candidate number, test date, band scores, overall | Name matches; test date within 2 years of intake start |
| CV | CV | Name, education summary | Classification only |
| Other | Year 11 Report | Classification only | Not required; shown as supporting evidence |

Processing: AI Builder prompt (GPT, document input) returns JSON with `documentType`, `confidence`, and a `fields` array of `{name, value, confidence, location}`. Thresholds (assumption A8): overall confidence at or above 0.85 and no mismatch gives Accepted; mismatch gives Correction Required with a plain message; below 0.60 gives Manual Review and a handover task. The file stays in the Dataverse file column (decision: simpler table permissions on Power Pages than SharePoint; SharePoint or Blob in the continuation plan). The hero mismatch uses a generated passport variant with date of birth 14 March 2005 (C7).

## 5. Application lifecycle
```mermaid
stateDiagram-v2
  [*] --> Draft: Start Application
  Draft --> InProgress: first step saved
  InProgress --> ActionRequired: document correction or missing mandatory item
  ActionRequired --> InProgress: replacement accepted
  InProgress --> ReadyToSubmit: all mandatory items Complete
  ReadyToSubmit --> Submitted: declaration and consent, Submit
  Submitted --> UnderAssessment: assessment flow starts
  UnderAssessment --> Assessed: officer decision recorded
  UnderAssessment --> PathwayRecommended: officer accepts pathway
  Draft --> Withdrawn
  InProgress --> Withdrawn
```
`edu_courseapplication` and its business process flow are **not** reused (assumption A3); step 00 verifies this against the live table and logs the decision.

## 6. User interface

### 6.1 Power Pages (student-facing, existing NCS College site)
New pages (new Power Pages components also carry the `_phase2` suffix; URLs use `-phase2`):
| Page | URL | Content |
|---|---|---|
| Apply_phase2 | `/apply-phase2` | Choose program and open intake (prefilled from query string or agent), eligibility questions, Start Application (calls flow F4) |
| Application_phase2 | `/application-phase2` | Multistep form on `ncsau_application`: 1 Personal Details (Contact fields), 2 Course and Intake, 3 Education (Academic History subgrid), 4 Documents (checklist with upload per item), 5 Declaration and Consent, 6 Review and Submit |
| My Applications_phase2 | `/my-applications-phase2` | List of the signed-in contact's applications with status |
| Application Status_phase2 | `/application-status-phase2` | Status, checklist (Complete, Missing, Action Required), document messages, next steps; no internal notes (FR-ASM-009) |

Duplicated pages (rule: never edit the original):
| Original | Duplicate | Change |
|---|---|---|
| How to Apply | How to Apply_phase2 | Add "Start your application" button to `/apply-phase2` |
| Home (if the agent embed or nav must change) | Home_phase2 | Embed `Student Journey Experience Agent_phase2` |
| Header web template (only if a navigation change cannot be done with a new web link) | Header_phase2 | Add My Applications link |

Security: new web role `Applicant_phase2`; table permissions (named with `_phase2`) with Contact scope on Application, parent scope on Checklist Item, Application Document, Academic History; read-only global on Program and Intake (open only). Site settings: `ncsau/Upload/AllowedTypes_phase2`, `ncsau/Upload/MaxSizeKB_phase2` = 10240.

### 6.2 Model-driven app (staff-facing)
New app **NCS Admissions Workspace** (`ncsau_AdmissionsWorkspace`), so baseline apps stay untouched.
| Area | Content |
|---|---|
| Recruitment | Leads with new form **Prospect 360** (profile, course and intake interest, engagement timeline, intent score, drivers, Next Best Action subgrid); views Hot Prospects, Warm Prospects, Adviser Action Required, Dormant Prospects (no meaningful engagement for 30 days) |
| Applications | Application with new form **Application 360** (status, checklist, documents, academic history, timeline, agent action log); views New, Incomplete, Action Required, Ready for Assessment, Submitted |
| Documents | Application Document **Document Review** form with file preview, extracted values beside application values; view Manual Review Queue |
| Assessment | Assessment **Assessment 360** form; custom page **Assessment Review** (facts, rule results, AI commentary panel clearly labelled, pathway options, Accept, Modify, Reject with rationale) |
| Support | Cases with new form **Adviser Case 360** |
| Configuration | Intakes, Checklist Rules, Eligibility Rules, Pathways, Scoring Rules |
| Dashboard | Application funnel, documents by status and issue, Hot leads by program |

Security roles: `NCS SJ2 Recruitment Adviser`, `NCS SJ2 Admissions Officer`, `NCS SJ2 Configuration Manager`; column security profile `NCS SJ2 Assessment Decision`.

## 7. Cloud flows
All in the new solution, prefix `NCS SJ2 -`, Dataverse connection reference `ncsau_sharedcommondataserviceforapps_ceef5`, Try, Catch, Finally scopes, and an Agent Action Log row on every agent-facing action.
| # | Flow | Trigger | Purpose | Agent |
|---|---|---|---|---|
| F1 | Calculate Intent Score | `ncsau_engagementevent` created (with Lead) | Sum active Scoring Rules, set score, band, drivers, last engagement | 1 |
| F2 | Generate Next Best Action | Lead `ncsau_intentband` changed to Hot or Warm | AI Builder prompt using score, stage, latest activity, consent; create Recommendation | 1 |
| F3 | Action Recommendation | Recommendation status changed to Accepted or Modified | Create Recruitment Follow-up; if action is Start Application, mark Lead as Application Ready | 1 |
| F4 | Create or Resume Application | Agent flow (from Copilot Studio) and Power Pages Web API call | Upsert by alternate key; pre-populate from Contact and Lead; return Application ID, reference, resume step | 2 |
| F5 | Generate Checklist | Application created, or Intake or Applicant Type changed | Create Checklist Items from active rules; skip existing items | 2 |
| F6 | Process Uploaded Document | Application Document created or file changed | `[MOCK]` scan, hash duplicate check, AI prompt classify and extract, compare, set status and message, update checklist, supersede previous version, log | 7 |
| F7 | Evaluate Completeness | Checklist Item status changed | Completion %, set Action Required or Ready to Submit | 2 |
| F8 | Submit Application | Agent flow and portal Submit | Verify Ready to Submit, declaration, consent; set Submitted once; email confirmation with reference | 2 |
| F9 | Run Assessment | Application status changed to Submitted | Create Assessment, evaluate Eligibility Rules into Rule Results, build evidence summary, AI commentary and recommendation; set Under Assessment; call F10 if any mandatory rule Not Met | 3 |
| F10 | Recommend Pathway | Child flow from F9 | Match Pathways by program and failed rule type, check open intakes, rank, AI explanation, create Pathway Recommendations, notify officer | 8 |
| F11 | Create Handover Case | Agent flow | Create Case with context columns, assign queue by reason, notify adviser, return case number | 5 |
| F12 | Application Status Notification | Application status changed to Action Required, Submitted, Assessed, Pathway Recommended | Email applicant with approved wording, no internal detail | 2 |

The existing flows on `lead` are untouched. F1 to F3 run alongside "NCS College - Create Requirement Follow-up when the Lead is ready"; F3 checks for an open follow-up first to avoid duplicates (assumption A10).

## 8. Agents (Copilot Studio)
| Agent | Type | Channel | Key topics and tools |
|---|---|---|---|
| Student Journey Experience Agent_phase2 | Duplicate of the existing orchestrator (Orchestration, OR-01) | Power Pages | Instructions for guided journey; connected to the agents below; holds Lead ID and Application ID in global variables |
| Application Intake Agent_phase2 (Agent 2) | New child agent | Via orchestrator | Start Application, Continue Application, What's Missing, Application Status, How do I complete this, Submit Application; tools F4, F8 and Dataverse read; knowledge: How to Apply, Entry Requirements, Key Dates pages and Program table |
| Document Quality Agent_phase2 (Agent 7) | New child agent | Via orchestrator | Explain document status and correction message; directs uploads to the secure page (FR-CTL-003); processing itself is F6 |
| Admissions Assessment Agent_phase2 (Agents 3 and 8) | New agent, staff-facing | Model-driven app side pane or Teams | Summarise applicant evidence, explain rule results, explain pathway options; read-only tools; cannot write decisions |
| Adviser Handover Agent_phase2 (Agent 5) | New child agent | Via orchestrator and other agents | Detect handover triggers, summarise conversation, F11 |
| Lead Qualification | Topic on the staff agent | Model-driven app | Explain score drivers and Next Best Action |

Common rules: model knowledge off; generative answers only from listed knowledge; no collection of passport numbers, card numbers, or health details in chat; every tool call logs to Agent Action Log. If the tenant offers a copy or duplicate function for agents, use it for the orchestrator; otherwise create a new agent and copy configuration (the original has empty instructions and only system topics, so nothing is lost).

## 9. Demo data
Programs: Master of Information Technology (Postgraduate Coursework), Diploma of Information Technology (Diploma), Bachelor of Information Technology (Undergraduate). Intakes: February 2027 and July 2027 for each. Rules for Master of IT: bachelor's degree or equivalent (Academic Entry), IELTS overall 6.5 with no band below 6.0 (English), valid identity document (Identity). Pathway: Diploma of IT then Bachelor of IT, addresses Academic Entry for Master of IT.

| Persona | Scenario | Expected path |
|---|---|---|
| Alex Morgan (hero, NZ citizen in Melbourne) | Master of IT July 2027, sample documents | Passport mismatch then replacement; Academic Entry Not Met; pathway Diploma of IT recommended and accepted |
| Priya Sharma (international) | Bachelor of IT February 2027 | All documents accepted; recommendation Offer |
| Sam Nguyen (domestic) | Diploma of IT July 2027 | Unreadable transcript, Manual Review, handover Case |
