# Environment Check: NCS Student Journey Phase 2 v2

Date: 05 December 2026  
Environment: NCS AU Education Demo (`https://ncsaueducationdemo.crm6.dynamics.com/`)

## Scope and method

This was a read-only environment review. Dataverse was queried only with `scripts\Invoke-Dataverse.ps1` GET requests; the Dataverse MCP server was not used. PAC CLI was used to list solutions. No environment components were created, duplicated, modified, or deleted.

## Summary

| Area | Finding |
|---|---|
| `edu_courseapplication` and A3 | The table and active four-stage BPF exist, but the table lacks the application, intake, document, and consent model in the design. Do not extend it. However, an exact `ncsau_Application` table already exists, so do not create another. Recommend reusing the existing table and adding only approved new columns to the target solution. |
| Existing Phase 2 tables | `ncsau_Application`, `ncsau_ApplicationDocument`, and `ncsau_ChecklistItem` exist already. `ncsau_ProgramIntake` is a close match for the proposed `ncsau_Intake`. They are not components of the target solution; some are in `NCSStudentJourneyPhaseTwo`, which must not receive new components. |
| Target solution and publisher | PAC lists `ncsau_NCSStudentJourneyPhase2v2` separately from `NCSStudentJourneyPhaseTwo`. The target is published by `ncsau`, but its live `customizationoptionvalueprefix` is `15082`, not the documented `21248`. Resolve this discrepancy before creating choices. |
| Program catalogue | 14 programs exist. None is named Master of IT; reuse listed programs where relevant and do not assume the Master of IT demo program exists. |
| Engagement event types | Existing labels do not include several signals proposed for scoring, including download and email engagement. Align scoring rules to existing labels or obtain approval for a different signal design. |
| AI Builder | AI template and model records exist, including document-related templates and prompt-named models. The queried model metadata does not expose a type field that proves prompt usability, and capacity was not checked. Assumption A7 remains unverified. |

## 1. Existing course application and BPF (A3; HS-02, AI-01 to AI-08)

`edu_courseapplication` is a user-owned table from another publisher. Its application-specific columns include:

- Applicant (`edu_applicant`, a Customer lookup), applicant name, course (`edu_course`) and course name.
- Application date and number, graduation year, institution name, previous qualification, personal statement, and outcome.
- Standard ownership, status, process and audit columns.

Its relationships include the course lookup to `edu_coursecatalogue`, applicant references to `contact` and `account`, a process-stage reference, and an offer relationship. The table does not provide the program/intake, application status progression, checklist, document processing, declarations, or portal resumption model specified by the design.

The active BPF, **Course Application Business Process flow**, is category 4 for `edu_courseapplication`. Its stages, in order, are:

1. Draft
2. Application Submission
3. Assessment
4. Offer Outcome

The BPF captures Applicant and Course in Draft, Application Date in Application Submission, Status in Assessment, and Outcome in Offer Outcome. It is an existing process and must not be changed under the existing-component rule.

**Recommendation on A3:** Do not extend `edu_courseapplication`; its fields and lifecycle do not cover the designed application journey, and it is outside the target publisher. The original intent to have a separate `ncsau_Application` remains sound, but its creation action is now obsolete because that exact table already exists. Reuse the live `ncsau_Application` after approval, preserving its existing columns and adding only required new columns in the target solution. Do not create a duplicate or add anything to `NCSStudentJourneyPhaseTwo`.

## 2. Existing and similar table/column names

The exact and materially similar schema names found were:

| Existing table | Where found | Relevant existing schema | Difference from design and recommendation |
|---|---|---|---|
| `ncsau_Application` | `ncsau_EducationStudentEngagement` and `NCSStudentJourneyPhaseTwo`; not in target solution | ApplicationNumber, ApplicationStatus, ApplicationType, Contact, Lead, Program, ProgramIntake, IntendedIntake, LastSectionCompleted, SourceChatSession, SubmittedOn, DeclarationAccepted | Exact table-name collision. Existing status is a local choice and existing completion field is text. Preserve these columns; compare design fields and add only required new columns after approval. |
| `ncsau_ApplicationDocument` | `ncsau_EducationStudentEngagement` and `NCSStudentJourneyPhaseTwo`; not in target solution | Application, Contact, DocumentFile, FileName, DocumentVersion, Exception, ProcessingStatus (text), RequirementType | Exact table-name collision. It has a file and basic requirement/status fields, but not the designed classification, extraction, confidence, checklist and review model. Do not recreate or alter existing columns. |
| `ncsau_ChecklistItem` | `ncsau_EducationStudentEngagement` and `NCSStudentJourneyPhaseTwo`; not in target solution | Application, Document, RequirementType, Status (text) | Exact table-name collision. It lacks the designed rule, mandatory, due-date, message and current-document fields. Do not recreate or alter existing columns. |
| `ncsau_ProgramIntake` | `NCSStudentJourneyPhaseTwo`; not in target solution | Program, AcademicYear, Campus, Capacity | Similar to proposed `ncsau_Intake`, but lacks start date, application close date and open status. Recommend reusing it rather than creating a parallel intake table, with additive fields considered only after approval. |
| `new_Documents` | Live environment; associated with Case and Student Intake | Case, Student Intake, File, Title, Sensitivity Label | Similar name only; this is not the application-document table and should not replace `ncsau_ApplicationDocument`. |
| `new_StudentIntake`, `new_intakeassessment`, `new_RuleEngine` | Live environment; `new_StudentIntake` is also documented in the baseline register | Support-request intake and related assessment/rule names | Similar terms only; they are not equivalents to the application, checklist, eligibility-rule or assessment design. |

