# NCS Admissions Workspace sitemap

Date: 06 December 2026  
Requirements: HS-01, HS-02, HS-07 to HS-09, FR-ASM-001, FR-OPS-001, FR-ANA-001, FR-ANA-003

Create this sitemap in the new `ncsau_AdmissionsWorkspace` app. Add only the specified existing and new tables; do not change either baseline app's sitemap.

| Area | Group | Subarea | Table/page | Purpose |
|---|---|---|---|---|
| Recruitment | Prospects | Hot Prospects | Lead, Hot Prospects view | Prioritised adviser work |
| Recruitment | Prospects | All Prospects | Lead, active leads view | Prospect 360 and engagement |
| Recruitment | Prospects | Program Interests | `ncsau_programinterest` | Interest history |
| Recruitment | Engagement | Engagement Events | `ncsau_engagementevent` | Interaction timeline and score signals |
| Recruitment | Engagement | Chat Sessions | `ncsau_chatsession` | Conversation context |
| Recruitment | Adviser Actions | Next Best Actions | `ncsau_Recommendation` | Review proposed, accepted, modified, or dismissed actions |
| Recruitment | Adviser Actions | Recruitment Follow-ups | `ncsau_recruitmentfollowup` | Existing adviser follow-up work |
| Admissions | Applications | Applications | `ncsau_application`, Application 360 | Application processing and resume context |
| Admissions | Applications | Academic History | `ncsau_AcademicHistory` | Qualification evidence |
| Admissions | Applications | Checklist Items | `ncsau_checklistitem` | Missing, action-required, and complete items |
| Admissions | Documents | Application Documents | `ncsau_applicationdocument`, Document Review | File and extraction verification |
| Admissions | Assessment | Assessments | `ncsau_Assessment`, Assessment 360 | Evidence, rules, recommendation, human decision |
| Admissions | Assessment | Pathway Recommendations | `ncsau_PathwayRecommendation` | Ranked options and human response |
| Admissions | Assessment | Rule Results | `ncsau_RuleResult` | Explainable eligibility outcomes |
| Support | Adviser Handover | Open Admissions Cases | `incident`, Adviser Case 360 | Cases linked to applications and context |
| Support | Adviser Handover | Agent Action Log | `ncsau_AgentActionLog` | Read-only activity trace; auditing gap remains (A24) |
| Configuration | Intake Setup | Program Intakes | `ncsau_programintake` | Existing intake records and additive intake fields |
| Configuration | Checklist Setup | Checklist Rules | `ncsau_ChecklistRule` | Requirement configuration |
| Configuration | Assessment Setup | Eligibility Rules | `ncsau_EligibilityRule` | Admission rule configuration |
| Configuration | Assessment Setup | Approved Pathways | `ncsau_Pathway` | Approved alternative courses |
| Configuration | Recruitment Setup | Intent Scoring Rules | `ncsau_ScoringRule` | Active event scoring weights |

## Sitemap notes

- Dashboards are deferred to the continuation plan (agreed 06 December 2026). The demo uses the views below.

- Use the views named in [model-driven-app.md](./model-driven-app.md) as the default views for their subareas.
- Dashboard charts use existing records and approved fields only. Do not create additional tables or write final outcomes from a chart, agent, or flow.
- Keep Configuration visible only to the appropriate makers or operations managers through security roles. Keep the Agent Action Log read-only for ordinary staff.
- `contact` is available through the related-record navigation and quick views on Prospect 360, Application 360, and Adviser Case 360. Do not add a duplicate Contact subarea.
- Do not add `edu_courseapplication` or its business process flow to the app.
