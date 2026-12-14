@IsTest
private class CIProIntakeTest {
    private static Boolean submit(String body, String sender) {
        Messaging.InboundEmail m = new Messaging.InboundEmail();
        m.subject = '[CIPro TEST] Contact Us message for Toastmasters CIPro Club';
        m.plainTextBody = body;
        Messaging.InboundEnvelope env = new Messaging.InboundEnvelope();
        env.fromAddress = sender;
        return new CIProIntake().handleInboundEmail(m,env).success;
    }
    @IsTest static void replay() {
        String body = 'Name: Sam Example\r\nEmail: SAM@example.org\r\nTest consent: Yes\r\nMessage: May I observe?';
        System.assert(submit(body,UserInfo.getUserEmail()));
        System.assert(submit(body,UserInfo.getUserEmail()));
        Lead guest = [SELECT Id,Email FROM Lead WHERE CIPro_Key__c='sam@example.org'];
        System.assertEquals('sam@example.org',guest.Email);
        List<Task> tasks = [SELECT ActivityDate FROM Task WHERE WhoId=:guest.Id];
        System.assertEquals(1,tasks.size());
        System.assertEquals(Date.today().addDays(1),tasks[0].ActivityDate);
    }
    @IsTest static void reject() {
        String body = 'Name: Sam Example\nEmail: sam@example.org\nTest consent: Yes\nMessage: Hello';
        String sender = UserInfo.getUserEmail();
        System.assert(!submit(body,'another-'+sender));
        System.assert(!submit(body.replace('Yes','No'),sender));
        System.assert(!submit(body.replace('example.org','example.net'),sender));
        System.assert(!submit('incomplete',sender));
        System.assert(!submit(null,sender));
        System.assertEquals(0,[SELECT count() FROM Lead]);
    }
}
