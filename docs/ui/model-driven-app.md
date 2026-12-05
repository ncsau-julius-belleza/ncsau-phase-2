# NCS Admissions Workspace

Date: 06 December 2026  
Requirements: HS-01, HS-05, HS-07, HS-08, HS-09, AS-01, AS-04, AS-05, HO-01, FR-ASM-001, FR-ASM-003 to FR-ASM-005, FR-CTL-002, FR-CTL-004, FR-OPS-001, FR-OPS-003

## App decision and boundaries

Create a new model-driven app with unique name `ncsau_AdmissionsWorkspace` in solution `ncsau_NCSStudentJourneyPhase2v2`. Do not add staff features to or change `ncsau_NCSEducationRecruitmentHub` or `ncsau_StudentEngagement`. This follows assumption A1 and keeps both baseline apps untouched.

No Dataverse, app, form, view, or custom page is created by this specification. Existing tables are reused; the forms and views below are new components. Do not edit any existing form or view. Add existing tables to the target solution only as required by the approved schema and use the new columns already defined in [schema.json](../../src/schema/schema.json). Do not add anything to `NCSStudentJourneyPhaseTwo`.

**Build-step inventory:** Create the new app, new forms, views, and one custom page in the target solution. Duplicate none. Skip new tables, edits to existing forms/views, and changes to either baseline app or `NCSStudentJourneyPhaseTwo`.

The app covers all 17 new or extended tables in the design:

| Table | Form to add | Primary use |
|---|---|---|
| `lead` | Prospect 360 | Recruitment, engagement, next action |
| `ncsau_application` | Application 360 | Application processing |
| `ncsau_applicationdocument` | Document Review | Document verification |
| `ncsau_checklistitem` | Checklist Item | Requirement completion |
| `ncsau_programintake` | Program Intake | Intake operations |
| `contact` | Applicant Contact | Applicant profile and privacy |
| `incident` | Adviser Case 360 | Human handover |
| `ncsau_AcademicHistory` | Academic History | Applicant study evidence |
| `ncsau_ChecklistRule` | Checklist Rule | Checklist configuration |
| `ncsau_EligibilityRule` | Eligibility Rule | Assessment configuration |
| `ncsau_Assessment` | Assessment 360 | Human review and outcome |
| `ncsau_RuleResult` | Rule Result | Explainable rule evidence |
| `ncsau_Pathway` | Approved Pathway | Approved alternatives |
| `ncsau_PathwayRecommendation` | Pathway Recommendation | Ranked alternatives and officer response |
| `ncsau_ScoringRule` | Intent Scoring Rule | Lead scoring configuration |
| `ncsau_Recommendation` | Next Best Action | Adviser recommendation and response |
| `ncsau_AgentActionLog` | Agent Action Log | Trace of agent activity |

The forms are additional forms on existing tables, not replacements. Existing forms, local choices, and existing columns remain unchanged. The existing, user-owned `ncsau_AgentActionLog` remains unaudited as recorded in A24; the form does not remedy that audit gap.

## Form and view specifications

Form rules (agreed 06 December 2026):

- **Existing tables** (`lead`, `contact`, `incident`, `ncsau_application`, `ncsau_applicationdocument`, `ncsau_checklistitem`, `ncsau_programintake`, `ncsau_AgentActionLog`): create each named main form as a new form. Do not change the existing forms or the table's form order.
- **New tables** (the 9 created by the schema script): edit the main form and views that Dataverse created automatically and rename them to the names below. These belong to the target solution, so editing them is allowed and is faster than creating new forms.
- **Form selection:** in the app designer, include only the new or renamed form for each table. Do not set it as the table's default form; that would affect every app.
- **Quick Create:** create a Quick Create form only where the table already allows Quick Create (`lead`, `contact` and `incident` by default), or on the 9 new tables. Do not turn on "Allow quick create" on an existing table; that changes the table. Skip the other Quick Create lines below for existing tables where the setting is off.

Use the schema names in backticks to identify fields; select their displayed labels in the maker designer. A subgrid should open the related record in its new form where available.

