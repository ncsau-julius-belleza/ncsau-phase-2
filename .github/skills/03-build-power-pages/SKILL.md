---
name: 03-build-power-pages
description: Build the applicant pages on the NCS College site (Day 3)
disable-model-invocation: true
---
The site source is in `src/powerpages` (downloaded with `pac pages download --modelVersion 2`). Follow Rule 2 in `.github/copilot-instructions.md`: never edit an existing site component. If an existing component must change, duplicate it, name the duplicate with suffix `_phase2` (URL suffix `-phase2`), and change only the duplicate.

Using `docs/DESIGN.md` section 6.1 and requirements AI-01 to AI-06, FR-APP-001 to FR-APP-010, FR-DOC-001, FR-DOC-007, FR-ASM-009:

1. Inventory: list every existing component you would need to touch and whether you will (a) leave it, (b) duplicate it as `_phase2`, or (c) add a new component instead. Prefer (c), then (b). Show me this list before writing files.
2. New pages, all named with suffix `_phase2`: `Apply_phase2` (`/apply-phase2`), `Application_phase2` (`/application-phase2`, multistep form with the six steps in the design), `My Applications_phase2`, `Application Status_phase2`. Create page templates, web templates, multistep form and steps, basic forms, lists, and Liquid as needed, each with suffix `_phase2`.
3. Duplicate `How to Apply` as `How to Apply_phase2` and add a "Start your application" button linking to `/apply-phase2`. Do not change the original page.
4. Navigation: add a new web link "My Applications" to the primary navigation if this can be done as a new web link record; otherwise duplicate the header web template as `Header_phase2` and explain how to preview it without switching the live site.
5. Document upload on step 4: one upload per checklist item into `ncsau_File` on `ncsau_applicationdocument`. New site settings `ncsau/Upload/AllowedTypes_phase2` (pdf, jpg, png, docx) and `ncsau/Upload/MaxSizeKB_phase2` (10240).
6. Resume: when an applicant opens `/application-phase2` with an existing application, start at `ncsau_LastCompletedStep` + 1.
7. Submit: call flow F8 through the Power Pages cloud flow integration or Web API; show the returned reference.
8. Security: new web role `Applicant_phase2`; table permissions (all `_phase2`) with Contact scope on Application, Parent scope on Checklist Item, Application Document, Academic History; Global read on Program and Intake filtered to open intakes. Write the matrix to `docs/ui/power-pages-security.md`.
9. Run `pac pages upload --path src/powerpages --modelVersion 2`, then give me a browser checklist (sign in as Alex, start, leave, resume, upload, view status).
10. Record every duplicated component in `docs/EXISTING_COMPONENTS.md` and update `docs/BUILD_LOG.md`.
