# Baseline custom columns (from ncsau_EducationStudentEngagement export)

## Incident

| Schema name | Type | Required |
|---|---|---|
| new_ApprovalStatus | picklist | none |
| new_approvedbyid | lookup | none |
| new_ApproverComments | ntext | none |
| new_CaseSubType | picklist | none |
| new_CaseType | picklist | required |
| new_IsEvidenceUploaded | picklist | none |
| new_issubmitanonymously | bit | none |
| new_LastAccessedBy | lookup | none |
| new_LastAccessedOn | datetime | none |
| new_RestrictedAccess | bit | none |
| new_RestrictedDetails | nvarchar | none |
| new_studentintakeid | lookup | none |

## Lead

| Schema name | Type | Required |
|---|---|---|
| ncsau_aiconversationsummary | ntext | none |
| ncsau_ainextaction | ntext | none |
| ncsau_aisessionid | nvarchar | none |
| ncsau_consentstatus | bit | required |
| ncsau_engagementstage | picklist | none |
| ncsau_entrypageurl | nvarchar | none |
| ncsau_followupdue | datetime | none |
| ncsau_followuprequired | bit | none |
| ncsau_intendedintake | datetime | none |
| ncsau_leadcapturemethod | picklist | required |
| ncsau_leadcapturetimestamp | datetime | none |
| ncsau_primaryprogram | lookup | required |
| ncsau_prospectpersona | picklist | none |
| ncsau_recruitmentpriority | picklist | none |
| ncsau_referrer | nvarchar | none |
| ncsau_studypreference | picklist | none |
| ncsau_utmcampaign | nvarchar | none |
| ncsau_utmmedium | nvarchar | none |
| ncsau_utmsource | nvarchar | none |

## ncsau_ChatSession

| Schema name | Type | Required |
|---|---|---|
| ncsau_AIAgentOutcome | picklist | none |
| ncsau_ConsentCaptured | bit | none |
| ncsau_contact | lookup | none |
| ncsau_ConversationSummary | ntext | none |
| ncsau_EngagementStage | picklist | none |
| ncsau_EntryPage | nvarchar | none |
| ncsau_finalprograminterest | lookup | none |
| ncsau_FollowUpRecommended | bit | none |
| ncsau_initialprogram | lookup | none |
| ncsau_lead | lookup | none |
| ncsau_LeadCapturedAt | datetime | none |
| ncsau_LeadFormCompleted | bit | none |
| ncsau_LeadFormOffered | bit | none |
| ncsau_LeadFormOfferedAt | datetime | none |
| ncsau_Name | nvarchar | required |
| ncsau_Referrer | nvarchar | none |
| ncsau_Sentiment | picklist | none |
| ncsau_SessionEnd | datetime | none |
| ncsau_SessionStart | datetime | none |
| ncsau_SessionStatus | picklist | none |
| ncsau_TopicsDiscussed | ntext | none |
| ncsau_UTMCampaign | nvarchar | none |
| ncsau_UTMMedium | nvarchar | none |
| ncsau_UTMSource | nvarchar | none |

## ncsau_EngagementEvent

| Schema name | Type | Required |
|---|---|---|
| ncsau_CampaignMedium | nvarchar | none |
| ncsau_CampaignName | nvarchar | none |
| ncsau_CampaignSource | nvarchar | none |
| ncsau_chatsession | lookup | none |
| ncsau_contact | lookup | none |
| ncsau_EventMetadata | ntext | none |
| ncsau_EventSource | picklist | none |
| ncsau_EventTimestamp | datetime | none |
| ncsau_EventType | picklist | none |
| ncsau_lead | lookup | none |
| ncsau_Name | nvarchar | required |
| ncsau_PageURL | nvarchar | none |
| ncsau_program | lookup | none |

## ncsau_Program

| Schema name | Type | Required |
|---|---|---|
| ncsau_AISearchKey | nvarchar | none |
| ncsau_Description | ntext | none |
| ncsau_Duration | nvarchar | none |
| ncsau_Name | nvarchar | required |
| ncsau_NextIntake | datetime | none |
| ncsau_ProgramCode | nvarchar | required |
| ncsau_ProgramImage | image | none |
| ncsau_ProgramStatus | picklist | required |
| ncsau_ProgramType | picklist | required |
| ncsau_ProgramURL | nvarchar | none |
| ncsau_School | picklist | required |
| ncsau_StudyMode | picklist | none |

## ncsau_ProgramInterest