### `lead` - Prospect 360

**Main form**

- **Summary tab**
  - Prospect: Topic, First Name, Last Name, Email, Mobile Phone, Company, Owner.
  - Journey: `ncsau_engagementstage`, `ncsau_applicanttype`, `ncsau_primaryprogram`, `ncsau_intendedintake`, `ncsau_studypreference`.
  - Score and action: `ncsau_IntentScore`, `ncsau_IntentBand`, `ncsau_ScoreCalculatedOn`, `ncsau_ScoreDrivers`, `ncsau_ainextaction`, `ncsau_followuprequired`, `ncsau_followupdue`.
  - Consent: `ncsau_MarketingConsent`, `ncsau_AdviserContactRequested`, `ncsau_consentstatus`.
- **Engagement tab**
  - Timeline control.
  - Subgrids: Engagement Events (`ncsau_engagementevent`, by lead, newest first), Program Interests (`ncsau_programinterest`), Next Best Actions (`ncsau_Recommendation`, newest first), Recruitment Follow-ups (`ncsau_recruitmentfollowup`, due date ascending).
- **Conversation tab**
  - `ncsau_aiconversationsummary`, `ncsau_aisessionid`, `ncsau_entrypageurl`, `ncsau_leadcapturemethod`, `ncsau_leadcapturetimestamp`, `ncsau_LastMeaningfulEngagement`.

**Quick Create:** Topic, First Name, Last Name, Email, Mobile Phone, `ncsau_primaryprogram`, `ncsau_intendedintake`, `ncsau_leadcapturemethod`, `ncsau_MarketingConsent`, Owner.

**Views**

1. **Hot Prospects** - Columns: Topic, Full Name, Email, `ncsau_primaryprogram`, `ncsau_intendedintake`, `ncsau_IntentScore`, `ncsau_IntentBand`, Owner, Modified On. Filter: active leads and `ncsau_IntentBand` = Hot. Sort: `ncsau_IntentScore` descending, Modified On descending.
2. **Adviser Action Required** - Columns: Topic, Full Name, `ncsau_primaryprogram`, `ncsau_IntentBand`, `ncsau_ainextaction`, `ncsau_followupdue`, Owner. Filter: active leads where `ncsau_followuprequired` = Yes or `ncsau_AdviserContactRequested` = Yes. Sort: `ncsau_followupdue` ascending, `ncsau_IntentScore` descending.
3. **Dormant Prospects** - Columns: Topic, Full Name, Email, `ncsau_primaryprogram`, `ncsau_LastMeaningfulEngagement`, Owner. Filter: active leads with last meaningful engagement on or before 30 days ago. Sort: `ncsau_LastMeaningfulEngagement` ascending.

### `ncsau_application` - Application 360

**Main form**

- **Application tab**
  - Record: `ncsau_ApplicationNumber`, `ncsau_ApplicationStatus`, `ncsau_ApplicationType`, `ncsau_Contact`, `ncsau_Lead`, `ncsau_Program`, `ncsau_ProgramIntake`, `ncsau_IntendedIntake`, `ncsau_ApplicationChannel`, Owner.
  - Progress and submission: `ncsau_CompletionPercent`, `ncsau_LastSectionCompleted`, `ncsau_DeclarationAccepted`, `ncsau_DeclarationAcceptedOn`, `ncsau_PrivacyConsent`, `ncsau_PrivacyConsentOn`, `ncsau_SubmittedOn`.
  - Eligibility answers: `ncsau_EligibilityAnswers` (existing text field; keep within its 1,000-character limit, A25).
- **Evidence and activity tab**
  - Subgrids: Checklist Items (`ncsau_checklistitem`, status then due date), Application Documents (`ncsau_applicationdocument`, current first and modified date descending), Academic History (`ncsau_AcademicHistory`, completion date descending), Assessments (newest first), Agent Action Logs (newest first).
  - Timeline control.

