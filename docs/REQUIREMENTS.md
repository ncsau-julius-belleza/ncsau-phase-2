# MVP Requirements and Demo Scope

Prepared 5 December 2026 from the six source files. Precedence where sources conflict: Minimum viable requirements (MVR), then Future Student Demo Build Backlog (Backlog), then Student application and enrolment requirements (FR register), then the presentations.

Demo scope values: **In** (built and shown), **In (light)** (built in simplified form), **Mocked** (simulated and labelled `[MOCK]`), **Out** (in the continuation plan).

## 1. Hero scenario (MVR, pages 1 to 3)

The demo follows one persona, Alex, end to end. Each stage maps to the agent numbering in *Solution Architecture - Connected Agents.pptx*, slide 2.

| ID | Stage | Requirement | Agent | Demo scope | Acceptance criteria |
|---|---|---|---|---|---|
| HS-01 | Recruitment | Alex submits an enquiry; prospect created or matched; interaction history analysed; intent score produced; application recommended | 1 Lead Qualification | In | Lead exists with Intent Score 0 to 100, band, and score drivers; Next Best Action shown and accepted by adviser |
| HS-02 | Application | "I'd like to apply for the July intake": authenticate, create application, carry course and intake, create checklist, pre-populate known data | 2 Application Intake | In | Application created once per contact, program and intake; checklist generated; personal details pre-filled from Contact |
| HS-03 | Application | Alex leaves halfway; "Continue my application" retrieves the same application | 2 Application Intake | In | Same Application ID returned; portal opens at last incomplete step |
| HS-04 | Documents | Transcript extracted (institution, qualification, results), high confidence, accepted | 7 Document Quality | In | Document status Accepted; extracted values visible with confidence |
| HS-05 | Documents | Identity document mismatch detected; correction requested; Alex replaces it; validation succeeds | 7 Document Quality | In | First passport version status Correction Required with reason; replacement Accepted; checklist item Complete |
| HS-06 | Submission | Verify checklist, declaration, consent; submit once; reference APP-000123 | 2 Application Intake | In | Status Submitted; reference in APP-nnnnnn format; repeat submit does not duplicate |
| HS-07 | Assessment | Collect application, evidence, admission rules, equivalency; one criterion not met; no rejection | 3 Admissions Assessment | In | Assessment with rule results; failed rule shown with evidence; recommendation is not Decline |
| HS-08 | Alternative pathway | Detect unmet criterion, find approved alternative, check intake, explain fit, send to officer; officer accepts and records rationale | 8 Alternative Pathway | In | Pathway Recommendation with explanation and open intake; officer decision and rationale recorded |
| HS-09 | Human support | Complex question outside confidence creates Case, routes to adviser with application, transcript, assessment and conversation | 5 Adviser Handover | In | Case created with handover context columns populated; Alex does not repeat information |
| HS-10 | Student success | Declining LMS and attendance data generates explained risk alert and intervention recommendation | 4 Student Success | Out (stretch) | Deferred unless Day 5 has capacity; see BUILD_PLAN.md |
| HS-11 | Effectiveness | Record intervention and outcomes; Power BI displays outcome measurement | 9 Intervention Effectiveness | Out (stretch) | As above |
| HS-12 | Demo data | 3 courses x 2 intakes x 3 document types x 3 applicant scenarios | All | In | Demo data script loads this set |

## 2. Workstream requirements (MVR tables)

### Lead Qualification and Conversion (Agent 1)
| ID | Requirement | Demo scope |
|---|---|---|
| LQ-01 | Create or match prospect; capture course and intake interest; record engagement signals | In (reuses Lead, Program Interest, Engagement Event and existing lead flow) |
| LQ-02 | Check consent and preferences before proactive contact | In |
| LQ-03 | Configurable scoring rules; Intent Score and Hot, Warm, Cold band; retain score drivers | In (Scoring Rule table; Backlog Business Rules sheet rows 1 and 2) |
| LQ-04 | Copilot recommends Next Best Action; adviser Accept, Modify, Dismiss; outcome captured | In |
| LQ-05 | Prospect 360 form; views Hot Prospects, Warm Prospects, Adviser Action Required, Dormant Prospects | In |
| LQ-06 | Hand-off: qualified to Agent 2, dormant to Agent 6, complex to Agent 5 | In for 2 and 5; Agent 6 Out |
| LQ-07 | Power BI funnel Prospect to Qualified to Application Started | In (light) as model-driven chart |

