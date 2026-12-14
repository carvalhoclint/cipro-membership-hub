global with sharing class CIProIntake implements Messaging.InboundEmailHandler {
    private static final String TITLE = '[CIPro TEST] Contact Us message for Toastmasters CIPro Club';
    global Messaging.InboundEmailResult handleInboundEmail(Messaging.InboundEmail mail, Messaging.InboundEnvelope env) {
        Messaging.InboundEmailResult result = new Messaging.InboundEmailResult();
        result.success = false;
        result.message = 'CIPro test rejected. Check the fixture and service configuration.';
        if (env == null || String.isBlank(env.fromAddress) ||
            !UserInfo.getUserEmail().equalsIgnoreCase(env.fromAddress) ||
            mail == null || mail.subject != TITLE || String.isBlank(mail.plainTextBody) ||
            mail.plainTextBody.length() > 3000) return result;
        List<String> lines = mail.plainTextBody.trim().split('\\r?\\n');
        if (lines.size() < 4 || lines[0].trim() != 'Name: Sam Example' ||
            !lines[1].startsWith('Email: ') || lines[2].trim() != 'Test consent: Yes' ||
            !lines[3].startsWith('Message:')) return result;
        String address = lines[1].substring(7).trim().toLowerCase();
        if (!Pattern.matches('sam[0-9]{0,4}@example[.]org',address)) return result;
        // A single transaction keeps a failed Task insert from leaving an orphan Lead.
        List<Lead> existing = [SELECT Id FROM Lead WHERE CIPro_Key__c = :address LIMIT 1];
        if (existing.isEmpty()) {
            Lead guest = new Lead(FirstName='Sam', LastName='Example', Email=address,
                Company='CIPro Toastmasters', CIPro_Key__c=address);
            insert guest;
            insert new Task(WhoId=guest.Id, Subject='Review CIPro guest inquiry',
                ActivityDate=Date.today().addDays(1), OwnerId=UserInfo.getUserId(),
                Description='Check the original inquiry and confirm the meeting date before replying. Demo only.');
        }
        result.success = true;
        result.message = null;
        return result;
    }
}
