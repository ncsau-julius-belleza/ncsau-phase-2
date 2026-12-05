**Minimum viable end-to-end use case (Hero scenario)**

**Persona**

**Alex**, prospective international student interested in a Master of Information Technology.

**Stage 1: Recruitment**

Alex submits an enquiry.

**Agent 1** → creates/identifies prospect
→ analyses interaction history
→ produces intent score
→ recommends application.

**Stage 2: Application**

Alex says:

"I'd like to apply for the July intake."

**Agent 2** → authenticates Alex
→ creates application
→ carries forward course/intake
→ creates checklist
→ pre-populates known information.

Alex leaves halfway through.

Later:

"Continue my application."

Agent retrieves the same application.

**Stage 3: Documents**

Alex uploads transcript and identity evidence.

**Agent 7**

Transcript: → extracts institution/qualification/results
→ high confidence → accepted.

Identity document: → detects issue/mismatch
→ requests correction.

Alex replaces it.

→ validation succeeds.

**Stage 4: Submission**

Agent 2:

→ verifies checklist
→ declaration
→ consent
→ submits safely
→ generates:

**Application reference: APP-000123**

**Stage 5: Assessment**

**Agent 3**

→ collects application
→ document evidence
→ admission rules
→ qualification equivalency.

Suppose one standard entry criterion isn't met.

The agent **doesn't reject Alex**.

**Stage 6: Alternative pathway**

**Agent 8**

→ detects unmet criterion
→ finds approved alternative
→ checks intake
→ explains why pathway fits
→ sends recommendation to admissions officer.

Officer:

**Accepts recommendation + records rationale.**

**Stage 7: Human support**

Alex asks a complicated question outside agent confidence.

**Agent 5**

→ creates Case
→ routes to appropriate adviser
→ passes application + transcript + assessment context + conversation.

Alex does **not need to explain everything again**.

**Stage 8: Student success**

After enrolment, sample LMS/attendance data shows declining engagement.

**Agent 4**

→ generates risk alert
→ explains contributing indicators
→ adviser gets intervention recommendation.

Adviser contacts Alex.

**Stage 9: Effectiveness**

**Agent 9**

records:

Intervention
→ subsequent attendance
→ LMS engagement
→ progression/outcome.

Power BI displays outcome measurement.

That closes the loop:

**Recruit → Apply → Assess → Support → Retain → Learn**

Use controlled representative data:

**3 courses × 2 intakes × 3 document types × 3 applicant scenarios**

That is enough to demonstrate the architecture convincingly.

1 - Lead Qualification & Conversion:

**Enquiry / Event / Campaign / Web activity**
→ Create or match Prospect
→ Capture course/intake interest
→ Record engagement signals
→ Check consent/preferences
→ Calculate **Intent Score + Hot/Warm/Cold**
→ Explain score drivers
→ Copilot recommends **Next Best Action**
→ Adviser accepts/modifies recommendation
→ Create follow-up activity
→ Prospect responds
→ **Start Application / Adviser Handover / Re-engagement**

This supports the requirement in Future Student Demo Build Backlog.xlsx for consolidated engagement, explainable intent scoring, next-best-action recommendations, adviser prioritisation and conversion tracking

|  |  |
| --- | --- |
| **Workstream** | **Development tasks** |
| **Dataverse** | Configure Contact/Lead; create Course Interest, Engagement Signal, Consent/Preference and Recommendation tables; relationships and business rules |
| **Model-driven App** | Build **Prospect 360** form with profile, course/intake, engagement timeline, intent score, score drivers and recommendation |
| **Views** | Hot Prospects, Warm Prospects, Adviser Action Required, Dormant Prospects |
| **Lead Scoring** | Define configurable scoring rules and thresholds; calculate score/band; retain score drivers for explainability |
| **Power Automate** | 1) capture engagement, 2) recalculate score, 3) generate adviser task/NBA, 4) route qualified/dormant prospects |
| **Copilot Studio** | Build agent topics/actions to summarise prospect, explain score, retrieve course/intake information, recommend next action, create task and initiate handover |
| **Knowledge** | Ground Copilot against approved course, intake, campus and recruitment information |
| **Human Review** | Allow adviser to **Accept / Modify / Dismiss** Copilot recommendation and capture outcome |
| **Agent Handshake** | Qualified → **Application Intake Agent**; dormant → **Re-engagement Agent**; complex enquiry → **Adviser Handover Agent** |
| **Power BI** | Basic funnel: Prospect → Qualified → Application Started; conversion by source, course, intake and score band |
| **Testing** | Test duplicate matching, scoring rules, consent, Copilot grounding, routing, exceptions and end-to-end conversion |

