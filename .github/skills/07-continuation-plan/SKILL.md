---
name: 07-continuation-plan
description: Produce the plan to continue from demo to full project
disable-model-invocation: true
---
Using `docs/REQUIREMENTS.md`, `docs/GAP_ANALYSIS.md`, `docs/ASSUMPTIONS.md`, `docs/BUILD_LOG.md`, and the list of mocked components, write `docs/CONTINUATION_PLAN.md` with these sections, in prose with tables where useful:

1. Purpose and current state: what the demo proves and what is mocked or out of scope.
2. Scope for the full project: deferred backlog items and Should or Could requirements, grouped by journey stage.
3. Architecture changes: replacing mocks with real integrations (student management system, payment gateway, identity and document verification, CRM marketing), and the integration pattern for each (custom connector, Azure Function, virtual tables, or Dataverse events through Azure Service Bus).
4. ALM and environments: development, test, UAT, and production; managed solutions; Power Platform Pipelines or Azure DevOps or GitHub Actions; branching; environment variables and connection references per environment; separating the demo solution into layered solutions (core data, staff app, portal, agents).
5. Security and access: Entra ID groups, security roles, business units or teams, column-level security for sensitive data, Power Pages authentication (Entra External ID) and table permissions.
6. Privacy, records, and compliance: Privacy Act 1988 and the Australian Privacy Principles, collection notices and consent, retention and disposal of applicant records, sensitive information (health, disability, visa), ESOS Act and CRICOS obligations for international students where relevant, and a Privacy Impact Assessment.
7. Governance: DLP policies, Managed Environments, CoE Starter Kit, Copilot Studio agent governance and monitoring.
8. Data migration and reporting: sources, volumes to confirm, approach, and Power BI or Dataverse analytics.
9. Testing: unit, integration, performance for intake peaks, accessibility (WCAG 2.2 AA) for Power Pages, UAT.
10. Delivery phases: indicative phases with duration in weeks, team roles needed beyond a one-person team, and effort ranges in person-days.
11. Risks, assumptions, and dependencies, with mitigation.
12. Decisions needed from the client.

Keep it factual and traceable to requirement IDs. Then tell me the five points to lead with in a client conversation.
