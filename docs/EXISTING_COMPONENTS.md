# Existing Components Register

Default rules:
- **Dataverse, flows, apps:** any component listed here, or found in the live environment during the build, is **skipped**. It is not recreated or modified. Differences from requirements are recorded in section 8.
- **Power Pages and Copilot Studio:** if an existing component needs to change, it is **duplicated** with the suffix `_phase2` and only the duplicate is changed. Duplicates are recorded in section 9.
- The existing solution `NCS Student Journey Phase Two` is unrelated to the target solution `NCS Student Journey Phase 2 v2` and is not touched.

Baseline source: unmanaged export `ncsau_EducationStudentEngagement` v1.0.0.0, analysed 5 December 2026. The live baseline is v1.0.0.1 and additionally contains `ncsau_application`, `ncsau_applicationdocument`, and `ncsau_checklistitem` (see `ENVIRONMENT_CHECK.md`). The separate solution `NCSStudentJourneyPhaseTwo` contains those tables and `ncsau_programintake`. Column-level detail is in `docs/baseline/columns.md`.

## 1. Dataverse tables

### Custom tables (baseline solution)
| Table | Purpose (inferred) | Custom columns |
|---|---|---|
| `ncsau_program` | Program catalogue (code, type, school, study mode, next intake, image, URL, AI search key) | 12 |
| `ncsau_programinterest` | Prospect interest in a program (AI confidence, interest level, source) | 12 |
| `ncsau_chatsession` | AI chat session tracking (consent, sentiment, outcome, UTM, topics) | 24 |
| `ncsau_engagementevent` | Web and campaign engagement events | 13 |
| `ncsau_recruitmentfollowup` | Adviser follow-up tasks on leads | 11 |
| `new_enquiry` | Simple enquiry capture | 6 |
| `new_studentintake` | Student request intake (type, subtype, assessment, convert to case) | 18 |

### Standard tables extended
| Table | Custom columns | Notes |
|---|---|---|
| `lead` | 19 | Consent, engagement stage, primary program, persona, UTM, AI summary, follow-up |
| `incident` (Case) | 12 | Case type and subtype, approval, restricted access, evidence uploaded, link to student intake |
| `contact`, `systemuser` | 0 | Included without subcomponents |

### In the environment but outside the baseline solution (verify before designing)
| Component | Evidence | Action |
|---|---|---|
| `edu_courseapplication` (Course Application) | Referenced by app `ncsau_StudentEngagement`; listed as a missing dependency | **Describe in the live environment first.** If it covers the application record, extend it rather than create a new application table. |
| `edu_courseapplicationbusinessprocessflow` | Referenced by app `ncsau_StudentEngagement` | Check stages before designing the application lifecycle. |
| Dynamics 365 Customer Service, Field Service, Omnichannel, Sales Copilot, Event Management | Missing dependencies list | Present in the environment. Do not modify their components. |

## 2. Global choices
| Choice | Values |
|---|---|
| `ncsau_engagementstage` | Browsing, Exploring, Considering, Ready, Captured |
| `ncsau_leadcapturemethod` | AI Chat, Website Form, Recruitment Adviser, Campaign, Import |
| `ncsau_programtype` | Foundation, Diploma, Pathway, Academic English, Pre-Master's, Professional Development |
| `ncsau_prospectpersona` | School Completer, Early-Career Explorer, Career Transitioner, Professional Upskiller, International Prospect, Parent / Supporter, Unknown |
| `ncsau_recruitmentpriority` | Low, Normal, High |
| `ncsau_school` | Digital Futures, Business and Enterprise, College Foundation Centre, Academic Language Centre, Postgraduate Pathways, Law and Medicine |
| `ncsau_studypreference` | On-campus, Online, Blended, Undecided |
| `new_casetype`, `new_casesubtype` | Student case categories (10 types, 25 subtypes) |

Note: existing choices use the 100000000 and 212480000 value ranges. The `ncsau` publisher's live option value prefix is now 15082, so new choice values start at 150820000 (assumption A16).

## 3. Relationships (custom)
- `lead` to `ncsau_program` (primary program)
- `ncsau_chatsession` to `contact`, `lead`, `ncsau_program` (initial and final interest)
- `ncsau_engagementevent` to `ncsau_chatsession`, `contact`, `lead`, `ncsau_program`
- `ncsau_programinterest` to `contact`, `lead`, `ncsau_program`
- `ncsau_recruitmentfollowup` to `lead`, `ncsau_program`, `systemuser` (adviser)
- `incident` to `new_studentintake` and `systemuser` (approved by, last accessed by); `new_studentintake` to `incident`, `contact`
- `ncsau_program` to `systemuser` (N:N)

## 4. Processes
| Name | Type | Trigger and behaviour |
|---|---|---|
| NCS College - When a Lead is Created | Cloud flow | Lead create: finds or links an existing contact, sets recruitment priority |
| NCS College - Create Requirement Follow-up when the Lead is ready | Cloud flow | Lead update where engagement stage = Ready or follow-up required = true: creates a recruitment follow-up |
| Set Chat Session Name, Set Program Interest Name, Set Recruitment Follow-up Name | Classic real-time workflows | Populate primary name columns |
| Hide Contact details, New business rule | Business rules | Form logic |