**2. Application Intake & Status Agent**,

|  |  |
| --- | --- |
| **Workstream** | **Development tasks** |
| **Dataverse** | Configure Contact/Application and create Application Checklist, Application Document, Declaration/Consent and Application Status/History as required |
| **Power Pages** | Build applicant experience for **Start → Save → Resume → Review → Submit** |
| **Application Form** | Sections for Personal Details, Course/Intake, Education, Qualifications, Employment where applicable, Documents, Declaration and Review |
| **Checklist** | Dynamically generate required items based on applicant/course/application scenario and show **Complete / Missing / Action Required** |
| **Power Automate** | 1) Create/resume application, 2) generate checklist, 3) validate completeness, 4) process submission/status notifications |
| **Document integration** | On upload, pass Document/Application ID to **Agent 7**; receive document status, confidence and correction requirements |
| **Copilot Studio** | Support **Start Application**, **Continue Application**, **What's Missing?**, **Application Status**, **How do I complete this?**, and **Submit Application** |
| **Knowledge** | Ground applicant questions against approved application guidance, course/intake requirements and admissions FAQs |
| **Status model** | Draft → In Progress → Action Required → Ready to Submit → Submitted → Under Assessment |
| **Human handover** | Complex questions/exceptions → **Agent 5: Adviser Handover** with Application ID and conversation context |
| **Agent handshake** | Agent 1 → **Agent 2** → Agent 7 → **Agent 2** → Agent 3; Agent 5 used for exceptions |
| **Reporting** | Applications started/submitted, completion %, abandonment %, missing-document %, average submission time and application status |

For MVP, keep it around:

**Contact → Application → Application Checklist → Application Document → Application Status/History → Consent/Declaration**

Course and Intake should ideally be shared reference tables used across the nine-agent solution rather than duplicated for this agent.

The key demo story becomes:

**Prospect qualifies → starts application → saves and resumes → Copilot identifies what's missing → documents are validated by Agent 7 → applicant fixes an issue → application passes completeness checks → submits once → receives reference/status → completed application passes to Agent 3 for assessment.**

3. Admissions Assessment & Pathway Agent

the core purpose is to turn a submitted application and verified evidence into an **explainable eligibility assessment and recommendation for an authorised admissions officer**. It should apply approved rules, identify exceptions, invoke alternative pathways where appropriate, and keep the final admissions decision with a human assessor.

**Submitted Application**
→ Retrieve applicant + course/intake
→ Retrieve validated documents from **Agent 7**
→ Consolidate academic/English/other evidence
→ Retrieve applicable admission rules
→ Run **eligibility/equivalency rules**
→ Identify missing evidence/exceptions
→ Generate **Eligibility Result + Explanation + Recommendation**
→ Admissions Officer reviews recommendation
→ **Accept / Modify / Reject + rationale**

**Rough development tasks**

|  |  |
| --- | --- |
| **Workstream** | **Development tasks** |
| **Dataverse** | Configure Application, Assessment, Eligibility Rule, Rule Result, Evidence/Qualification, Assessment Recommendation and Decision/Outcome |
| **Assessment Form** | Build **Assessment 360** showing applicant, course, documents, evidence, applicable rules, eligibility result, exceptions and recommendation |
| **Rules Engine** | Configure representative course entry, academic, English/equivalency and prerequisite rules with version/effective dates |
| **Power Automate** | 1) Trigger assessment, 2) consolidate evidence, 3) execute rules, 4) create recommendation/task, 5) route failed eligibility to Agent 8 |
| **Copilot Studio** | Summarise applicant evidence, explain rule results, identify information gaps, retrieve policy, generate assessor recommendation and invoke pathway/handover actions |
| **Knowledge** | Ground Copilot against approved admissions policies, course entry requirements, qualification/equivalency guidance and pathway rules |
| **Human Review** | Admissions Officer can **Accept / Modify / Reject** recommendation and record rationale |
| **Agent handshake** | Agent 2 → **Agent 3**; Agent 7 → verified evidence; Agent 3 → Agent 8 for pathways; exceptions → Agent 5 |
| **Reporting** | Applications awaiting assessment, eligibility outcomes, assessment turnaround, rule exceptions, human overrides and pathway referrals |

