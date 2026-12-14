# CIPro guest intake • Developer Edition lab

Use only a fresh Salesforce Developer Edition with standard Leads and Tasks enabled. No Gmail, FreeToastHost credentials, paid connector or outbound email code required. Keep this project separate from Career Hub.

## Run on macOS
1. Create and verify a free org at https://developer.salesforce.com/free-trials and install Salesforce CLI from https://developer.salesforce.com/tools/salesforcecli if needed.
2. Extract the ZIP. Open Terminal in the CIPro folder and run `bash setup.sh` first, then `bash deploy.sh`. Log in as the new org administrator. Setup assigns cipro-dev and sets the project default only. Deployment is optional. Confirm the org ID in Setup > Company Information before typing CIPRO.
3. The script deploys one unique Lead field and two Apex classes with tests. It then runs demo.apex twice through the handler in one transaction. Look for PASS and search Leads for Sam Example. Open Activity to verify one task, Review CIPro guest inquiry, due tomorrow. A failed assertion rolls back the demo transaction. The deployed metadata remains.
4. To repeat without another deployment run `sf apex run --file demo.apex --target-org cipro-dev`.

## Optional inbound email test
Setup > Email Services > New Email Service. Name it CIProDemo, select CIProIntake, allow no attachments, enable advanced email security and restrict Accept Email From to your verified test user email. Activate and save. Create an active email address with that user as context user and the same sender restriction. Keep the generated address private. Use a dedicated test sender with matching envelope address. Forwarders or aliases may change it.

Send plain text directly to the generated address using this exact subject

    [CIPro TEST] Contact Us message for Toastmasters CIPro Club

Copy sample.txt as the body, changing sam@example.org to sam2@example.org for a fresh test. Disable signatures. Check the Lead and Task, then send again. Expect one Lead and one Task for that address. Disable the service after testing.

## Scope
This is a simulator for the Salesforce end of a FreeToastHost workflow. It accepts only Sam Example with sam plus zero to four digits at example.org and a synthetic consent marker. The marker is not evidence of consent. No message content is saved. A repeat address is ignored even for a new question. Due tomorrow is a calendar date, not an exact 24-hour deadline. Standard Salesforce duplicate rules or custom automation may block inserts. Inspect the Apex test failure or debug log before retrying. Never disable duplicate protections to run the demo.

Before live use, validate redacted real message formats, choose an approved production environment, implement consent review and per-message replay tracking, and agree on access, retention and failure handling. Do not forward guest email to this lab.

Reference https://help.salesforce.com/s/articleView?id=code_email_services_editing.htm&type=5
