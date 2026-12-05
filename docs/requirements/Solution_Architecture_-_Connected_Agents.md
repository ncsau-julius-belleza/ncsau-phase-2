<!-- Slide number: 1 -->

![](PicturePlaceholder9.jpg)

Solution Architecture for Student Journey

NCS Proposal for the Next Generation of Student Engagement

NCS  |  Nov 2026

### Notes:

<!-- Slide number: 2 -->

Base capability     + Optional add-on     → ↔ Agent hand-off     Numbered badge = agent number
SOLUTION ARCHITECTURE  ·  HOW THE NINE AGENTS CONNECT
Nine connected agents, from first enquiry to retention
Student journey
Discovery  ·  Qualify, re-engage
Application  ·  Apply, verify, assess
Learn  ·  Retain, measure
Experience
Worklists & outreach
Applicant portal
Staff review workspace
Adviser & student support
Copilot Studio
Model-driven app
Power Pages
Copilot Studio
Model-driven app
Copilot Studio
Copilot Studio
Power BI
Agent & AI
Copilot Studio · Power Automate · Foundry optional
Lead Qualification
Explainable intent score, next best action and prioritised adviser worklist
Hand-off → 2 · 6 · 5
+ Foundry · Azure ML · Journeys
Application Intake
Start, save, resume and submit; checklist, validation and live status
Hand-off → 7 · 3 · 5
+ Foundry (custom extraction)
Document Quality
Document Intelligence extracts and scores; flags gaps, expiry, duplicates
Hand-off ← 2 · → 2 · 3 · 5
+ Foundry · AI Translator
Student Success
Explainable risk scores, early-warning alerts and intervention advice
Hand-off → 5 · 9
+ Fabric · Azure ML · Foundry
1
2
7
4
Lead Re-engagement
Consent-checked, multilingual outreach to inactive prospects
Hand-off ← 1 · → 1 · 2
+ Journeys · AI Translator · Foundry
Admissions Assessment
Evidence-linked recommendation; authorised assessor makes the decision
Hand-off ← 7 · → 8 · 5
+ AI Search · Foundry
Alternative Pathway
Approved foundation, bridging and alternative options for staff review
Hand-off ← 3 · → 3 · 5
+ AI Search · Translator · Foundry
Intervention Outcomes
Measures which interventions lift engagement, progression and retention
Hand-off ← 4 · 5 · → 4
+ Fabric notebooks · Foundry
6
3
8
9
Adviser Handover & Case Orchestration  ·  common human-escalation path, ↔ all agents
Routes by course, campus, urgency and skills with transcript and scores · Dynamics 365 Customer Service · outcome returns to the originating agent
5
Data & Systems
Prospect & consent record
Dataverse: profiles, consent, signals, outreach history
Applicant & document record
Dataverse · SharePoint/Blob: checklist, extracted values, status
Evidence & rules
Dataverse: rule versions, assessment history, approved pathways
Student, case & outcomes
Dataverse · Power BI (+ Fabric): risk, cases, intervention results
Trust & Safety
Entra Agent ID  ·  identity for all 9 agents
Microsoft Purview  ·  consent and privacy controls
Responsible AI  ·  humans make final decisions
Orange tag = primary Microsoft product in that block     Blue tags = other Microsoft products used alongside it
© NCS Pte Ltd 2024. All Rights Reserved. The content of this presentation is proprietary and confidential information of NCS. It is not intended to be distributed without the written consent of NCS.

![](Graphic11.jpg)
2

### Notes:
Agents (source: Future Student Demo Build Backlogs.xlsx)
1 Lead Qualification & Conversion: -> 2 (application starts), 6 (dormant), 5 (adviser needed)
2 Application Intake & Status: -> 7 (documents uploaded), 3 (checklist complete), 5 (complex enquiries)
3 Admissions Assessment & Pathway: <- 7 (document results); -> 8 (entry criteria not met), 5 (exceptions)
4 Student Success & Retention: -> 5 (human intervention), 9 (outcome measurement)
5 Adviser Handover & Case Orchestration: <-> all agents; creates and routes the Dynamics 365 case and returns the human outcome
6 Dormant Lead Re-engagement: <- 1; -> 1 (re-engaged), 2 (starts application)
7 Application Document Quality: <- 2; -> 2 (correction), 3 (validated evidence), 5 (low confidence)
8 Alternative Pathway Recommendation: <- 3 (failed criteria); -> 3 (pathway for staff approval), 5 (counselling/review)
9 Student Intervention Effectiveness: <- 4/5 (intervention details); -> 4 (effectiveness insights)