### Application Intake and Status (Agent 2)
| ID | Requirement | Demo scope |
|---|---|---|
| AI-01 | Power Pages Start, Save, Resume, Review, Submit | In |
| AI-02 | Form sections: Personal Details, Course and Intake, Education, Qualifications, Employment (where applicable), Documents, Declaration, Review | In (Employment omitted for the hero scenario) |
| AI-03 | Dynamic checklist showing Complete, Missing, Action Required | In |
| AI-04 | Status model Draft, In Progress, Action Required, Ready to Submit, Submitted, Under Assessment | In |
| AI-05 | On upload pass Document and Application ID to Agent 7; receive status, confidence, correction | In |
| AI-06 | Agent supports Start Application, Continue Application, What's Missing, Application Status, How do I complete this, Submit Application | In |
| AI-07 | Course and Intake are shared reference tables | In (`ncsau_program` reused, new `ncsau_intake`) |
| AI-08 | Idempotent operations so retries cannot duplicate applications | In (alternate key) |
| AI-09 | Reporting: started, submitted, completion %, abandonment %, missing document % | In (light) |

### Admissions Assessment and Pathway (Agents 3 and 8)
| ID | Requirement | Demo scope |
|---|---|---|
| AS-01 | Assessment 360: applicant, course, documents, evidence, rules, result, exceptions, recommendation | In |
| AS-02 | Rules with version and effective dates: entry, academic, English, prerequisite | In (Eligibility Rule table) |
| AS-03 | Flows: trigger assessment, consolidate evidence, execute rules, create recommendation, route failed eligibility to Agent 8 | In |
| AS-04 | Officer Accept, Modify, Reject with rationale; rule versions and overrides retained | In |
| AS-05 | Pathways: Foundation, Bridging, Packaged, Alternative course; ranked and explained; staff review before communication | In |

### Adviser Handover and Case Orchestration (Agent 5)
| ID | Requirement | Demo scope |
|---|---|---|
| HO-01 | Determine handover reason; capture context; summarise conversation | In |
| HO-02 | Create or update Case; route by course, campus, language, priority | In (light): queue by reason; unified routing deferred |
| HO-03 | Adviser Case 360 form | In |
| HO-04 | SLA escalation and outcome returned to originating journey | Out |

### Dormant Lead Re-engagement (Agent 6)
| ID | Requirement | Demo scope |
|---|---|---|
| RE-01 | 30-day dormancy, consent check, personalised outreach, track response | Out (Dormant Prospects view only) |

### Orchestration (Backlog, Demo Build Backlog sheet row 5; Agents sheet row 12)
| ID | Requirement | Demo scope |
|---|---|---|
| OR-01 | Orchestration agent is the front door; holds Lead ID, Application ID, journey state; guided journey options; routes to specialist agents | In |

## 3. Functional requirements register (FR register, sheet "Application & Enrolment FR")

The register states 60 requirements; 59 rows carry an ID.