No exact design column was found for the proposed new columns on `ncsau_program`, `lead`, `contact`, or `incident`. In particular, `ncsau_program` has `ncsau_ProgramType` but no `ncsau_StudyLevel`; the proposed lead, contact and incident additions were not found. The existing `ncsau_Application` fields listed above are semantic overlaps with the new-table design and must be reconciled before schema work.

The target solution currently has no solution-component rows. The three exact application-related tables are associated with the baseline and the separate `NCSStudentJourneyPhaseTwo` solution; `ncsau_ProgramIntake` is associated with `NCSStudentJourneyPhaseTwo`. Do not add components to the latter solution.

## 3. Global choices and choice-column overlaps

The design proposes these new global choices:

`ncsau_applicationstatus`, `ncsau_applicanttype`, `ncsau_studylevel`, `ncsau_campus`, `ncsau_documenttype`, `ncsau_documentstatus`, `ncsau_checkliststatus`, `ncsau_documentissue`, `ncsau_intentband`, `ncsau_recommendationstatus`, `ncsau_ruletype`, `ncsau_ruleresult`, `ncsau_assessmentrecommendation`, `ncsau_assessordecision`, `ncsau_pathwaytype`, `ncsau_journeyagent`, and `ncsau_handoverreason`.

No global choice with those exact names was returned. Relevant local or similar choices are:

- `ncsau_Application.ncsau_ApplicationStatus` is a local choice with Draft, Submitted, Incomplete, Ready for Assessment, Withdrawn, Under Assessment, Assessed, and Pathway Review. It is not the design's global choice; do not change it.
- The global `ncsau_applicationtype` choice has Domestic, International, and Pathway (TBC). It is a close match to the proposed `ncsau_applicanttype`; reuse/map it rather than creating a duplicate if its extra value is acceptable.
- `ncsau_ProgramIntake.ncsau_Campus` is local and has NCS AU SYD, NCS AU MEL, NCS AU BNE, and NCS AU PER. It does not match the proposed Melbourne, Sydney, Online values.
- `ncsau_ApplicationDocument` and `ncsau_ChecklistItem` each have local `ncsau_RequirementType` values Curriculum Vitae, Academic transcript, English proficiency, and Other. These overlap only part of `ncsau_documenttype`.
- Existing global choices include `ncsau_programtype` and `ncsau_studypreference`, already designated for reuse in the design.

**Publisher prefix discrepancy:** the target solution's publisher is `ncsau` and its prefix is `ncsau`, but the live publisher metadata reports choice value prefix `15082`. Existing `ncsau_applicationtype`, application-status and intake choices include values in the `212480000` range. The documented project prefix is `21248`. Do not create any new global choices until the user resolves this live-versus-documented prefix mismatch.

## 4. Program catalogue (AI-07, HS-08)

The 14 current `ncsau_program` records are:

| Name | Code | Program type | School |
|---|---|---|---|
| Diploma of Cloud Technology | NCS-CLD-101 | Diploma | School of Digital Futures |
| Diploma of Applied Data | NCS-DAT-101 | Diploma | School of Digital Futures |
| Bachelor Pathway in Cyber Operations | NCS-CYB-201 | Pathway | School of Digital Futures |
| Diploma of Digital Business | NCS-BUS-101 | Diploma | School of Business and Enterprise |
| Graduate Preparation in Business Analytics | NCS-BAN-201 | Professional Development | School of Business and Enterprise |
| University Foundation Program | NCS-FND-101 | Foundation | College Foundation Centre |
| Accelerated Foundation Program | NCS-FND-201 | Foundation | College Foundation Centre |
| Academic English Bridge | NCS-ENG-101 | Academic English | Academic Language Centre |
| Professional English Communication | NCS-ENG-201 | Academic English | Academic Language Centre |
| Pre-Master's in Technology | NCS-PMT-101 | Pre-Master's | Postgraduate Pathways |
| Pre-Master's in Management | NCS-PMM-101 | Pre-Master's | Postgraduate Pathways |
| Humanities and Behavioural Sciences | NCS-LAM-101 | Foundation | School of Law and Medicine |
| Long-Term Foundation Program | NCS-FND-300 | Foundation | College Foundation Centre |
| Bachelor Pathway in Artificial Intelligence | NCS-AI-301 | Pathway | School of Digital Futures |

