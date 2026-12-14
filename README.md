# CIPro Membership Hub

A Salesforce Developer Edition project for tracking guest inquiries, meeting visits and membership follow-up at a Toastmasters club.

A club officer needs to know who asked about a meeting, whether they attended and who owes them a reply. CIPro uses a Lead for each guest and Tasks for the work an officer needs to do. The **CIPro Guest Journey** Path shows progress from first inquiry to membership.

> **Demo scope**  
> Both email handlers accept fictional test identities only. Keep live FreeToastHost and Gmail forwarding disabled. No part of this demo sends welcome emails or collects membership payments.

## How the pieces fit together

```mermaid
flowchart TD
    A[Simulated inquiry] --> B{Test handler}
    B --> C[CIProIntake]
    B --> D[CIProFTH]
    C --> E[Match Lead by guest key]
    D --> E
    E --> F[Create or reuse guest Lead]
    F --> G[Review inquiry task]
    F --> H[Officer records visit or attendance]
    H --> I[Before-save Flow sets stage and follow-up date]
    I --> J[After-save Flow calls CIProFollowUp]
    K[Optional daily overdue check] --> L[Check existing follow-up tasks]
    J --> L
    L --> M[Create or update officer task]
```

The intake handler owns the initial review task. The follow-up automation handles a separate task after attendance or when a follow-up becomes overdue. A guest can have both tasks for different reasons.

## Run the demo

