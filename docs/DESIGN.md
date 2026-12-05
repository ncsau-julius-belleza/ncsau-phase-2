# Demo Solution Design: NCS Student Journey Phase 2 v2

Version 0.2, 5 December 2026 (revised after the environment check). Requirement IDs refer to `docs/REQUIREMENTS.md`.

## 1. Design principles
1. Build on the baseline, never change it. New tables, new columns on existing tables, new forms and views, new flows, and new pages are allowed. Changes to an existing Power Pages component or Copilot Studio agent are made on a duplicate named with the suffix `_phase2`; new Power Pages components and agents carry the same suffix.
2. Dataverse stands in for the application platform and student system (C6). Every stand-in is labelled `[MOCK]`.
3. Agents recommend; people decide (FR-CTL-002). No agent or flow writes an assessor decision, offer, or pathway approval.
4. One persona story first. Everything that does not serve the hero scenario (HS-01 to HS-09) is deferred.

## 2. Scope summary
| Stage | Agent | Built for demo | Deferred |
|---|---|---|---|
| Recruit | 1 Lead Qualification | Rules-based intent score from existing engagement event types, band, drivers, Next Best Action with adviser review | Propensity model, Journeys, Agent 6 outreach |
| Apply | 2 Application Intake | Portal multistep application, checklist, resume, submit, agent topics | Real application platform, SSO with university IdP |
| Documents | 7 Document Quality | AI Builder prompt classification and extraction, mismatch and expiry checks, correction loop | Malware scan, Document Intelligence custom models |
| Assess | 3 Admissions Assessment | Versioned rules, rule results, AI summary, officer decision | Scholarships, RPL, credit transfer |
| Pathway | 8 Alternative Pathway | Pathway catalogue, ranking, explanation, officer acceptance | Credit rules, campus capacity |
| Support | 5 Adviser Handover | Case with full context, queue by reason | Unified routing, SLA, outcome return |
| Retain and Learn | 4 and 9 | Stretch only | Full build |

## 3. Data model

Revised 5 December 2026 after the live environment check (`docs/ENVIRONMENT_CHECK.md`). Four planned tables already exist in the environment and are **reused**: the design adds new columns to them and never changes their existing columns or choices.

### 3.1 Reused without change
`contact`, `lead`, `ncsau_program` (course), `ncsau_programinterest` (course interest), `ncsau_engagementevent` (engagement signal), `ncsau_chatsession`, `ncsau_recruitmentfollowup` (adviser task), `incident` (case), existing global choices including `ncsau_applicationtype` (Domestic, International, Pathway (TBC)), `ncsau_programtype`, `ncsau_studypreference`, `ncsau_school`.

### 3.2 Reused with new columns (existing columns untouched)
These tables are in the baseline (live v1.0.0.1) and in `NCSStudentJourneyPhaseTwo`. They are added to `ncsau_NCSStudentJourneyPhase2v2` as existing tables without subcomponents, containing only the new columns below. Nothing is added to `NCSStudentJourneyPhaseTwo`.

**`ncsau_application`** (Application). Existing columns used as they are: `ncsau_ApplicationNumber` (reference), `ncsau_ApplicationStatus` (local choice), `ncsau_ApplicationType`, `ncsau_Contact`, `ncsau_Lead`, `ncsau_Program`, `ncsau_ProgramIntake`, `ncsau_IntendedIntake`, `ncsau_LastSectionCompleted` (text; stores the step number, for example "3"), `ncsau_SourceChatSession`, `ncsau_SubmittedOn`, `ncsau_DeclarationAccepted`.

| New column | Type | Notes |
|---|---|---|
| `ncsau_CompletionPercent` | Whole number | Drives "Ready to Submit" on the portal |
| `ncsau_EligibilityAnswers` | Existing single-line text, maximum 1,000 characters (JSON) | FR-APP-004; reused unchanged by user decision on 05 December 2026 |
| `ncsau_DeclarationAcceptedOn` | Date and time | |
| `ncsau_PrivacyConsent`, `ncsau_PrivacyConsentOn` | Yes/No, Date and time | FR-APP-009 |
| `ncsau_ApplicationChannel` | Choice (local: Portal, Agent, Adviser) | |
| Alternate key `ncsau_ak_application_contact_program_intake` | Contact + Program + ProgramIntake | Idempotency (AI-08). Create only if no duplicate rows exist; otherwise F4 checks before create |