**Quick Create:** `ncsau_Contact`, `ncsau_Program`, `ncsau_ProgramIntake`, `ncsau_ApplicationType`, `ncsau_ApplicationChannel`, `ncsau_IntendedIntake`. Do not expose status or submission/declaration controls on Quick Create.

**Views**

1. **New Applications** - Columns: `ncsau_ApplicationNumber`, `ncsau_Contact`, `ncsau_Program`, `ncsau_ProgramIntake`, `ncsau_ApplicationStatus`, Created On, Owner. Filter: active applications with status Draft. Sort: Created On ascending.
2. **Incomplete and Action Required** - Columns: reference, Contact, Program, Intake, status, `ncsau_CompletionPercent`, Modified On, Owner. Filter: active applications with status Incomplete or Draft and completion below 100%. Sort: Modified On ascending.
3. **Ready for Assessment** - Columns: reference, Contact, Program, Intake, status, `ncsau_SubmittedOn`, Owner. Filter: active applications with status Ready for Assessment. Sort: `ncsau_SubmittedOn` ascending.

### `ncsau_applicationdocument` - Document Review

**Main form**

- **Review tab**
  - Application: `ncsau_Application`, `ncsau_Contact`, `ncsau_ChecklistItem`.
  - File: `ncsau_FileName`, `ncsau_DocumentFile` using the available file control, `ncsau_DocumentType`, `ncsau_ClassifiedType`, `ncsau_DocumentVersion`, `ncsau_IsCurrent`, `ncsau_PreviousVersion`, `[MOCK] Scan Status`.
  - Decision: `ncsau_DocumentStatus`, `ncsau_Issues`, `ncsau_ApplicantMessage`, `ncsau_Exception`.
  - Review: `ncsau_ReviewedBy`, `ncsau_ReviewedOn`.
- **Extracted values tab**
  - Extracted values: `ncsau_ExtractedName`, `ncsau_ExtractedDateOfBirth`, `ncsau_ExtractedDocumentNumber`, `ncsau_ExtractedExpiryDate`, `ncsau_ExtractedInstitution`, `ncsau_ExtractedQualification`, `ncsau_ExtractedResult`, `ncsau_ExtractedIssueDate`.
  - Confidence and trace: `ncsau_ClassificationConfidence`, `ncsau_OverallConfidence`, `ncsau_ExtractionJson`, `ncsau_FileHash`.
  - Place the applicant comparison fields from the related Contact/Application beside the extracted values. Use a related-record quick view if supported; do not copy applicant values into the document.

**Quick Create:** `ncsau_Application`, `ncsau_Contact`, `ncsau_ChecklistItem`, `ncsau_DocumentType`, `ncsau_FileName`, `ncsau_DocumentFile`. Processing status is assigned by F6, not by the uploader.

**Views**

1. **Manual Review Queue** - Columns: File Name, Application, Contact, Document Type, Document Status, Issues, Overall Confidence, Created On, Owner. Filter: active and status = Manual Review. Sort: Created On ascending.
2. **Correction Required** - Columns: File Name, Application, Contact, Document Type, Issues, Applicant Message, Reviewed On, Owner. Filter: active and status = Correction Required. Sort: Modified On ascending.
3. **Current Accepted Documents** - Columns: File Name, Application, Contact, Document Type, Document Version, Overall Confidence, Reviewed On. Filter: active, Is Current = Yes, status = Accepted. Sort: Modified On descending.

### `ncsau_checklistitem` - Checklist Item

**Main form**

- **Requirement tab**: Application, Document Type, Checklist Rule, Is Mandatory, Due Date, Checklist Status, existing `ncsau_Status` (read-only compatibility mirror), Requirement Type.
- **Evidence tab**: current Document, Applicant Message, subgrid of related Application Documents ordered by Document Version descending.

**Quick Create:** Application, Document Type, Checklist Rule, Is Mandatory, Due Date. Status is set by the checklist flows.

**Views**