## 5. Connection references
Reuse, do not duplicate:
- Dataverse: `ncsau_sharedcommondataserviceforapps_ceef5` (preferred), `new_sharedcommondataserviceforapps_34392`
- Copilot Studio: `ncsau_sharedmicrosoftcopilotstudio_e5a34`
- Agent node: `new_sharedagentnode_*` (3)
- Microsoft Forms: `new_sharedmicrosoftforms_*` (2)
- SharePoint: `new_sharedsharepointonline_*` (2)

No environment variables exist in the baseline. New configuration values (for example the site URL, adviser queue, document size limit) are created as environment variables in the new solution.

## 6. Apps and UI
| Component | Notes |
|---|---|
| Model-driven app `ncsau_StudentEngagement` | Program interest, chat session, engagement event, program, recruitment follow-up, `edu_courseapplication` |
| Model-driven app `ncsau_NCSEducationRecruitmentHub` | As above plus lead |
| Web resource `new_studentintakejs` | Form script for student intake |
| Power Pages site `NCS College` | Enhanced data model. Existing pages include Home, Program Finder, How to Apply, Entry Requirements, Key Dates, **Accept Your Offer**, Student Intake, Enquiry or Request, My Requests, My Cases, Case View, Profile, Faculty Dashboard, FAQ. New pages are added to this site, not a new site. |

## 7. Agents and AI
| Component | Notes |
|---|---|
| Copilot Studio agent `ncsau_SAMPLEStudentJourneyExperienceAgent` (Student Journey Experience Agent) | Connectable, generative orchestration, file analysis and semantic search on, model knowledge off. **Instructions are empty.** Only system topics plus one "Untitled" topic. |
| MCP server `ncsau_StudentEngagement_MCPServer` | Agent 365 MCP server for the Student Engagement app |
| Dataverse table search (2) | Configured knowledge over Dataverse tables |
| UX agent project | Generated app design project files |

## 8. Skipped during build
Append one row per skipped item.

| Date | Component type | Schema name | Found in | Difference from requirement | Decision |
|---|---|---|---|---|---|
| 05 December 2026 | Dataverse table | `ncsau_Application` | Live environment; `ncsau_EducationStudentEngagement` and `NCSStudentJourneyPhaseTwo`; not in target solution | Existing ApplicationNumber, local ApplicationStatus, ApplicationType, ProgramIntake, IntendedIntake and text LastSectionCompleted differ from parts of the design | Reuse. Design v0.2 adds new columns only (DESIGN.md 3.2); existing local status mapped (C8) |
| 05 December 2026 | Dataverse table | `ncsau_ApplicationDocument` | Live environment; `ncsau_EducationStudentEngagement` and `NCSStudentJourneyPhaseTwo`; not in target solution | Existing file, requirement type, processing status and version fields are narrower/different from the designed classification and extraction model | Reuse. Design v0.2 adds new columns only (DESIGN.md 3.2) |
| 05 December 2026 | Dataverse table | `ncsau_ChecklistItem` | Live environment; `ncsau_EducationStudentEngagement` and `NCSStudentJourneyPhaseTwo`; not in target solution | Existing document, requirement type and text status fields do not cover all designed rule, mandatory, due-date and message fields | Reuse. Design v0.2 adds new columns only (DESIGN.md 3.2) |
| 05 December 2026 | Dataverse table (similar schema) | `ncsau_ProgramIntake` | Live environment; `NCSStudentJourneyPhaseTwo`; not in target solution | Existing Program, AcademicYear, Campus and Capacity do not include StartDate, ApplicationCloseDate or IsOpen | Reuse in place of `ncsau_Intake`. Design v0.2 adds StartDate, ApplicationCloseDate, IsOpen |
| 05 December 2026 | Dataverse table | `lead` | Live environment | Existing lead is extended with the new section 3.2 columns | Reuse; do not modify existing components |
| 05 December 2026 | Dataverse table | `contact` | Live environment | Existing contact is extended with the new section 3.2 columns | Reuse; do not modify existing components |
| 05 December 2026 | Dataverse table | `incident` | Live environment | Existing case is extended with the new section 3.2 columns | Reuse; do not modify existing components |
| 05 December 2026 | Dataverse table | `ncsau_AgentActionLog` | Live environment | User-owned, auditing disabled, primary name `ncsau_AgentActionLogName`; original design specifies organisation ownership, auditing and `ncsau_Name` | Reuse unchanged; user accepted differences on 05 December 2026. Add only new columns |
| 05 December 2026 | Dataverse column | `ncsau_application.ncsau_EligibilityAnswers` | Live environment | Existing single-line text, maximum 1,000 characters; original design specifies multiline JSON | Reuse unchanged; user accepted limit on 05 December 2026 |
| 05 December 2026 | Dataverse column | `ncsau_agentactionlog.ncsau_Action` | Live environment | Existing single-line text, maximum 4,000 characters; provisional schema default is 200 | Skip and preserve. Existing field is longer than the provisional default |
| 06 December 2026 | Main form | `lead` / `Prospect 360` | Live environment; `ncsau_NCSStudentJourneyPhase2v2` | Existing form lacks the specified score, journey and consent fields and engagement subgrids | Skip and preserve under the existing-name rule; a compliant Prospect 360 remains outstanding |

## 9. Duplicated components (`_phase2`)
Append one row per duplicate.

| Date | Component type | Original name | Duplicate name | Reason for change |
|---|---|---|---|---|
| | | | | |