Status mapping onto the existing local `ncsau_ApplicationStatus` (no new status column, see conflict C8):
| MVR status | Existing value used | How the demo shows it |
|---|---|---|
| Draft, In Progress | Draft | Portal label "In progress" when `ncsau_LastSectionCompleted` is set |
| Action Required | Incomplete | Set by F7 when a mandatory checklist item needs action |
| Ready to Submit | Draft with `ncsau_CompletionPercent` = 100 | Portal shows the Submit button |
| Submitted | Submitted | Set by F8 |
| (completeness confirmed) | Ready for Assessment | Set by F9 before assessment starts |
| Under Assessment | Under Assessment | Set by F9 |
| Pathway recommended | Pathway Review | Set by F10 |
| Assessed | Assessed | Set when the officer records the decision |
| Withdrawn | Withdrawn | |

Before Day 1, confirm whether `ncsau_ApplicationNumber` is an autonumber. If it is, the demo uses its format; if it is plain text, F8 writes the reference.

**`ncsau_applicationdocument`** (Application Document). Existing columns used: `ncsau_Application`, `ncsau_Contact`, `ncsau_DocumentFile`, `ncsau_FileName`, `ncsau_DocumentVersion`, `ncsau_Exception` (F6 writes a short issue summary), `ncsau_ProcessingStatus` (text; F6 mirrors the status label for compatibility with Phase Two components), `ncsau_RequirementType` (local; populated only where a value maps: CV, Academic transcript, English proficiency, Other).

| New column | Type | Notes |
|---|---|---|
| `ncsau_ChecklistItem` | Lookup `ncsau_checklistitem` | |
| `ncsau_DocumentType` | Choice `ncsau_documenttype` (new global) | Needed because the existing requirement type has no identity document value |
| `ncsau_ClassifiedType`, `ncsau_ClassificationConfidence` | Choice `ncsau_documenttype`, Decimal 0 to 1 | From AI |
| `ncsau_DocumentStatus` | Choice `ncsau_documentstatus` | Authoritative status for flows and views |
| `ncsau_Issues` | Multi-select `ncsau_documentissue` | |
| `ncsau_ApplicantMessage` | Multiline text | Plain-language correction request |
| `ncsau_ExtractedName`, `ncsau_ExtractedDateOfBirth`, `ncsau_ExtractedDocumentNumber`, `ncsau_ExtractedExpiryDate`, `ncsau_ExtractedInstitution`, `ncsau_ExtractedQualification`, `ncsau_ExtractedResult`, `ncsau_ExtractedIssueDate` | Text or date | |
| `ncsau_ExtractionJson` | Multiline text 100,000 | Per-field confidence and source location |
| `ncsau_OverallConfidence` | Decimal 0 to 1 | |
| `ncsau_FileHash` | Text 64 | Duplicate detection |
| `ncsau_IsCurrent`, `ncsau_PreviousVersion` | Yes/No, self-lookup | Version chain (existing `ncsau_DocumentVersion` holds the number) |
| `ncsau_ScanStatus` | Choice (local: Pending, Clean, Quarantined) | `[MOCK]` |
| `ncsau_ReviewedBy`, `ncsau_ReviewedOn` | Lookup user, Date and time | |

**`ncsau_checklistitem`** (Checklist Item). Existing columns used: `ncsau_Application`, `ncsau_Document` (current document), `ncsau_RequirementType` (populated where it maps), `ncsau_Status` (text; F5 and F7 mirror the status label).

| New column | Type |
|---|---|
| `ncsau_DocumentType` | Choice `ncsau_documenttype` |
| `ncsau_ChecklistStatus` | Choice `ncsau_checkliststatus` (authoritative) |
| `ncsau_IsMandatory` | Yes/No |
| `ncsau_DueDate` | Date only |
| `ncsau_ApplicantMessage` | Multiline text |
| `ncsau_ChecklistRule` | Lookup `ncsau_checklistrule` |
| Alternate key `ncsau_ak_checklistitem_application_type` | Application + DocumentType (create only if no duplicates) |

**`ncsau_programintake`** (Program Intake), used in place of the planned `ncsau_Intake`. Existing columns used: `ncsau_Program`, `ncsau_AcademicYear`, `ncsau_Campus` (local: NCS AU SYD, MEL, BNE, PER), `ncsau_Capacity`.