4. **Adviser Handover & Case Orchestration Agent**: **shared human-escalation and orchestration layer across all nine agents**. Its purpose is to detect when automation should stop, package the full student/prospect context, create a case, route it to the right adviser, and return the human outcome to the originating journey.

**Any Agent / Student / Applicant requests assistance**
→ Determine **reason for handover**
→ Capture Contact/Application/Student context
→ Generate conversation/context summary
→ Determine **Course + Campus + Language + Priority + Complexity**
→ Create or update Case
→ Route to appropriate queue/adviser
→ Adviser receives context + outstanding actions + recommended next step
→ Adviser investigates/responds
→ Record resolution/outcome
→ Update originating Agent/Journey
→ Close Case or create follow-up.

**Rough development tasks**

|  |  |
| --- | --- |
| **Workstream** | **Development tasks** |
| **Dataverse** | Configure **Case**, Contact, Application/Student relationships, Handover Context, Task/Activity and Case Outcome |
| **Case Form** | Build **Adviser Case 360** with student/applicant details, originating agent, reason, priority, summary, application/status, outstanding actions and timeline |
| **Queues & Routing** | Configure queues by **Admissions, Recruitment, Student Support, Course/Campus, Language** and priority |
| **Power Automate** | Create/update case → enrich context → assign queue → notify adviser → escalate SLA breaches → return outcome |
| **Copilot Studio** | Detect human handover, summarise conversation/context, create case, retrieve case status and return adviser resolution to the journey |
| **Dynamics 365 Customer Service** | Use **Case Management + Queues + Unified Routing** where available for adviser workload and skill-based routing |
| **Human control** | Adviser owns final response for exceptions, sensitive situations, low-confidence recommendations and complex cases |
| **Agent handshake** | All specialist agents can invoke Agent 5; Agent 5 returns Case ID, status, resolution and follow-up actions |
| **Reporting** | Handover volume, reason, originating agent, SLA %, resolution time, repeat contacts and unresolved/escalated cases |

5. Dormant Lead Re-engagement Agent: outbound recovery agent that identifies prospects who have stopped engaging and attempts to bring them back into the recruitment/application journey through **consent-aware, personalised engagement**.

**Prospect becomes inactive**
→ Identify dormant prospects based on configured inactivity period
→ Confirm prospect has **not converted/applied**
→ Check consent + communication preferences + suppression status
→ Retrieve previous **course/intake interests and engagement history**
→ Check current course/intake availability
→ Copilot recommends re-engagement approach
→ Generate personalised communication
→ Adviser approval if required
→ Send via approved channel/journey
→ Track response

**Rough development tasks**

|  |  |
| --- | --- |
| **Workstream** | **Development tasks** |
| **Dataverse** | Use Prospect/Lead, Contact, Course Interest, Engagement Signal and Consent; add Re-engagement Journey/Attempt where required |
| **Dormancy rules** | Configure inactivity threshold, e.g. **30 days without meaningful engagement** for MVP, excluding converted/applied prospects |
| **Views** | Dormant Leads, Eligible for Re-engagement, Recently Re-engaged, Suppressed/Opted-out |
| **Power Automate** | Scheduled dormant-lead identification → consent validation → create re-engagement action → monitor response → update status |
| **Copilot Studio** | Summarise previous interests, explain why lead is dormant, retrieve current course/intake information and recommend personalised re-engagement content/action |
| **Communication** | Integrate with approved email/journey capability such as **Dynamics 365 Customer Insights - Journeys**, subject to the target architecture |
| **Personalisation** | Use known course, intake, campus, previous engagement and preferred language/channel rather than generic messaging |
| **Human control** | Adviser can review/modify communications where appropriate, especially higher-value or unusual prospects |
| **Agent handshake** | Agent 1 → **Agent 6** when dormant; Agent 6 → Agent 1 when active again; → Agent 2 when application starts; → Agent 5 for adviser assistance |
| **Reporting** | Dormant leads, contacted leads, response %, reactivation %, application conversion %, opt-out %, channel/campaign performance |