There is no Master of IT program record. The two Bachelor Pathway records and existing Foundation, Diploma, English and Pre-Master's programs may be reused where the approved demo scenario permits.

## 5. Engagement event values (LQ-01, LQ-03)

The existing local `ncsau_eventtype` choice on `ncsau_engagementevent` contains 22 labels:

Widget Opened, Conversation Started, Program Viewed, Program Discussed, Program Compared, Admissions Question, Entry Requirement Question, Application Intent, Lead Form Offered, Lead Form Started, Consent Presented, Consent Accepted, Lead Captured, Lead Capture Declined, Journey Started, Email Sent, Recruitment Follow-up, Lead Qualified, Page Viewed, Section Opened, Site Search, and Navigation Click.

All 869 current event rows were checked; 18 labels are in use. The unused labels are Email Sent, Recruitment Follow-up, Lead Qualified, and Site Search.

The scoring-rule examples in the design use signal labels that are not direct event types: enquiry, download, email engagement, and application started. Possible nearest existing labels are Lead Captured, Program Viewed/Page Viewed, and Application Intent, but Email Sent is not evidence of email engagement, and there is no download event type. Align the scoring rules to approved existing labels or revise the signal design before seeding rules. Do not change the existing event choice.

## 6. AI Builder prompt check (FR-DOC-003, FR-DOC-004; assumption A7)

The `msdyn_aitemplate` table returned 64 templates, including DocumentScanning, IdentityDocument, TextRecognition, GptPowerPrompt and GptPromptEngineering. The `msdyn_aimodel` table returned 160 model records, 54 of whose names contain “Prompt”.

The inspected `msdyn_aimodel` metadata has no model-type column, so prompt-named records alone do not prove that a suitable document-input prompt is configured, published and usable for this demo. AI Builder or Copilot capacity was not checked. Treat AI Builder availability and capacity as unverified until a maker-portal test confirms the required document prompt can run.

## 7. PAC solution verification

`pac auth list` showed the `ncsdemo` profile connected to NCS AU Education Demo. `pac solution list --environment https://ncsaueducationdemo.crm6.dynamics.com/` returned:

| Unique name | Display name | Version |
|---|---|---|
| `ncsau_EducationStudentEngagement` | NCS Education Student Engagement | 1.0.0.1 |
| `ncsau_NCSStudentJourneyPhase2v2` | NCS Student Journey Phase 2 v2 | 1.0.0.0 |
| `NCSStudentJourneyPhaseTwo` | NCS Student Journey Phase Two | 1.0.0.1 |

These are separate solutions. The target's publisher association was also read through the GET-only script and resolves to publisher `ncsau`; its live choice value prefix is `15082`, as noted above.
The live baseline version is 1.0.0.1, while the baseline export documented in `docs/EXISTING_COMPONENTS.md` is 1.0.0.0. Treat the export as the documented source snapshot and account for this version drift before relying on it as the complete live inventory.

## 8. Recommended design updates for approval

1. Keep the decision not to extend `edu_courseapplication`, but revise A3 and the data model to reuse the existing `ncsau_Application` table. Do not create another table with that name.
2. Reconcile the existing `ncsau_ApplicationDocument`, `ncsau_ChecklistItem`, and `ncsau_ProgramIntake` schemas with the design. Prefer additive new columns on these existing tables over duplicate tables; do not modify existing columns.
3. Resolve the publisher option-value prefix conflict (`15082` live versus `21248` documented) before creating any new global choices.
4. Reuse `ncsau_applicationtype` for Applicant Type if the existing third value can be safely handled; reconcile the application status, campus and document-type overlaps without altering existing choices.
5. Map scoring rules to existing engagement event labels or approve a revised event design; do not assume that download or email engagement events exist.
6. Confirm a usable document-input AI Builder prompt and available capacity before relying on FR-DOC-003 and FR-DOC-004.

No design files or environment components were changed in this check. Await approval of the recommendations before schema or environment work.