| New column | Type |
|---|---|
| `ncsau_StartDate` | Date only |
| `ncsau_ApplicationCloseDate` | Date only |
| `ncsau_IsOpen` | Yes/No |

**Other existing tables**
| Table | Column | Type | Notes |
|---|---|---|---|
| `lead` | `ncsau_IntentScore` | Whole number 0 to 100 | LQ-03 |
| `lead` | `ncsau_IntentBand` | Choice `ncsau_intentband` | Hot 70 to 100, Warm 40 to 69, Cold 0 to 39 |
| `lead` | `ncsau_ScoreDrivers` | Multiline text | |
| `lead` | `ncsau_ScoreCalculatedOn` | Date and time | |
| `lead` | `ncsau_MarketingConsent` | Choice (local: Granted, Withdrawn, Not Given) | FR-INT-004 |
| `lead` | `ncsau_AdviserContactRequested` | Yes/No | FR-INT-004 |
| `lead` | `ncsau_LastMeaningfulEngagement` | Date and time | Dormant view |
| `lead` | `ncsau_ApplicantType` | Choice `ncsau_applicationtype` (existing global) | |
| `contact` | `ncsau_Citizenship`, `ncsau_CountryOfResidence` | Text 100 | |
| `incident` | `ncsau_Application` | Lookup `ncsau_application` | HO-01 |
| `incident` | `ncsau_OriginatingAgent` | Choice `ncsau_journeyagent` | |
| `incident` | `ncsau_HandoverReason` | Choice `ncsau_handoverreason` | |
| `incident` | `ncsau_ContextSummary`, `ncsau_OutstandingActions`, `ncsau_RecommendedNextAction` | Multiline text | |
| `incident` | `ncsau_ChatSession` | Lookup `ncsau_chatsession` | |

The planned `ncsau_program.ncsau_StudyLevel` column is dropped: the demo now uses existing programs, so `ncsau_programtype` is enough.

### 3.3 New global choices (14)
Option values use the live option value prefix of the publisher attached to the target solution, after confirming it is the same publisher record as the baseline (assumption A16).

| Choice | Values |
|---|---|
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
| `ncsau_qualificationlevel` | Secondary, Diploma, Bachelor, Master, Other |

Dropped from the original list because an existing choice is reused: `ncsau_applicationstatus` (existing local status), `ncsau_applicanttype` (existing `ncsau_applicationtype`), `ncsau_campus` (existing intake campus), `ncsau_studylevel` (not needed).

### 3.4 New tables (10)
All user or team owned unless stated, auditing on. Lookups to intake point to `ncsau_programintake`.

**`ncsau_AcademicHistory`** (Academic History): `ncsau_Name`, `ncsau_Application`, `ncsau_Contact`, `ncsau_Institution`, `ncsau_Qualification`, `ncsau_QualificationLevel` (`ncsau_qualificationlevel`), `ncsau_Country`, `ncsau_CompletionDate`, `ncsau_ResultSummary`, `ncsau_AggregateScore` (decimal, for example ATAR 86.40), `ncsau_Source` (local: Applicant Entered, Extracted), `ncsau_SourceDocument` (lookup `ncsau_applicationdocument`), `ncsau_Verified`.

**`ncsau_ChecklistRule`** (Checklist Rule): `ncsau_Name`, `ncsau_Program` (optional; blank means all), `ncsau_ProgramType` (`ncsau_programtype`, optional), `ncsau_ApplicantType` (`ncsau_applicationtype`, blank means all), `ncsau_DocumentType`, `ncsau_IsMandatory`, `ncsau_Guidance`, `ncsau_EffectiveFrom`, `ncsau_EffectiveTo`, `ncsau_Version`.

**`ncsau_EligibilityRule`** (Eligibility Rule): `ncsau_Name`, `ncsau_Program`, `ncsau_RuleType`, `ncsau_Description`, `ncsau_EvidenceField` (for example `QualificationLevel`, `AggregateScore`, `EnglishOverall`, `EnglishMinBand`), `ncsau_Operator` (local: Equals, At Least, Exists), `ncsau_RequiredValue`, `ncsau_IsMandatory`, `ncsau_Version`, `ncsau_EffectiveFrom`, `ncsau_EffectiveTo`, `ncsau_PolicyReference`.