1. **Action Required Checklist Items** - Columns: Application, Document Type, Is Mandatory, Due Date, Checklist Status, Applicant Message, Owner. Filter: status = Action Required. Sort: Due Date ascending.
2. **Missing Mandatory Items** - Columns: Application, Document Type, Due Date, Checklist Status, Owner. Filter: Is Mandatory = Yes and status = Missing. Sort: Due Date ascending.

### `ncsau_programintake` - Program Intake

**Main form**

- **Intake tab**: Program, Academic Year, Campus, Start Date, Application Close Date, Is Open, Capacity.
- **Applications tab**: subgrid of related Applications, status then Submitted On ascending.

**Quick Create:** Program, Academic Year, Campus, Start Date, Application Close Date, Is Open, Capacity.

**Views**

1. **Open Upcoming Intakes** - Columns: Program, Academic Year, Campus, Start Date, Application Close Date, Capacity. Filter: Is Open = Yes and Start Date on or after today. Sort: Start Date ascending.
2. **Closing Soon** - Columns: Program, Academic Year, Campus, Application Close Date, Is Open. Filter: Is Open = Yes and Application Close Date within the next 30 days. Sort: Application Close Date ascending.

### `contact` - Applicant Contact

**Main form**

- **Profile tab**: First Name, Last Name, Email, Mobile Phone, `ncsau_Citizenship`, `ncsau_CountryOfResidence`, Preferred Language, Owner.
- **Privacy tab**: existing consent fields where present; show related lead marketing consent and source context through the related Lead quick view. Do not infer consent from application activity.
- **Journey tab**: subgrids of Applications (Submitted On descending), Leads (Modified On descending), and Cases (Modified On descending); Timeline control.

**Quick Create:** First Name, Last Name, Email, Mobile Phone, `ncsau_Citizenship`, `ncsau_CountryOfResidence`.

**Views**

1. **Applicant Profiles** - Columns: Full Name, Email, Mobile Phone, Citizenship, Country of Residence, Owner. Filter: active contacts where Citizenship or Country of Residence is populated. Sort: Last Name ascending, First Name ascending.
2. **International Applicant Contacts** - Columns: Full Name, Email, Citizenship, Country of Residence, Modified On, Owner. Filter: active contacts where Citizenship is populated and not Australia. Sort: Last Name ascending.

### `incident` - Adviser Case 360

**Main form**

- **Handover tab**
  - Case: Title, Case Type, Case Subtype, Customer, Status, Priority, Owner, `ncsau_HandoverReason`, `ncsau_OriginatingAgent`.
  - Context: `ncsau_Application`, `ncsau_ChatSession`, `ncsau_ContextSummary`, `ncsau_OutstandingActions`, `ncsau_RecommendedNextAction`.
- **Handling tab**
  - Existing case fields: description, case notes, status reason, restricted access and approval fields. Keep restricted details and student-sensitive content within the existing case security model.
  - Timeline control; related Application quick view when linked.

**Quick Create:** Title, Customer, Case Type, Case Subtype, `ncsau_Application`, `ncsau_HandoverReason`, `ncsau_ContextSummary`. Do not add sensitive case subtypes as defaults.

**Views**

1. **Open Admissions Handovers** - Columns: Case Number, Title, Customer, Application, Handover Reason, Originating Agent, Priority, Created On, Owner. Filter: active cases and Handover Reason contains data. Sort: Priority descending, Created On ascending.
2. **My Open Admissions Cases** - Columns: Case Number, Title, Customer, Application, Handover Reason, Priority, Modified On. Filter: active, assigned to current user, open. Sort: Priority descending, Modified On ascending.

### `ncsau_AcademicHistory` - Academic History

**Main form**

- **Study record tab**: Name, Application, Contact, Institution, Qualification, Qualification Level, Country, Completion Date, Aggregate Score, Result Summary.
- **Verification tab**: Source, Source Document, Verified.

**Quick Create:** Application, Contact, Institution, Qualification, Qualification Level, Country, Completion Date, Aggregate Score, Source.

**Views**

