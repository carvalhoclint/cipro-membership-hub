@IsTest private class CIProFTHTest {
    private static String body='Name: Sam Example\nEmail: sam62@example.org\nPhone: 416-555-0100\nHow did you hear about us: YouTube\nMessage:\nMay I observe?';
    private static Boolean sendTest(String prefix,String content,String sender){
        Messaging.InboundEmail m=new Messaging.InboundEmail();
        m.subject=prefix+' Contact Us message for Toastmasters CIPro Club';
        m.plainTextBody=content;
        Messaging.InboundEnvelope env=new Messaging.InboundEnvelope();
        env.fromAddress=sender;
        return new CIProFTH().handleInboundEmail(m,env).success;
    }
    @IsTest static void replayAndRepeat(){
        String sender=UserInfo.getUserEmail();
        System.assert(sendTest('[CIPro TEST 6101]',body,sender));
        System.assert(sendTest('Fwd: [CIPro TEST 6101]','---------- Forwarded message ---------\r\n> '+body.replace('\n','\r\n> '),sender));
        Lead guest=[SELECT Id,CIPro_Referral__c FROM Lead WHERE CIPro_Key__c='sam62@example.org'];
        System.assertEquals('YouTube',guest.CIPro_Referral__c);
        System.assertEquals(1,[SELECT count() FROM Task WHERE WhoId=:guest.Id]);
        System.assert(sendTest('[CIPro TEST 6102]',body.replace('May I observe?','When is the meeting?'),sender));
        System.assertEquals(2,[SELECT count() FROM Task WHERE WhoId=:guest.Id]);
        System.assertEquals(1,[SELECT count() FROM Lead WHERE CIPro_Key__c='sam62@example.org']);
    }
    @IsTest static void rejectInvalid(){
        String sender=UserInfo.getUserEmail();
        String tag='[CIPro TEST 6101]';
        System.assert(!sendTest('',body,sender));
        System.assert(!sendTest(tag,body,'wrong-'+sender));
        System.assert(!sendTest(tag,body.replace('example.org','example.net'),sender));
        System.assert(!sendTest(tag,body+'\nEmail: sam63@example.org',sender));
        System.assert(!sendTest(tag,body.replace('May I observe?',''),sender));
        System.assertEquals(0,[SELECT count() FROM Lead]);
    }
}