**`ncsau_Assessment`** (Assessment): `ncsau_Name`, `ncsau_Application`, `ncsau_EligibilityOutcome` (local: All Met, Not Met, Needs Review), `ncsau_EvidenceSummary`, `ncsau_AICommentary` (labelled "AI-generated, verify before use"), `ncsau_Recommendation` (`ncsau_assessmentrecommendation`), `ncsau_RecommendationConfidence`, `ncsau_AssessorDecision` (`ncsau_assessordecision`), `ncsau_FinalOutcome` (`ncsau_assessmentrecommendation`), `ncsau_DecisionRationale`, `ncsau_Conditions`, `ncsau_DecidedBy`, `ncsau_DecidedOn`, `ncsau_RuleSetVersion`, `ncsau_PromptVersion`. Decision columns secured with column security (Admissions Officer profile).

**`ncsau_RuleResult`** (Rule Result): `ncsau_Name`, `ncsau_Assessment` (parental), `ncsau_EligibilityRule`, `ncsau_RuleVersion`, `ncsau_Result` (`ncsau_ruleresult`), `ncsau_EvidenceValue`, `ncsau_EvidenceDocument` (lookup `ncsau_applicationdocument`), `ncsau_Explanation`.

**`ncsau_Pathway`** (Approved Pathway): `ncsau_Name`, `ncsau_TargetProgram`, `ncsau_PathwayProgram`, `ncsau_PathwayType`, `ncsau_AddressesRuleType`, `ncsau_EntryRequirementSummary`, `ncsau_ProgressionOutcome`, `ncsau_IsActive`.

**`ncsau_PathwayRecommendation`** (Pathway Recommendation): `ncsau_Name`, `ncsau_Assessment`, `ncsau_Application`, `ncsau_Pathway`, `ncsau_ProgramIntake`, `ncsau_Rank`, `ncsau_Explanation` (AI, labelled), `ncsau_StaffDecision` (`ncsau_assessordecision`), `ncsau_StaffRationale`, `ncsau_DecidedBy`, `ncsau_DecidedOn`.

**`ncsau_ScoringRule`** (Intent Scoring Rule): `ncsau_Name`, `ncsau_EventType` (whole number holding the existing `ncsau_eventtype` option value), `ncsau_EventTypeLabel`, `ncsau_Points`, `ncsau_MaxOccurrences`, `ncsau_IsActive`. Seed values are in section 9.

**`ncsau_Recommendation`** (Next Best Action): `ncsau_Name`, `ncsau_Lead`, `ncsau_Contact`, `ncsau_RecommendedAction`, `ncsau_Reasoning` (AI, labelled), `ncsau_Status` (`ncsau_recommendationstatus`), `ncsau_AdviserNote`, `ncsau_FollowUp` (lookup `ncsau_recruitmentfollowup`), `ncsau_DecidedBy`, `ncsau_DecidedOn`.

**`ncsau_AgentActionLog`** (Agent Action Log): reuse the existing user-owned table unchanged, including its `ncsau_AgentActionLogName` primary name, existing `ncsau_Action` and disabled table auditing, as accepted by the user on 05 December 2026. Add `ncsau_Agent` (`ncsau_journeyagent`), `ncsau_Contact`, `ncsau_Lead`, `ncsau_Application`, `ncsau_Case` (lookup incident), `ncsau_InputSummary`, `ncsau_Outcome`, `ncsau_Confidence`, `ncsau_CorrelationId`, and `ncsau_PromptVersion`. Append-only access still requires security roles; the existing unaudited table does not satisfy the original auditing design.