| ID | Requirement (summary) | Priority | Source wave | Agent | Demo scope | How it is demonstrated |
|---|---|---|---|---|---|---|
| FR-APP-001 | Allow a student to start an application from a grounded course conversation without re-entering known course, intake and enquiry context. | Must | MVP | Application Intake & Status | In | Agent 2 creates application from chat context; carries program and intake |
| FR-APP-002 | Support secure sign-in or passwordless verification before an application containing personal data is created or resumed. | Must | MVP |  | In | Power Pages sign-in (existing site identity provider); agent requires authenticated user |
| FR-APP-003 | Display program, intake, campus, attendance mode and key eligibility information from approved sources before application confirmation. | Must | MVP | Application Intake & Status | In | Program and Intake tables; closed intakes filtered out |
| FR-APP-004 | Ask only the minimum eligibility questions needed to identify likely entry pathways and application requirements. | Must | MVP | Lead Qualification & Conversion | In (light) | Three eligibility questions in agent topic; answers saved to Application |
| FR-APP-005 | Generate a personalised application checklist based on program, applicant type, residency, prior study and intake. | Must | MVP | Application Intake & Status | In | Checklist rules by program and applicant type |
| FR-APP-006 | Save progress automatically and allow the student to resume on another supported device. | Must | MVP | Application Intake & Status | In | Multistep form saves per step; Last Completed Section column; resume from agent and portal |
| FR-APP-007 | Validate required fields, formats and cross-field consistency as the student completes each section. | Must | MVP | Application Intake & Status | In | Form validation and business rules |
| FR-APP-008 | Answer application questions using approved program, admissions and policy content, and hand off unresolved questions with conversation context. | Must | MVP | Application Intake & Status | In | Agent grounded on Power Pages site and Program table; handover to Agent 5 |
| FR-APP-009 | Present a final review of entered data, declarations, consent and required documents before submission. | Must | MVP | Application Intake & Status | In | Review step, declaration and consent, autonumber reference APP-000123 |
| FR-APP-010 | Confirm successful submission through the chosen permitted channel and show next steps, expected timeframes and outstanding actions. | Must | MVP | Application Intake & Status | In | Email confirmation via Outlook connector (Journeys mocked) |
| FR-DOC-001 | Allow documents to be uploaded against a specific checklist item using approved file types and size limits. | Must | MVP | Application Document Quality | In | File column per document linked to checklist item; type and size limits |
| FR-DOC-002 | Scan every uploaded file for malware before it is available to staff or agents. | Must | MVP | Application Document Quality | Mocked | [MOCK] scan status set to Clean by flow; real scanning in continuation plan |
| FR-DOC-003 | Classify uploaded documents and map them to the relevant application requirement. | Must | MVP | Application Document Quality | In | AI Builder prompt classifies document with confidence |
| FR-DOC-004 | Extract approved data fields from supported documents and present them for human verification. | Should | MVP | Application Document Quality | In | AI Builder prompt extracts fields; staff confirm below threshold |
| FR-DOC-005 | Check document completeness, readability, expiry and basic consistency against application data. | Must | MVP | Application Document Quality | In | Name, date of birth and expiry checks against application |
| FR-DOC-006 | Detect duplicate uploads and retain a clear version history without deleting prior evidence. | Should | MVP | Application Document Quality | In (light) | File hash duplicate flag and version chain |
| FR-DOC-007 | Request a replacement or missing document using a reason-specific message and secure upload link. | Must | MVP | Application Document Quality | In | Correction message on portal and email; item closes when replacement accepted |
| FR-ASM-001 | Create a work queue showing new, incomplete, exception and ready-for-assessment applications. | Must | MVP | Adviser Handover & Case Orchestration | In | Model-driven views: New, Incomplete, Exception, Ready for Assessment |
| FR-ASM-002 | Route applications by program, intake, applicant type, workload and agreed exception rules. | Must | MVP | Adviser Handover & Case Orchestration | Mocked | Simple assignment rule by program; full routing deferred |
| FR-ASM-003 | Generate a concise application summary covering applicant profile, program choice, documents, eligibility responses, exceptions and prior interactions. | Must | MVP | Application Intake & Status | In | AI summary on Assessment, facts and commentary separated |
| FR-ASM-004 | Recommend the next processing action from approved rules without making an autonomous admissions decision. | Must | MVP | Admissions Assessment & Pathway | In | Rule results plus recommendation; officer confirms |
| FR-ASM-005 | Record assessment outcomes, reasons, conditions and required follow-up in a structured form. | Must | MVP | Admissions Assessment & Pathway | In | Assessor decision, rationale, conditions |
| FR-ASM-006 | Start, pause and stop SLA timers based on defined application events and responsibility. | Should | MVP | Adviser Handover & Case Orchestration | Out | SLA timers deferred |
| FR-ASM-007 | Escalate applications approaching or exceeding SLA to the correct queue or manager. | Should | MVP | Adviser Handover & Case Orchestration | Out | SLA escalation deferred |
| FR-ASM-008 | Support bulk assignment and approved bulk status actions for homogeneous application cohorts. | Could | Phase 2 | Adviser Handover & Case Orchestration | Out | Phase 2 in source |
| FR-ASM-009 | Provide a current application status and outstanding-action view without exposing internal notes or decision logic. | Must | MVP | Application Intake & Status | In | My Applications and status page, no internal notes |
| FR-OFF-001 | Initiate offer preparation only from an approved admissions outcome and current applicant data. | Must | MVP | Admissions Assessment & Pathway | Out | Offer stage not in MVR hero scenario |
| FR-OFF-002 | Route offers requiring approval to the authorised role and prevent release until approval is recorded. | Must | MVP | Admissions Assessment & Pathway | Out | As above |
| FR-OFF-003 | Present the offer, conditions, fees, key dates and next actions in a secure applicant experience. | Must | MVP | Admissions Assessment & Pathway | Out | Existing Accept Your Offer page shown as context only |
| FR-OFF-004 | Trigger proactive reminders based on offer status, expiry date, unmet conditions and permitted channel preferences. | Must | MVP | Lead Qualification & Conversion | Out | As above |
| FR-OFF-005 | Allow an applicant to accept, decline or request an approved deferral and capture the effective timestamp and reason where applicable. | Must | MVP | Admissions Assessment & Pathway | Out | As above |
| FR-OFF-006 | Show outstanding offer conditions and allow evidence submission against each condition. | Must | MVP | Admissions Assessment & Pathway | Out | As above |
| FR-OFF-007 | Generate a personalised enrolment checklist after an accepted offer, including identity, declarations, payment and orientation actions as applicable. | Must | MVP | Student Success & Retention | Out | As above |
| FR-OFF-008 | Create or update the student record only after required acceptance and enrolment gates are met. | Must | MVP |  | Out | Student system integration deferred |
| FR-OFF-009 | Confirm successful enrolment and provide approved next steps, key dates and support contacts. | Must | MVP | Student Success & Retention | Out | As above |
| FR-OPS-001 | Show a joined applicant timeline of conversations, applications, documents, communications, tasks, status changes and decisions. | Must | MVP | Student Journey Orchestration Agent | In (light) | Timeline on Application 360 using activities, notes and agent action log |
| FR-OPS-002 | Assign an owner, queue, due date and next action to every active recruitment or admissions case. | Must | MVP | Adviser Handover & Case Orchestration | In (light) | Owner and next action on Application and Case |
| FR-OPS-003 | Suggest the next best action using application status, outstanding items, deadlines and prior contact, subject to adviser confirmation. | Should | MVP | Adviser Handover & Case Orchestration | In | Agent 1 Next Best Action with Accept, Modify, Dismiss |
| FR-OPS-004 | Draft personalised communications from approved templates and record the final sent content and channel. | Should | MVP | Adviser Handover & Case Orchestration | Out | Template drafting deferred |
| FR-OPS-005 | Create a structured internal task or escalation with applicant context while excluding information the recipient is not authorised to view. | Should | MVP | Adviser Handover & Case Orchestration | Out | Deferred |
| FR-OPS-006 | View workload, ageing, SLA risk, exception reasons and unassigned work by team and intake. | Must | MVP | Adviser Handover & Case Orchestration | In (light) | Model-driven dashboard of queues; Power BI deferred |
| FR-INT-001 | Use Dataverse as the shared operational layer for consented identity, engagement context, ownership and journey events, while authoritative application decisions remain in the application system. | Must | MVP | Student Journey Orchestration Agent | In | Dataverse is the operational layer; application platform mocked by Dataverse |
| FR-INT-002 | Match new interactions and applications to an existing profile using approved deterministic rules and flag ambiguous matches for review. | Must | MVP |  | In (light) | Existing lead flow matches contact by email; ambiguous match flagged |
| FR-INT-003 | Publish and consume application, document, offer, consent and enrolment status events using a defined schema. | Must | MVP |  | Out | Event platform deferred; Dataverse triggers used instead |
| FR-INT-004 | Record adviser-contact requests separately from marketing consent and enforce channel- and destination-specific preferences. | Must | MVP |  | In | Marketing consent separate from adviser-contact request on Lead |
| FR-INT-005 | Retry transient integration failures without creating duplicate records or repeated communications. | Must | MVP |  | In (light) | Idempotent create via alternate key; flow Try/Catch |
| FR-INT-006 | Reconcile application, Dataverse, journey and student-system statuses and surface mismatches. | Should | MVP | Student Journey Orchestration Agent | Out | Reconciliation deferred |
| FR-INT-007 | Send only the approved non-personal event schema to web analytics. | Must | MVP |  | Out | GA4 not in demo |
| FR-CTL-001 | Generate factual program, policy, application and enrolment answers only from approved retrievable content and include source links. | Must | MVP |  | In | Agent knowledge limited to approved sources, model knowledge off |
| FR-CTL-002 | Prevent agents from issuing final admissions decisions, offers, waivers or enrolment confirmations without the corresponding authorised system event or human approval. | Must | MVP |  | In | No agent action can set a decision; officer-only fields and roles |
| FR-CTL-003 | Detect and block or safely redirect unnecessary sensitive data such as payment card or passport details entered into conversation channels. | Must | MVP |  | In (light) | Agent instruction and topic redirect passport details to secure upload |
| FR-CTL-004 | Restrict applicant records, documents, decisions and analytics by role, team and legitimate purpose. | Must | MVP |  | In (light) | Applicant web role with Contact-scoped table permissions; two staff roles |
| FR-CTL-005 | Maintain an immutable audit history of agent recommendations, human approvals, status changes, communications, consent and data corrections. | Must | MVP |  | In | Dataverse auditing plus Agent Action Log table |
| FR-CTL-006 | Run curated functional, grounding, privacy and safety tests before release and at agreed intervals. | Must | MVP |  | In (light) | Copilot Studio test set of 10 utterances per agent |
| FR-ANA-001 | Report progression from application started through submitted, complete, assessed, offered, accepted and enrolled. | Must | MVP | Application Intake & Status | In (light) | Funnel chart on dashboard |
| FR-ANA-002 | Report median and percentile processing times, queue age, SLA attainment and time waiting on applicant versus university. | Must | MVP | Adviser Handover & Case Orchestration | Out | Deferred |
| FR-ANA-003 | Report missing, rejected and replacement document volumes by type and reason. | Should | MVP | Application Document Quality | In (light) | Chart of document exceptions by reason |
| FR-ANA-004 | Report offer issue, view, follow-up, acceptance, decline, deferral and expiry outcomes. | Must | MVP | Admissions Assessment & Pathway | Out | Offer stage out |
| FR-ANA-005 | Report groundedness, retrieval quality, escalation rate, human override and processing exception rate by agent capability. | Should | Phase 2 |  | Out | Phase 2 in source |

