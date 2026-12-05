# Assessment Review custom page

Date: 06 December 2026  
Requirements: HS-07, HS-08, AS-01, AS-04, AS-05, FR-ASM-003, FR-ASM-004, FR-ASM-005, FR-CTL-002

## Purpose

Provide an Admissions Officer with the facts, rule results, AI-generated commentary, and ranked pathway options for one Assessment. The page supports an explicit human decision and rationale. It does not make an admission decision automatically. Display AI content with the label **AI-generated, verify before use**.

This is the only custom page specified in [DESIGN.md](../../DESIGN.md) section 6.2. Document verification uses the new Application Document main form, **Document Review**, not another custom page.

## Data sources

Add these Dataverse data sources to the custom page:

- Assessments (`ncsau_assessment`)
- Rule Results (`ncsau_ruleresult`)
- Applications (`ncsau_application`)
- Academic Histories (`ncsau_academichistory`)
- Application Documents (`ncsau_applicationdocument`)
- Pathway Recommendations (`ncsau_pathwayrecommendation`)
- Approved Pathways (`ncsau_pathway`)
- Program Intakes (`ncsau_programintake`)

Use the corresponding Dataverse lookup columns to filter related data: Assessment to Application, Rule Result to Assessment, Pathway Recommendation to Assessment/Application, Academic History and Application Document to Application. In the page designer, use IntelliSense for the actual display labels of the schema columns.

## Control tree

```text
AssessmentReviewScreen
├── Header
│   ├── BackButton
│   ├── lblApplicationReference
│   ├── lblApplicantAndProgram
│   └── lblAssessmentStatus
├── MainContent (responsive horizontal container)
│   ├── EvidenceColumn
│   │   ├── ApplicantAndApplicationCard
│   │   ├── EvidenceSummaryCard
│   │   ├── galRuleResults
│   │   │   └── RuleResultRow: rule, result, evidence, explanation, evidence document link
│   │   └── galAcademicHistory
│   └── ReviewColumn
│       ├── AICommentaryCard (labelled AI-generated, verify before use)
│       ├── galPathwayRecommendations (rank ascending)
│       │   └── PathwayRow: program, intake, rank, explanation, open-intake indicator
│       ├── cmbAssessorDecision
│       ├── cmbFinalOutcome
│       ├── txtDecisionRationale
│       ├── txtConditions
│       ├── btnSaveDecision
│       └── btnSavePathwayDecision
└── LoadingAndErrorPanel
```

Keep the evidence and recommendation data read-only. Only the signed-in officer's explicit action on **Save Decision** may write the assessment decision fields. Do not include an agent action or flow that writes these columns. The Assessment decision columns use the Admissions Officer column security profile.

## Power Fx

The names below are the intended canvas data-source and control names. Use the maker's IntelliSense to select the schema column identifiers for the listed `ncsau_` columns. The incoming `recordId` is the Assessment row GUID from the model-driven app.

### `AssessmentReviewScreen.OnVisible`

All loading happens here. Do not use `App.OnStart`; custom pages handle it poorly.

```powerfx
Set(varAssessmentId, IfError(GUID(Param("recordId")), Blank()));
If(
    IsBlank(varAssessmentId),
    Set(varLoadError, true),
    Refresh(Assessments);
    Refresh('Rule Results');
    Refresh('Pathway Recommendations');
    Set(varAssessment, LookUp(Assessments, ncsau_assessmentid = varAssessmentId));
    Set(varApplicationId, If(IsBlank(varAssessment), Blank(), varAssessment.ncsau_Application.ncsau_applicationid));
    Set(varApplication, If(
        IsBlank(varApplicationId),
        Blank(),
        LookUp(Applications, ncsau_applicationid = varApplicationId)
    ));
    Set(varLoadError, IsBlank(varAssessment))
);
Set(varCurrentUser, LookUp(Users, 'Primary Email' = User().Email));
Reset(cmbAssessorDecision);
Reset(cmbFinalOutcome);
Reset(txtDecisionRationale);
Reset(txtConditions);
```

If `recordId` is absent or the Assessment is inaccessible, show `LoadingAndErrorPanel` with a clear message and disable decision entry. Do not silently open or update a different row. Add the **Users** table as a data source for `varCurrentUser`.

### `galRuleResults.Items`

```powerfx
SortByColumns(
    Filter('Rule Results', ncsau_Assessment.ncsau_assessmentid = varAssessmentId),
    "ncsau_name",
    SortOrder.Ascending
)
```

Display the Rule, Result, Evidence Value, Explanation, and Evidence Document reference. The officer can open the full file in the Application Documents subarea using the Document Review form.

### `galAcademicHistory.Items`

```powerfx
SortByColumns(
    Filter('Academic Histories', ncsau_Application.ncsau_applicationid = varApplicationId),
    "ncsau_completiondate",
    SortOrder.Descending
)
```

### `galPathwayRecommendations.Items`

```powerfx
SortByColumns(
    Filter('Pathway Recommendations', ncsau_Assessment.ncsau_assessmentid = varAssessmentId),
    "ncsau_rank",
    SortOrder.Ascending
)
```