**Stage explanation:**

**Stage 1: Prospect discovery and lead qualification**

**Agent 1**: Lead Qualification & Conversion

The journey starts when a prospective student interacts through the university website, campaign, event, enquiry or CRM channel.

The agent:

* builds a unified prospect profile
* consolidates CRM, website, campaign and event signals
* calculates an explainable intent score
* recommends course, channel and next-best action
* prioritises adviser worklists
* respects consent and communication preferences

Three outcomes then drive orchestration:

* High intent → Application journey
* Needs assistance → Agent 5 / adviser
* Stops engaging → Agent 6 / re-engagement

**Stage 2: Application:**

**Agent 2**: Application Intake & Status

Once the student selects Apply, the prospect becomes an applicant.

Authenticate → create/retrieve application → prepopulate known information → select course/intake → generate checklist → autosave → upload evidence → validate → submit

The same agent provides conversational queries such as:

* "What documents am I missing?"
* "What is the status of my application?"
* "Can I continue my application?"

Application operations should be idempotent so retries cannot create duplicate applications.

**Stage 3: Intelligent document processing**

**Agent 3:** Application Document Quality

Agent 3 operates as a reusable child/service agent behind the application experience.

When a student uploads a transcript, certificate or identity document:

Upload → secure storage → classify → extract fields → assign confidence → compare against application → validate completeness/expiry/duplicates → outcome

**Possible outcomes:**

* Valid/high confidence → Application Agent
* Correction required → Applicant
* Low confidence/integrity concern → Agent 5
* Validated evidence → Agent 3

Importantly, this agent flags integrity concerns but does not autonomously determine fraud.

**Stage 4: Admissions assessment**

**Agent 4:** Admissions Assessment & Pathway

Once the application and mandatory evidence are complete:

Application + evidence + eligibility answers + history → approved admission rules → equivalency rules → identify gaps/exceptions → evidence-linked recommendation

The assessor receives a unified view showing:

* source facts
* extracted document values
* applicable admissions rules
* evidence references
* missing/inconsistent evidence
* confidence
* AI-generated commentary
* proposed outcome

The human assessor remains the decision maker and can accept, modify or reject the recommendation. Rationale, rule versions and overrides are retained for audit.

**Stage 5: Alternative pathway rather than dead-end rejection**

**Agent 5:** Alternative Pathway Recommendation

This becomes particularly powerful when directly connected to Agent 3.

When standard eligibility isn't met:

Failed criterion → Agent 8 → retrieve approved pathways → check prerequisites + credit + campus + intake availability → compare against applicant preference → rank options → explain reasons → staff review.

It can evaluate:

* Foundation
* Bridging
* Packaged programs
* Alternative courses

The proposed pathway returns to Agent 3 for staff approval, instead of AI autonomously changing the admission outcome.

**Common human-in-the-loop layer**

**Agent 6**: Adviser Handover & Case Orchestration

Agent 6 would be a cross-cutting capability, not a standalone journey stage.

Every agent can invoke it.

Any Agent → escalation requirement → Agent 5 → D365 Case → unified routing → adviser → resolution → originating journey

The adviser receives:

* complete conversation/transcript
* applicant/student context
* course and campus
* intent/risk score
* documents/evidence
* outstanding tasks
* reason for escalation
* recommended next action

Routing can consider course + campus + language + urgency + complexity + adviser skills + SLA. The workbook explicitly positions Agent 5 as the common handover capability across all agents.

This prevents students from having to explain their situation again whenever automation hands over to a person.
