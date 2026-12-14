@IsTest private class CIProFollowUpTest {
    private static Lead guest() {
        Lead g = new Lead(LastName='Test',Company='CIPro lab',CIPro_Key__c='sam7@example.org');
        insert g;
        return g;
    }
    private static String stage(Id key) {
        return [SELECT CIPro_Guest_Stage__c FROM Lead WHERE Id=:key].CIPro_Guest_Stage__c;
    }
    @IsTest static void lifecycle() {
        Lead g=guest();
        System.assertEquals('New Inquiry',stage(g.Id));
        g.CIPro_Visit__c=Date.today(); update g;
        System.assertEquals('Visit Scheduled',stage(g.Id));
        g.CIPro_Attended__c=Date.today(); update g;
        System.assertEquals('Attended',stage(g.Id));
        g.CIPro_Guest_Stage__c='Application Pending'; update g;
        System.assertEquals('Application Pending',stage(g.Id));
        Task t=[SELECT ActivityDate FROM Task WHERE WhoId=:g.Id];
        System.assertEquals(Date.today().addDays(1),t.ActivityDate);
        g.CIPro_Joined__c=Date.today(); update g;
        System.assertEquals('Joined',stage(g.Id));
        System.assertEquals(1,[SELECT count() FROM Task WHERE WhoId=:g.Id]);
    }
    @IsTest static void overdue() {
        Lead g=guest();
        g.CIPro_Follow_Up__c=Date.today().addDays(-1); update g;
        new CIProFollowUp().execute(null);
        Task t=[SELECT Id,Priority,IsReminderSet FROM Task WHERE WhoId=:g.Id];
        System.assertEquals('High',t.Priority);
        System.assert(t.IsReminderSet);
        t.Status='Completed'; update t;
        new CIProFollowUp().execute(null);
        System.assertEquals(1,[SELECT count() FROM Task WHERE WhoId=:g.Id]);
    }
    @IsTest static void exclusions() {
        Lead g=guest();
        g.CIPro_Guest_Stage__c='Closed'; g.CIPro_Attended__c=Date.today(); update g;
        System.assertEquals('Closed',stage(g.Id));
        Lead other=new Lead(LastName='Other',Company='Unrelated'); insert other;
        System.assertEquals(null,stage(other.Id));
        System.assertEquals(0,[SELECT count() FROM Task]);
    }
}