1. **Unverified Study Records** - Columns: Name, Application, Contact, Institution, Qualification, Qualification Level, Completion Date, Source. Filter: Verified = No. Sort: Completion Date descending.
2. **Extracted Study Records** - Columns: Name, Application, Institution, Qualification, Source Document, Source, Verified, Modified On. Filter: Source = Extracted. Sort: Modified On descending.

### `ncsau_ChecklistRule` - Checklist Rule

**Main form**

- **Rule tab**: Name, Program, Program Type, Applicant Type, Document Type, Is Mandatory, Guidance.
- **Effective period tab**: Effective From, Effective To, Version.

**Quick Create:** Name, Program, Program Type, Applicant Type, Document Type, Is Mandatory, Effective From, Version.

**Views**

1. **Active Checklist Rules** - Columns: Name, Program, Program Type, Applicant Type, Document Type, Is Mandatory, Effective From, Effective To, Version. Filter: effective today and not expired. Sort: Program ascending, Document Type ascending.
2. **Mandatory Checklist Rules** - Same columns. Filter: Is Mandatory = Yes and effective today. Sort: Program ascending, Document Type ascending.

### `ncsau_EligibilityRule` - Eligibility Rule

**Main form**

- **Rule definition tab**: Name, Program, Rule Type, Description, Evidence Field, Operator, Required Value, Is Mandatory.
- **Governance tab**: Version, Effective From, Effective To, Policy Reference.

**Quick Create:** Name, Program, Rule Type, Evidence Field, Operator, Required Value, Is Mandatory, Version, Effective From.

**Views**

1. **Active Eligibility Rules** - Columns: Name, Program, Rule Type, Evidence Field, Operator, Required Value, Is Mandatory, Version, Effective From, Policy Reference. Filter: effective today and not expired. Sort: Program ascending, Rule Type ascending.
2. **Rules Requiring Evidence** - Same columns. Filter: Is Mandatory = Yes and effective today. Sort: Program ascending, Rule Type ascending.

### `ncsau_Assessment` - Assessment 360

**Main form**

- **Assessment tab**
  - Context: Name, Application, Eligibility Outcome, Evidence Summary.
  - Recommendation: AI Commentary (label visibly **AI-generated, verify before use**), Recommendation, Recommendation Confidence, Rule Set Version, Prompt Version.
  - Human decision: Assessor Decision, Final Outcome, Decision Rationale, Conditions, Decided By, Decided On. These decision fields are column-secured. The Admissions Officer column security profile is deferred: all demo users are System Administrators, who bypass column security (A28). Create the profile before any non-administrator uses the app.
- **Evidence and pathways tab**
  - Rule Results subgrid, Result then Rule.
  - Pathway Recommendations subgrid, Rank ascending.
  - Related Application quick view and Timeline control.
- Add an **Open Assessment Review** command that opens the custom page in `docs/ui/custom-pages/assessment-review.md`.

**Quick Create:** Application, Eligibility Outcome, Evidence Summary. Keep AI output and all decision fields out of Quick Create.

**Views**

1. **Ready for Officer Review** - Columns: Name, Application, Eligibility Outcome, Recommendation, Recommendation Confidence, Created On, Owner. Filter: active and Assessor Decision is blank. Sort: Created On ascending.
2. **Pathway Review** - Columns: Name, Application, Eligibility Outcome, Recommendation, Created On, Owner. Filter: active and Recommendation = Alternative Pathway with Assessor Decision blank. Sort: Created On ascending.

### `ncsau_RuleResult` - Rule Result

**Main form**

- **Result tab**: Name, Assessment, Eligibility Rule, Rule Version, Result, Evidence Value, Evidence Document, Explanation.
- Add a parent Assessment quick view. Keep this table read-only to processing users; results come from F9.

**Quick Create:** Assessment, Eligibility Rule, Rule Version, Result, Evidence Value, Evidence Document, Explanation. Restrict create/update privileges to the assessment processing role.

**Views**

