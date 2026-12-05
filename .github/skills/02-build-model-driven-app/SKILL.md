---
name: 02-build-model-driven-app
description: "Specify forms, views, custom pages, and the staff app"
disable-model-invocation: true
---
Using `docs/DESIGN.md` and the tables now in the environment:

1. Decide whether staff features go into the existing `ncsau_NCSEducationRecruitmentHub` app or a new app in the new solution. Default: create a new app `ncsau_AdmissionsWorkspace` in `ncsau_NCSStudentJourneyPhase2v2` so the baseline apps stay untouched. Log the decision.
2. Write `docs/ui/model-driven-app.md` containing, for each new or extended table: main form layout (tabs, sections, fields in order, subgrids), quick create form, and two or three views with columns, filters, and sort order. Do not modify existing forms; create new forms where needed.
3. For each custom page in the design (for example an admissions officer review queue or document verification page), write `docs/ui/custom-pages/<name>.md` with purpose, data sources, the control tree, Power Fx for `OnStart`, `Items`, `OnSelect`, and `OnVisible`, and navigation from the model-driven app (`Navigate` or `navigateTo` parameters).
4. Write `docs/ui/sitemap.md` with the app navigation areas, groups, and subareas.
5. Give me a numbered click-through checklist to build these in the maker portal in under four hours. When I confirm they are built, run `pac solution sync` and update `docs/BUILD_LOG.md`.