Use a dedicated [Developer Edition org](https://developer.salesforce.com/free-trials) with Leads, Tasks and Path enabled. Install the [Salesforce CLI](https://developer.salesforce.com/tools/salesforcecli). Run these commands from the project root. If you already connected `cipro-dev`, skip the login command.

```bash
sf org login web --alias cipro-dev --set-default
sf data query -o cipro-dev -q "SELECT Id, Name, OrganizationType FROM Organization"
```

Compare the returned ID with **Setup → Company Information** before deploying. Validate the full project first.

```bash
sf project deploy start -o cipro-dev --source-dir force-app --dry-run --test-level RunSpecifiedTests --tests CIProIntakeTest --tests CIProFTHTest --tests CIProFollowUpTest --wait 15
```

After validation succeeds, deploy and assign the permission sets to the demo user. Skip assignments the user already has.

```bash
sf project deploy start -o cipro-dev --source-dir force-app --test-level RunSpecifiedTests --tests CIProIntakeTest --tests CIProFTHTest --tests CIProFollowUpTest --wait 15
sf org assign permset -o cipro-dev --name CIPro_Admin
sf org assign permset -o cipro-dev --name CIPro_Guest_Tracking
sf apex run -o cipro-dev --file demo.apex
sf org open -o cipro-dev --path '/lightning/o/Lead/list?filterName=CIPro_Guests'
```

The [demo](demo.apex) submits the same inquiry twice. Look for **PASS** and one Sam Example Lead with one **Review CIPro guest inquiry** task due tomorrow. This exercise runs without an email service. If Salesforce reports an unknown guest key field after deployment, verify the user's `CIPro_Admin` assignment and field access.

In the App Launcher, open **CIPro Membership Hub**. If the custom page is missing, activate **CIPro Guest Record Page** as the Lead app default for this app in Lightning App Builder. Check that **CIPro Guest Journey** is active in Path Settings.

## Try the guest journey

| Officer action | Expected behaviour |
| --- | --- |
| Create a keyed Lead with no stage or dates | The stage starts at New Inquiry. Save an older blank demo record to trigger the Flow. |
| Reply to the guest | Set Contacted manually. |
| Enter a scheduled visit | The stage advances to Visit Scheduled. |
| Record first attendance | The stage advances to Attended. A blank follow-up date defaults to the next calendar day. |
| Set Application Pending | Earlier visit milestones preserve that stage. |
| Enter membership start | The stage advances to Joined unless the guest is Closed. Salesforce Lead conversion remains a separate step. |
| Mark the guest Closed | The Flow preserves Closed. The task service stops reminders but leaves open tasks for officer review. |

## Test FreeToastHost-style intake

The [original handler](force-app/main/default/classes/CIProIntake.cls) accepts [sample.txt](sample.txt) with the subject `[CIPro TEST] Contact Us message for Toastmasters CIPro Club`. It ignores all subsequent submissions for the same address. Its consent marker is fictional.

The [second handler](force-app/main/default/classes/CIProFTH.cls) accepts a numbered test subject and plain-text contact form fields. It can distinguish a repeat delivery from a new question.

1. In **Setup → Email Services**, create a service for `CIProFTH`. Disable attachments, enable advanced email security and restrict senders to your verified test address.
2. Create an active address with the same sender restriction. Use the matching Salesforce user as context user. Keep the generated service address private.
3. Send this fictional example as plain text from that address to the service. Disable automatic signatures.

**Subject**

```text
[CIPro TEST 6101] Contact Us message for Toastmasters CIPro Club
```

**Body**

```text
Name: Sam Example
Email: sam61@example.org
How did you hear about us: YouTube
Message: Can I attend as an observer?
```

Send the same message again. Expect one task ending in **#6101**. Change the ID to **6102** and ask a different question. Expect a second review task on the same Lead. Disable the service after testing.

The handler accepts Sam Example with one to four digits after `sam` at `example.org`. It checks the envelope sender against the context user's email. It recognizes common forwarded subject prefixes but forwarding can change the sender. It does not store the phone number or message body. Duplicate detection depends on the Lead and task subject, so editing or deleting that task can defeat replay detection.

## Data model

| Lead field | Purpose |
| --- | --- |
| `CIPro_Key__c` | Unique external ID based on the normalized test email. Scopes CIPro automation. |
| `CIPro_Guest_Stage__c` | Guest journey picklist independent of standard Lead Status |
| `CIPro_Referral__c` | Discovery source, such as YouTube or a member referral |
| `CIPro_Visit__c` | Scheduled visit date |
| `CIPro_Attended__c` | First attendance date |
| `CIPro_Follow_Up__c` | Next follow-up date |
| `CIPro_Joined__c` | Membership start date |

Tasks link to Leads through `WhoId`. The [permission sets](force-app/main/default/permissionsets) separate app and guest key access from editing the lifecycle fields.

## Automation inventory

| Component | Responsibility |
| --- | --- |
| [Guest Milestones](force-app/main/default/flows/CIPro_Guest_Stage.flow-meta.xml) | Before-save Flow applies milestone precedence and calculates the first follow-up date. |
| [Guest Tasks](force-app/main/default/flows/CIPro_Guest_Tasks.flow-meta.xml) | After-save Flow passes eligible Lead IDs to Apex. |
| [CIProFollowUp](force-app/main/default/classes/CIProFollowUp.cls) | Reuses open follow-up tasks, checks completed work and sets high-priority reminders for overdue follow-ups on user-owned Leads. |
| [Guest Journey](force-app/main/default/pathAssistants/CIPro_Guest_Journey.pathAssistant-meta.xml) | Guides officers through the stage-specific fields on the [Lead record page](force-app/main/default/flexipages/CIPro_Guest_Record_Page.flexipage-meta.xml). |

The optional overdue job scans up to 200 Leads per run. Check **Setup → Scheduled Jobs** before scheduling `CIProFollowUp` daily at 8 AM in the scheduling user's time zone. Deploying the class alone does not schedule it. A task reminder depends on the user's Salesforce notification settings.

## Roadmap

- Track recurring meetings and attendance beyond the first visit.
- Map membership details during Lead conversion and test existing Contact matches.
- Report on inquiry response time, visit rates and guest-to-member conversion.
- Before live use, confirm production licensing and club approval, define consent and retention rules, and add durable message IDs, error monitoring and a manual review process.

Keep Salesforce authentication files, guest exports and real email samples out of Git.