1. **Failed Rules** - Columns: Name, Assessment, Eligibility Rule, Result, Evidence Value, Evidence Document, Explanation. Filter: Result = Not Met. Sort: Assessment ascending, Eligibility Rule ascending.
2. **Insufficient Evidence** - Same columns. Filter: Result = Insufficient Evidence. Sort: Assessment ascending, Eligibility Rule ascending.

### `ncsau_Pathway` - Approved Pathway

**Main form**

- **Pathway tab**: Name, Target Program, Pathway Program, Pathway Type, Addresses Rule Type, Entry Requirement Summary, Progression Outcome, Is Active.
- **Recommendations tab**: subgrid of Pathway Recommendations, Rank ascending.

**Quick Create:** Name, Target Program, Pathway Program, Pathway Type, Addresses Rule Type, Is Active.

**Views**

1. **Active Approved Pathways** - Columns: Name, Target Program, Pathway Program, Pathway Type, Addresses Rule Type, Is Active. Filter: Is Active = Yes. Sort: Target Program ascending, Pathway Program ascending.
2. **Pathways by Failed Rule** - Same columns. Filter: Is Active = Yes. Group by Addresses Rule Type; sort by Target Program ascending.

### `ncsau_PathwayRecommendation` - Pathway Recommendation

**Main form**

- **Recommendation tab**: Name, Assessment, Application, Pathway, Program Intake, Rank, Explanation (label **AI-generated, verify before use**).
- **Officer response tab**: Staff Decision, Staff Rationale, Decided By, Decided On. These are human-entered fields, not agent or flow outputs.

**Quick Create:** Assessment, Application, Pathway, Program Intake, Rank. Keep AI explanation and officer response out of Quick Create.

**Views**

1. **Pending Pathway Decisions** - Columns: Name, Application, Assessment, Pathway, Program Intake, Rank, Staff Decision, Created On. Filter: Staff Decision is blank. Sort: Rank ascending, Created On ascending.
2. **Accepted Pathways** - Columns: Name, Application, Pathway, Program Intake, Staff Decision, Staff Rationale, Decided By, Decided On. Filter: Staff Decision = Accept. Sort: Decided On descending.

### `ncsau_ScoringRule` - Intent Scoring Rule

**Main form**

- **Scoring tab**: Name, Event Type Label, Event Type, Points, Maximum Occurrences, Is Active.
- Keep the event type label and stored value aligned with the existing `ncsau_eventtype` option; do not change that existing choice.

**Quick Create:** Name, Event Type Label, Event Type, Points, Maximum Occurrences, Is Active.

**Views**

1. **Active Scoring Rules** - Columns: Name, Event Type Label, Points, Maximum Occurrences, Is Active. Filter: Is Active = Yes. Sort: Event Type Label ascending.
2. **Inactive Scoring Rules** - Same columns. Filter: Is Active = No. Sort: Event Type Label ascending.

### `ncsau_Recommendation` - Next Best Action

**Main form**

- **Recommendation tab**: Name, Lead, Contact, Recommended Action, Reasoning (label **AI-generated, verify before use**), Status.
- **Adviser response tab**: Adviser Note, Follow-up, Decided By, Decided On.
- Add a Lead quick view. Only the adviser should be able to accept, modify, or dismiss.

**Quick Create:** Lead, Contact, Recommended Action. Status and adviser response are set through the adviser action, not initial creation.

**Views**

1. **Proposed Actions** - Columns: Name, Lead, Contact, Recommended Action, Status, Created On, Owner. Filter: Status = Proposed. Sort: Created On ascending.
2. **Accepted or Modified Actions** - Columns: Name, Lead, Recommended Action, Status, Adviser Note, Follow-up, Decided By, Decided On. Filter: Status = Accepted or Modified. Sort: Decided On descending.

### `ncsau_AgentActionLog` - Agent Action Log

**Main form**

- **Trace tab**: existing primary name, Agent, Action, Contact, Lead, Application, Case, Input Summary, Outcome, Confidence, Correlation ID, Prompt Version, Created On, Owner.
- Read-only for staff. Do not imply that this table is audited; follow A24 and the existing-component register.