| Schema name | Type | Required |
|---|---|---|
| ncsau_AIConfidence | decimal | none |
| ncsau_contact | lookup | none |
| ncsau_FirstIdentified | datetime | none |
| ncsau_IntendedIntake | datetime | none |
| ncsau_InterestLevel | picklist | none |
| ncsau_LastDiscussed | datetime | none |
| ncsau_lead | lookup | none |
| ncsau_Name | nvarchar | required |
| ncsau_PrimaryInterest | bit | none |
| ncsau_program | lookup | none |
| ncsau_Source | picklist | none |
| ncsau_studypreference | picklist | none |

## ncsau_RecruitmentFollowup

| Schema name | Type | Required |
|---|---|---|
| ncsau_CompletedDate | datetime | none |
| ncsau_DueDate | datetime | none |
| ncsau_FollowUpStatus | picklist | none |
| ncsau_FollowUpType | picklist | none |
| ncsau_Lead | lookup | none |
| ncsau_Name | nvarchar | required |
| ncsau_NextAction | ntext | none |
| ncsau_Notes | ntext | none |
| ncsau_Outcome | picklist | none |
| ncsau_program | lookup | none |
| ncsau_RecruitmentAdviser | lookup | none |

## new_Enquiry

| Schema name | Type | Required |
|---|---|---|
| new_Description | nvarchar | none |
| new_Mobile | nvarchar | none |
| new_Name | nvarchar | required |
| new_StudentEmail | nvarchar | none |
| new_StudentName | nvarchar | none |
| new_Subject | nvarchar | none |

## new_StudentIntake

| Schema name | Type | Required |
|---|---|---|
| new_AssessmentComments | ntext | none |
| new_AssessmentStatus | picklist | none |
| new_caseid | lookup | none |
| new_ChannelofOrigin | picklist | none |
| new_ConverttoCase | bit | none |
| new_Details | ntext | required |
| new_firstname | nvarchar | none |
| new_issubmitanonymously | bit | none |
| new_RequestID | nvarchar | none |
| new_RequestSubType | picklist | none |
| new_RequestType | picklist | required |
| new_StageName | picklist | none |
| new_Student | lookup | none |
| new_Studentemail | nvarchar | none |
| new_StudentMobileNo | nvarchar | none |
| new_Studentname2 | nvarchar | none |
| new_Subject | nvarchar | required |
| new_Uploadedevidencereviewed | bit | none |

## Global choices

- **ncsau_engagementstage**: 100000000 Browsing, 100000001 Exploring, 100000002 Considering, 100000003 Ready, 100000004 Captured
- **ncsau_leadcapturemethod**: 212480000 AI Chat, 212480001 Website Form, 212480002 Recruitment Adviser, 212480003 Campaign, 212480004 Import
- **ncsau_programtype**: 100000000 Foundation, 100000001 Diploma, 100000002 Pathway, 100000003 Academic English, 100000004 Pre-Master's, 100000005 Professional Development
- **ncsau_prospectpersona**: 100000000 School Completer, 100000001 Early-Career Explorer, 100000002 Career Transitioner, 100000003 Professional Upskiller, 100000004 International Prospect, 100000005 Parent / Supporter, 100000006 Unknown
- **ncsau_recruitmentpriority**: 212480000 Low, 212480001 Normal, 212480002 High
- **ncsau_school**: 100000000 School of Digital Futures, 100000001 School of Business and Enterprise, 100000002 College Foundation Centre, 100000003 Academic Language Centre, 100000004 Postgraduate Pathways, 212480001 School of Law and Medicine
- **ncsau_studypreference**: 212480000 On-campus, 212480001 Online, 212480002 Blended, 212480003 Undecided
- **new_casesubtype**: 100000000 Admissions, 100000001 Enrollment, 100000002 Fees, 100000003 Timetable, 100000004 Visa, 100000005 Teaching, 100000006 Assessment Process, 100000007 Behaviour, 100000008 Admin, 100000009 Result Review, 100000010 Special Consideration, 100000011 At Risk , 100000012 Exclusion, 100000013 Re-admission, 100000014 Disability, 100000015 Temporary Condition, 100000016 Exam Adjustment, 100000017 Mental Health, 100000018 Crisis, 100000019 Housing, 100000020 Personal Safety, 100000021 Academic Integrity, 100000022 Staff Conduct, 100000023 Whistleblowing, 100000024 Others
- **new_casetype**: 100000000 Enquiry or Question, 100000001 Complaint, 100000002 Appeal, 100000003 Assessment or Results, 100000004 Academic Progression, 100000005 Accessibility / Support, 100000006 Wellbeing or Safety, 100000007 Report Misconduct or Concern, 100000008 Something Else / Not Sure, 100000009 Anonymous report