Show only recommendations and intakes returned by F10. The page displays the open-intake state; it does not create or approve an intake.

### `cmbAssessorDecision.Items`

```powerfx
Choices(Assessments.ncsau_AssessorDecision)
```

Set `cmbAssessorDecision.DefaultSelectedItems` to the current Assessment decision when one exists. Require a selected decision and non-empty rationale before enabling save.

### `cmbFinalOutcome.Items`

```powerfx
Choices(Assessments.ncsau_FinalOutcome)
```

This is a separate choice from Assessor Decision: the former is the outcome recommendation, while the latter is the officer's action (Accept, Modify, Reject). Require a selected final outcome before saving.

### `btnSaveDecision.OnSelect`

```powerfx
If(
    IsBlank(varAssessment) ||
        IsBlank(cmbAssessorDecision.Selected) ||
        IsBlank(cmbFinalOutcome.Selected) ||
        IsBlank(Trim(txtDecisionRationale.Text)),
    Notify("Select a decision and final outcome, then enter the rationale before saving.", NotificationType.Error),
    IfError(
        Set(
            varAssessment,
            Patch(
                Assessments,
                varAssessment,
                {
                    ncsau_AssessorDecision: cmbAssessorDecision.Selected.Value,
                    ncsau_FinalOutcome: cmbFinalOutcome.Selected.Value,
                    ncsau_DecisionRationale: Trim(txtDecisionRationale.Text),
                    ncsau_Conditions: Trim(txtConditions.Text),
                    ncsau_DecidedBy: varCurrentUser,
                    ncsau_DecidedOn: Now()
                }
            )
        );
        Notify("Decision saved.", NotificationType.Success),
        Notify("The decision could not be saved. Check your access and try again.", NotificationType.Error)
    )
)
```

`varCurrentUser` is the signed-in officer, looked up in `OnVisible` from `User().Email`. If it is blank, the save still records the decision; fix the user's primary email rather than writing another user. Choice columns are patched with `.Selected.Value`; patching the whole record fails.

If the officer accepts, modifies, or rejects a pathway, require an explicit selection of a row in `galPathwayRecommendations` and update that selected Pathway Recommendation's `ncsau_StaffDecision` and `ncsau_StaffRationale` in the same user-confirmed action. Do not set pathway approval on behalf of the officer.

### `btnSavePathwayDecision.OnSelect`

```powerfx
If(
    IsBlank(galPathwayRecommendations.Selected) ||
        IsBlank(cmbAssessorDecision.Selected) ||
        IsBlank(Trim(txtDecisionRationale.Text)),
    Notify("Select a pathway, decision, and enter the rationale before saving.", NotificationType.Error),
    IfError(
        Patch(
            'Pathway Recommendations',
            galPathwayRecommendations.Selected,
            {
                ncsau_StaffDecision: cmbAssessorDecision.Selected.Value,
                ncsau_StaffRationale: Trim(txtDecisionRationale.Text),
                ncsau_DecidedBy: varCurrentUser,
                ncsau_DecidedOn: Now()
            }
        );
        Notify("Pathway decision saved.", NotificationType.Success),
        Notify("The pathway decision could not be saved. Check your access and try again.", NotificationType.Error)
    )
)
```

### Navigation controls

- **BackButton.OnSelect**:

```powerfx
Back()
```

## Navigation from the model-driven app

A Power Fx command cannot open a custom page, so the **Open Assessment Review** command calls a small JavaScript web resource. `ncsau_assessmentreview` is the intended custom page unique name; use the actual unique name shown by the maker if it differs.

**Web resource** `ncsau_/js/openAssessmentReview.js` (type JavaScript, in the target solution):

```javascript
var NCSAU = window.NCSAU || {};
NCSAU.openAssessmentReview = function (primaryControl, selectedIds) {
  // Form command passes PrimaryControl; grid command passes SelectedControlSelectedItemIds.
  var id = null;
  if (selectedIds && selectedIds.length === 1) {
    id = selectedIds[0];
  } else if (primaryControl && primaryControl.data && primaryControl.data.entity) {
    id = primaryControl.data.entity.getId();
  }
  if (!id) {
    Xrm.Navigation.openAlertDialog({ text: "Select one assessment, then try again." });
    return;
  }
  id = id.replace(/[{}]/g, "");
  Xrm.Navigation.navigateTo(
    { pageType: "custom", name: "ncsau_assessmentreview", entityName: "ncsau_assessment", recordId: id },
    { target: 2, position: 1, width: { value: 90, unit: "%" }, height: { value: 90, unit: "%" } }
  );
};
window.NCSAU = NCSAU;
```

**Commands** (modern command designer, in the `ncsau_AdmissionsWorkspace` app):
- Main form command on Assessment 360: action **Run JavaScript**, library `ncsau_/js/openAssessmentReview.js`, function `NCSAU.openAssessmentReview`, parameter 1 **PrimaryControl**.
- Main grid command on the Ready for Officer Review view: same library and function, parameter 1 **PrimaryControl**, parameter 2 **SelectedControlSelectedItemIds**; visibility `CountRows(Self.Selected.AllItems) = 1`.

Test with a real Assessment row. Do not use a fixed demo GUID.