**Quick Create:** none. Staff do not create log rows; agents and flows write them.

**Views**

1. **Recent Application Agent Activity** - Columns: primary name, Agent, Application, Action, Outcome, Confidence, Created On, Owner. Filter: Application contains data. Sort: Created On descending.
2. **Recent Lead Agent Activity** - Columns: primary name, Agent, Lead, Action, Outcome, Confidence, Created On, Owner. Filter: Lead contains data. Sort: Created On descending.

## Maker portal click-through checklist (cut-down build order)

Agreed 06 December 2026: build each slice when the flows that fill it exist, rather than all forms at once.

**Rules for every step**
- Work inside solution `ncsau_NCSStudentJourneyPhase2v2`.
- When adding an existing table to the app or solution, do not accept "add required components" or "include all objects".
- Publish each form or view from its own designer and the app from the app designer. Never use **Publish all customizations** at solution level; it would publish the Phase Two team's drafts.
- After each slice, open the solution's **Objects** list and check that nothing unexpected was added. Log any skip in `docs/EXISTING_COMPONENTS.md` section 8.

### Day 2 slice (about 2 hours; supports the Day 2 checkpoint)
1. **App shell (20 min).** **New > App > Model-driven app**: display name **NCS Admissions Workspace**, unique name `ncsau_AdmissionsWorkspace`. Build the sitemap from [sitemap.md](./sitemap.md) (all four areas; no dashboards). Add the tables now; forms not yet built use their existing or auto-created forms until their slice.
2. **Prospect 360 (35 min).** New main form on `lead` per the spec, with the Engagement Events and Next Best Actions subgrids. Quick Create on `lead`. In the app designer, select only Prospect 360 for Lead.
3. **Lead views (15 min).** Hot Prospects and Adviser Action Required. Dormant Prospects is optional.
4. **Next Best Action (15 min).** Edit the auto-created form and views on `ncsau_Recommendation` (Proposed Actions; Accepted or Modified Actions).
5. **Intent Scoring Rule (10 min).** Edit the auto-created form and the Active Scoring Rules view on `ncsau_ScoringRule`.
6. **Engagement Events, Program Interests, Chat Sessions, Recruitment Follow-ups:** use their existing forms and views unchanged.
7. **Publish and check (15 min).** Publish the touched forms and views, then the app. Open Alex Morgan's lead: score 85, band Hot, drivers shown, nine engagement events in the subgrid.

Then run `/04-build-flows` for F1 to F3 and test the Day 2 checkpoint.

### Day 3 (with the portal and flows F4, F5, F7, F8)
8. **Program Intake (15 min).** New main form on `ncsau_programintake`; Open Upcoming Intakes view.
9. **Applicant Contact (20 min).** New main form on `contact`; Quick Create; Applicant Profiles view.

### Day 4 slice (with flows F6, F9, F10)
10. **Application 360 (35 min).** New main form and the three views. Quick Create only if the table already allows it.
11. **Checklist Item (15 min)** and **Document Review (35 min).** New main forms on the existing tables; Manual Review Queue and Correction Required views.
12. **Academic History, Assessment 360, Rule Result, Pathway Recommendation, Approved Pathway, Checklist Rule, Eligibility Rule (50 min).** Edit the auto-created forms and views on these new tables per the spec.
13. **Assessment Review custom page (45 min).** Build from [assessment-review.md](./custom-pages/assessment-review.md), including the `ncsau_/js/openAssessmentReview.js` web resource and the **Open Assessment Review** command.

### Day 5 slice (with flow F11)
14. **Adviser Case 360 (30 min).** New main form on `incident`; Quick Create; Open Admissions Handovers view.
15. **Agent Action Log (15 min).** New main form (read-only use); the two activity views. No Quick Create.

### Deferred
- Dashboards (moved to the continuation plan).
- Admissions Officer column security profile and append-only roles (A28; outstanding in the build log).

When a slice is built, confirm it is ready for `pac solution sync`. Do not sync before that confirmation.