### 3.5 Entity relationship diagram
```mermaid
erDiagram
  CONTACT ||--o{ LEAD : "existing"
  LEAD ||--o{ ENGAGEMENT_EVENT : "existing"
  LEAD ||--o{ RECOMMENDATION : "new"
  RECOMMENDATION }o--o| RECRUITMENT_FOLLOWUP : "creates (existing)"
  SCORING_RULE ||--o{ ENGAGEMENT_EVENT : "weights (new)"
  PROGRAM ||--o{ PROGRAM_INTAKE : "existing + new cols"
  CONTACT ||--o{ APPLICATION : "existing + new cols"
  APPLICATION }o--|| PROGRAM : ""
  APPLICATION }o--|| PROGRAM_INTAKE : ""
  APPLICATION ||--o{ CHECKLIST_ITEM : "existing + new cols"
  CHECKLIST_RULE ||--o{ CHECKLIST_ITEM : "new"
  APPLICATION ||--o{ APPLICATION_DOCUMENT : "existing + new cols"
  APPLICATION ||--o{ ACADEMIC_HISTORY : "new"
  APPLICATION ||--o{ ASSESSMENT : "new"
  ASSESSMENT ||--o{ RULE_RESULT : "new"
  ELIGIBILITY_RULE ||--o{ RULE_RESULT : "new"
  ASSESSMENT ||--o{ PATHWAY_RECOMMENDATION : "new"
  PATHWAY ||--o{ PATHWAY_RECOMMENDATION : "new"
  APPLICATION ||--o{ CASE : "existing incident + new cols"
  APPLICATION ||--o{ AGENT_ACTION_LOG : "new"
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
Uses the existing `ncsau_ApplicationStatus` values (mapping in section 3.2).
```mermaid
stateDiagram-v2
  [*] --> Draft: Start Application (F4)
  Draft --> Incomplete: document correction or missing mandatory item (F7)
  Incomplete --> Draft: replacement accepted (F7)
  Draft --> Submitted: completion 100%, declaration and consent, Submit (F8)
  Submitted --> ReadyForAssessment: completeness confirmed (F9)
  ReadyForAssessment --> UnderAssessment: assessment created (F9)
  UnderAssessment --> PathwayReview: mandatory rule Not Met, pathway recommended (F10)
  UnderAssessment --> Assessed: officer records decision
  PathwayReview --> Assessed: officer accepts pathway with rationale
  Draft --> Withdrawn
