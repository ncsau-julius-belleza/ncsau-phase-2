# Gap Analysis: Requirements against the Existing Solution

Baseline: `ncsau_EducationStudentEngagement` v1.0.0.0 (see `EXISTING_COMPONENTS.md`). 5 December 2026.

| Capability | Requirement IDs | Existing component | Gap | Action |
|---|---|---|---|---|
| Prospect and enquiry capture | HS-01, LQ-01 | `lead`, `contact`, `new_enquiry`, flow "When a Lead is Created" (contact match, priority) | None for capture | Reuse |
| Course interest | LQ-01, AI-07 | `ncsau_programinterest`, `ncsau_program` | Program has no study level for Bachelor or Master | New column `ncsau_StudyLevel` |
| Intakes | AI-07, FR-APP-003 | `ncsau_program.ncsau_NextIntake` (single date) | No intake records, close dates, or campus | New table `ncsau_Intake` |
| Engagement signals | LQ-01 | `ncsau_engagementevent`, `ncsau_chatsession` | No scoring weights | New table `ncsau_ScoringRule` |
| Intent score and band | LQ-03 | `lead.ncsau_engagementstage`, `ncsau_recruitmentpriority` | No numeric score, band, or drivers | New Lead columns and flow F1 |
| Consent | LQ-02, FR-INT-004 | `lead.ncsau_consentstatus` (single Yes/No) | Marketing and adviser contact not separated | New Lead columns |
| Next Best Action | LQ-04, FR-OPS-003 | `ncsau_recruitmentfollowup`, `lead.ncsau_ainextaction` (text) | No accept, modify, dismiss record | New table `ncsau_Recommendation`, flows F2 and F3 |
| Adviser follow-up | LQ-04 | `ncsau_recruitmentfollowup`, flow "Create Requirement Follow-up" | None | Reuse; F3 checks for duplicates |
| Application record | HS-02, AI-01 to AI-04 | `edu_courseapplication` (outside solution, unverified); `new_studentintake` is a support request intake, not an application | No application owned by this solution | New table `ncsau_Application` (verify `edu_courseapplication` first) |
| Checklist | AI-03, FR-APP-005 | None | Full gap | New tables `ncsau_ChecklistRule`, `ncsau_ChecklistItem`, flow F5 |
| Documents | HS-04, HS-05, FR-DOC-* | `incident.new_IsEvidenceUploaded` (case evidence flag only) | Full gap | New table `ncsau_ApplicationDocument`, flow F6 |
| Academic history | AI-02 | None | Full gap | New table `ncsau_AcademicHistory` |
| Assessment and rules | HS-07, AS-01 to AS-04 | None | Full gap | New tables `ncsau_EligibilityRule`, `ncsau_Assessment`, `ncsau_RuleResult`, flow F9 |
| Pathways | HS-08, AS-05 | `ncsau_programtype` includes Foundation, Diploma, Pathway, Pre-Master's | No pathway mapping | New tables `ncsau_Pathway`, `ncsau_PathwayRecommendation`, flow F10 |
| Handover case | HS-09, HO-01 to HO-03 | `incident` with case type, subtype, approval, restricted access; `new_studentintake` convert-to-case | No application link or handover context | New `incident` columns, flow F11, new form |
| Audit of agent actions | FR-CTL-005 | `ncsau_chatsession` (session summary) | No per-action log | New table `ncsau_AgentActionLog`; enable auditing |
| Applicant portal | AI-01, FR-ASM-009 | NCS College site: How to Apply, Entry Requirements, Program Finder, Accept Your Offer, Profile, My Requests | No application pages | New pages; duplicate How to Apply as `How to Apply_phase2` |
| Staff workspace | FR-ASM-001, FR-OPS-* | Apps `ncsau_StudentEngagement`, `ncsau_NCSEducationRecruitmentHub` | No application, assessment, or document views | New app NCS Admissions Workspace |
| Orchestrator agent | OR-01 | Student Journey Experience Agent (connectable, empty instructions, system topics only) | No instructions, topics, or connected agents | Duplicate as `Student Journey Experience Agent_phase2` and build |
| Specialist agents | Agents 2, 3, 5, 7, 8 | None | Full gap | New agents |
| Knowledge | FR-CTL-001 | Two Dataverse table search configurations; Power Pages content | Content coverage unverified | Reuse; add Program and Intake |
| Integrations | FR-INT-* | Connection references for Dataverse, Copilot Studio, Forms, SharePoint, agent node | No email connection reference | New Office 365 Outlook connection reference |
| Configuration values | FR-DOC-001 | No environment variables | Needed | New environment variables: confidence thresholds, dormancy days, admissions mailbox, site URL |
