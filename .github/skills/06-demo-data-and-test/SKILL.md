---
name: 06-demo-data-and-test
description: "Load demo data, test the end-to-end journey, and prepare the demo script"
disable-model-invocation: true
---
1. Write `scripts/Load-DemoData.ps1` (idempotent, using alternate keys) with two switches: `-ConfigurationOnly` loads the reference data in `docs/DESIGN.md` section 9 (programs, intakes, checklist rules, eligibility rules, pathways, scoring rules), reusing existing program records found in `docs/ENVIRONMENT_CHECK.md`; `-Personas` loads Alex Morgan, Priya Sharma, and Sam Nguyen as contacts and leads with engagement events. Set the autonumber seed so Alex's application becomes APP-000123. Also generate `docs/requirements/sample-documents/Alex_Morgan_Passport_Sample_MISMATCH.pdf`, a copy of the sample passport with date of birth 14 March 2005 and the same SAMPLE and NOT VALID markings (conflict C7). Never use real personal information.
2. Write `docs/TEST_SCRIPT.md`: an end-to-end test of every in-scope requirement in `docs/REQUIREMENTS.md`, with steps, expected result, and a pass or fail column.
3. Write `docs/DEMO_SCRIPT.md`: a 20-minute storyline following hero scenario HS-01 to HS-09 (enquiry and intent score, start application with the agent, leave and resume, documents with the passport correction, submit APP-000123, assessment with Academic Entry Not Met, Diploma of IT pathway accepted by the officer, adviser handover case), with the persona, the screen to show, the talking point, and the requirement IDs covered at each step. Add a fallback for each step if something fails live.
4. Export the solution: `pac solution export --name ncsau_NCSStudentJourneyPhase2v2 --path out/ncsau_NCSStudentJourneyPhase2v2_unmanaged.zip` and a managed copy with `--managed`. Run `pac solution check` and summarise the findings.
5. Update `docs/BUILD_LOG.md` with the final state, known issues, and items not completed.