## 4. Out of scope for this demo
- Backlog sheet "DemoBuildBacklog" rows 14 to 44 (Case Management solution: environment build, Customer Service first-party agents, FOI, ministerial correspondence, grants, licences, complaints). These describe a public sector case management demo, not the student journey.
- Backlog row 2 (CodeApp recruitment dashboard from UNSWC code): code not provided.
- Backlog row 4 (Knowledge and Eligibility Agent with Azure AI Search): replaced for the demo by Copilot Studio knowledge over the Power Pages site and the Program table. Azure AI Search is in the continuation plan.
- Backlog rows 6 and 7 (Approver and Enrolment agents) and FR-OFF-*: offer and enrolment stages are not in the MVR hero scenario.

## 5. Conflicts and resolutions
| # | Conflict | Sources | Resolution |
|---|---|---|---|
| C1 | Alex is an international applicant for a Master of IT, but the sample documents are a Year 12 VCE record (no bachelor's degree) with a New Zealand passport | MVR page 1; Sample documents.zip | Keep the MVR persona and use the sample documents as they are. Alex wants a Master of IT and applies for Pre-Master's in Technology (NCS College's route into a Master of IT, see C9), fails the "bachelor's degree" rule, and Agent 8 recommends Bachelor Pathway in Artificial Intelligence (ranked first) or Diploma of Cloud Technology for the July 2027 intake. This produces the MVR Stage 5 to 6 story with real files. |
| C2 | Agent numbering differs in the lower half of the MVR document (Document Quality as Agent 3, Assessment as Agent 4, Pathway as Agent 5, Handover as Agent 6) | MVR "Stage explanation"; Architecture slide 2; Backlog "Agent handover" sheet | Use the architecture and Backlog numbering (1 to 9) throughout. |
| C3 | Status models differ: MVR (Draft, In Progress, Action Required, Ready to Submit, Submitted, Under Assessment) and Backlog Process details (Started, Submitted, Incomplete or Documents Required, Complete) | MVR; Backlog "Process details" | MVR model used, extended with Assessed, Pathway Recommended, Withdrawn for later stages. |
| C4 | Knowledge grounding via Azure AI Search | FR-APP-003, FR-CTL-001; Backlog row 4 | Copilot Studio knowledge sources for the demo; Azure AI Search deferred. |
| C5 | Communications through Customer Insights - Journeys | FR-APP-010, FR-DOC-007 | Outlook connector email for the demo; Journeys deferred. |
| C6 | Application platform as system of record | FR-INT-001; FR register key assumption | Dataverse acts as the application platform for the demo. |
| C8 | MVR status model (Draft, In Progress, Action Required, Ready to Submit, Submitted, Under Assessment) versus the existing local `ncsau_ApplicationStatus` (Draft, Submitted, Incomplete, Ready for Assessment, Withdrawn, Under Assessment, Assessed, Pathway Review) | MVR; live environment | Existing choice used unchanged (skip-existing rule); MVR states mapped as in DESIGN.md section 3.2. Ready to Submit is shown from completion % |
| C9 | MVR course is Master of IT; no such program exists and `ncsau_ProgramType` has no Master value | MVR; live environment | Use existing Pre-Master's in Technology as the target course |
| C10 | Backlog scoring example uses enquiry, event attendance, download, email engagement signals; live event types differ | Backlog Business Rules; live environment | Score only existing event types (DESIGN.md section 9) |
| C7 | Identity mismatch scenario requires a second passport file; only one passport sample exists | MVR Stage 3; Sample documents.zip | Demo data script creates a variant passport with a mismatched date of birth for the first upload; the supplied passport is the valid replacement. |