```
`edu_courseapplication` and its four-stage business process flow (Draft, Application Submission, Assessment, Offer Outcome) are not used or changed.

## 6. User interface

### 6.1 Power Pages (student-facing, existing NCS College site)
New pages (new Power Pages components also carry the `_phase2` suffix; URLs use `-phase2`):
| Page | URL | Content |
|---|---|---|
| Apply_phase2 | `/apply-phase2` | Choose program and open intake from `ncsau_programintake` (prefilled from query string or agent), eligibility questions, Start Application (calls flow F4) |
| Application_phase2 | `/application-phase2` | Multistep form on `ncsau_application`: 1 Personal Details (Contact fields), 2 Course and Intake, 3 Education (Academic History subgrid), 4 Documents (checklist with upload per item), 5 Declaration and Consent, 6 Review and Submit |
| My Applications_phase2 | `/my-applications-phase2` | List of the signed-in contact's applications with status |
| Application Status_phase2 | `/application-status-phase2` | Status, checklist (Complete, Missing, Action Required), document messages, next steps; no internal notes (FR-ASM-009) |

Duplicated pages (rule: never edit the original):
| Original | Duplicate | Change |
|---|---|---|
| How to Apply | How to Apply_phase2 | Add "Start your application" button to `/apply-phase2` |
| Home (if the agent embed or nav must change) | Home_phase2 | Embed `Student Journey Experience Agent_phase2` |
| Header web template (only if a navigation change cannot be done with a new web link) | Header_phase2 | Add My Applications link |

Security: new web role `Applicant_phase2`; table permissions (named with `_phase2`) with Contact scope on Application, parent scope on Checklist Item, Application Document, Academic History; read-only global on Program and Program Intake (open only). Site settings: `ncsau/Upload/AllowedTypes_phase2`, `ncsau/Upload/MaxSizeKB_phase2` = 10240.

### 6.2 Model-driven app (staff-facing)
New app **NCS Admissions Workspace** (`ncsau_AdmissionsWorkspace`), so baseline apps stay untouched.
| Area | Content |
|---|---|
| Recruitment | Leads with new form **Prospect 360** (profile, course and intake interest, engagement timeline, intent score, drivers, Next Best Action subgrid); views Hot Prospects, Warm Prospects, Adviser Action Required, Dormant Prospects (no meaningful engagement for 30 days) |
| Applications | Application with new form **Application 360** (status, checklist, documents, academic history, timeline, agent action log); views New, Incomplete, Action Required, Ready for Assessment, Submitted |
| Documents | Application Document **Document Review** form with file preview, extracted values beside application values; view Manual Review Queue |
| Assessment | Assessment **Assessment 360** form; custom page **Assessment Review** (facts, rule results, AI commentary panel clearly labelled, pathway options, Accept, Modify, Reject with rationale) |
| Support | Cases with new form **Adviser Case 360** |
| Configuration | Program Intakes, Checklist Rules, Eligibility Rules, Pathways, Scoring Rules |
| Dashboard | Application funnel, documents by status and issue, Hot leads by program |

Security roles: `NCS SJ2 Recruitment Adviser`, `NCS SJ2 Admissions Officer`, `NCS SJ2 Configuration Manager`; column security profile `NCS SJ2 Assessment Decision`.

## 7. Cloud flows
All in the new solution, prefix `NCS SJ2 -`. Status values refer to the existing `ncsau_ApplicationStatus` (section 3.2), Dataverse connection reference `ncsau_sharedcommondataserviceforapps_ceef5`, Try, Catch, Finally scopes, and an Agent Action Log row on every agent-facing action.
| # | Flow | Trigger | Purpose | Agent |
|---|---|---|---|---|
| F1 | Calculate Intent Score | `ncsau_engagementevent` created (with Lead) | Sum active Scoring Rules, set score, band, drivers, last engagement | 1 |
| F2 | Generate Next Best Action | Lead `ncsau_intentband` changed to Hot or Warm | AI Builder prompt using score, stage, latest activity, consent; create Recommendation | 1 |
| F3 | Action Recommendation | Recommendation status changed to Accepted or Modified | Create Recruitment Follow-up; if action is Start Application, mark Lead as Application Ready | 1 |
| F4 | Create or Resume Application | Agent flow (from Copilot Studio) and Power Pages Web API call | Find existing application by Contact + Program + ProgramIntake (alternate key if created), else create; pre-populate from Contact and Lead; return Application ID, reference, resume step | 2 |
| F5 | Generate Checklist | Application created, or ProgramIntake or Application Type changed | Create Checklist Items from active rules; skip existing items | 2 |
| F6 | Process Uploaded Document | Application Document created or file changed | `[MOCK]` scan, hash duplicate check, AI prompt classify and extract, compare, set status and message, update checklist, supersede previous version, log | 7 |
| F7 | Evaluate Completeness | Checklist Item status changed | Completion %; set status Incomplete when an item needs action, back to Draft when resolved | 2 |
| F8 | Submit Application | Agent flow and portal Submit | Verify completion 100%, declaration, consent; set Submitted once; email confirmation with reference | 2 |
| F9 | Run Assessment | Application status changed to Submitted | Set Ready for Assessment, create Assessment, evaluate Eligibility Rules into Rule Results, build evidence summary, AI commentary and recommendation; set Under Assessment; call F10 if any mandatory rule Not Met | 3 |
| F10 | Recommend Pathway | Child flow from F9 | Match Pathways by program and failed rule type, check pathway entry rules and open intakes, rank, AI explanation, create Pathway Recommendations, set Pathway Review, notify officer | 8 |
| F11 | Create Handover Case | Agent flow | Create Case with context columns, assign queue by reason, notify adviser, return case number | 5 |
| F12 | Application Status Notification | Application status changed to Incomplete, Submitted, Pathway Review, Assessed | Email applicant with approved wording, no internal detail | 2 |

The existing flows on `lead` are untouched. F1 to F3 run alongside "NCS College - Create Requirement Follow-up when the Lead is ready"; F3 checks for an open follow-up first to avoid duplicates (assumption A10).

## 8. Agents (Copilot Studio)
| Agent | Type | Channel | Key topics and tools |
|---|---|---|---|
| Student Journey Experience Agent_phase2 | Duplicate of the existing orchestrator (Orchestration, OR-01) | Power Pages | Instructions for guided journey; connected to the agents below; holds Lead ID and Application ID in global variables |
| Application Intake Agent_phase2 (Agent 2) | New child agent | Via orchestrator | Start Application, Continue Application, What's Missing, Application Status, How do I complete this, Submit Application; tools F4, F8 and Dataverse read; knowledge: How to Apply, Entry Requirements, Key Dates pages, Program and Program Intake tables |
| Document Quality Agent_phase2 (Agent 7) | New child agent | Via orchestrator | Explain document status and correction message; directs uploads to the secure page (FR-CTL-003); processing itself is F6 |
| Admissions Assessment Agent_phase2 (Agents 3 and 8) | New agent, staff-facing | Model-driven app side pane or Teams | Summarise applicant evidence, explain rule results, explain pathway options; read-only tools; cannot write decisions |
| Adviser Handover Agent_phase2 (Agent 5) | New child agent | Via orchestrator and other agents | Detect handover triggers, summarise conversation, F11 |
| Lead Qualification | Topic on the staff agent | Model-driven app | Explain score drivers and Next Best Action |

Common rules: model knowledge off; generative answers only from listed knowledge; no collection of passport numbers, card numbers, or health details in chat; every tool call logs to Agent Action Log. If the tenant offers a copy or duplicate function for agents, use it for the orchestrator; otherwise create a new agent and copy configuration (the original has empty instructions and only system topics, so nothing is lost).

## 9. Demo data
Revised to use the existing program catalogue (conflict C9). NCS College is a pathway provider, so Alex's "Master of IT" goal is served by **Pre-Master's in Technology** (NCS-PMT-101), the college's route into a Master of IT.

| Course (existing record) | Role in demo | Intakes (new `ncsau_programintake` rows) |
|---|---|---|
| Pre-Master's in Technology (NCS-PMT-101) | Alex's target course | February 2027 and July 2027, NCS AU MEL |
| Bachelor Pathway in Artificial Intelligence (NCS-AI-301) | Priya's course; Alex's first-ranked pathway | February 2027 and July 2027, NCS AU MEL |
| Diploma of Cloud Technology (NCS-CLD-101) | Sam's course; Alex's second-ranked pathway | February 2027 and July 2027, NCS AU SYD |

Eligibility rules (version 1, effective 1 January 2026):
| Program | Rule type | Evidence field | Operator | Required |
|---|---|---|---|---|
| Pre-Master's in Technology | Academic Entry | QualificationLevel | At Least | Bachelor |
| Pre-Master's in Technology | English Language | EnglishOverall / EnglishMinBand | At Least | 6.5 / 6.0 |
| Pre-Master's in Technology | Identity | IdentityDocument | Exists | Accepted |
| Bachelor Pathway in AI | Academic Entry | AggregateScore | At Least | 70 |
| Bachelor Pathway in AI | English Language | EnglishOverall / EnglishMinBand | At Least | 6.0 / 5.5 |
| Diploma of Cloud Technology | Academic Entry | QualificationLevel | At Least | Secondary |
| Diploma of Cloud Technology | English Language | EnglishOverall | At Least | 5.5 |

Pathways: Pre-Master's in Technology to Bachelor Pathway in AI (Pathway type Packaged, addresses Academic Entry) and to Diploma of Cloud Technology (Alternative Course, addresses Academic Entry).

Checklist rules: Academic Transcript, Identity Document, and English Test Result are mandatory for International applicants on all three courses; Academic Transcript and Identity Document for Domestic; CV optional for Pre-Master's.

Scoring rules mapped to existing `ncsau_eventtype` labels (conflict C10):
| Event type | Points | Max occurrences |
|---|---|---|
| Conversation Started | 5 | 1 |
| Program Viewed | 5 | 3 |
| Program Compared | 10 | 1 |
| Admissions Question | 10 | 1 |
| Entry Requirement Question | 10 | 1 |
| Consent Accepted | 5 | 1 |
| Lead Captured (enquiry) | 20 | 1 |
| Application Intent | 25 | 1 |
Event attendance and email engagement from the Backlog example are not scored, because those event types do not exist. Alex's seeded events score 85 (Hot).

| Persona | Scenario | Expected path |
|---|---|---|
| Alex Morgan (hero, NZ citizen in Melbourne, International) | Pre-Master's in Technology, July 2027, sample documents | Passport mismatch then replacement; Academic Entry Not Met (Year 12, no bachelor's degree); Bachelor Pathway in AI ranked first; officer accepts with rationale |
| Priya Sharma (International) | Bachelor Pathway in AI, February 2027 | All documents accepted; all rules Met; recommendation Offer |
| Sam Nguyen (Domestic) | Diploma of Cloud Technology, July 2027 | Unreadable transcript, Manual Review, handover Case |
