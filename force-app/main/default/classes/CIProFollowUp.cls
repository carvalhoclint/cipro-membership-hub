public with sharing class CIProFollowUp implements Schedulable {
    private static final String SUBJECT = 'CIPro guest follow-up';
    public class Input {
        @InvocableVariable(required=true)
        public Id leadId;
    }
    @InvocableMethod(label='Maintain CIPro follow-up tasks')
    public static void maintain(List<Input> requests) {
        Set<Id> ids = new Set<Id>();
        for (Input item : requests) ids.add(item.leadId);
        syncTasks(ids);
    }
    public void execute(SchedulableContext context) {
        Set<Id> ids = new Map<Id,Lead>([
            SELECT Id FROM Lead WHERE CIPro_Key__c != null AND IsConverted=false
            AND CIPro_Follow_Up__c < TODAY AND CIPro_Guest_Stage__c NOT IN ('Joined','Closed')
            LIMIT 200
        ]).keySet();
        if (!ids.isEmpty()) syncTasks(ids);
    }
    private static void syncTasks(Set<Id> ids) {
        List<Lead> guests = [SELECT Id,OwnerId,CIPro_Attended__c,CIPro_Follow_Up__c,CIPro_Guest_Stage__c
            FROM Lead WHERE Id IN :ids AND CIPro_Key__c != null AND IsConverted=false FOR UPDATE];
        Map<Id,Task> openTasks = new Map<Id,Task>();
        Map<Id,Date> finished = new Map<Id,Date>();
        for (Task work : [SELECT Id,WhoId,OwnerId,IsClosed,ActivityDate,Priority,IsReminderSet
            FROM Task WHERE WhoId IN :ids AND Subject=:SUBJECT ORDER BY CreatedDate ASC]) {
            if (work.IsClosed) finished.put(work.WhoId,work.ActivityDate);
            else openTasks.put(work.WhoId,work);
        }
        List<Task> changes = new List<Task>();
        for (Lead guest : guests) {
            Task work = openTasks.get(guest.Id);
            Date due = guest.CIPro_Follow_Up__c;
            if (due == null || guest.CIPro_Guest_Stage__c=='Joined' || guest.CIPro_Guest_Stage__c=='Closed') {
                if (work != null && work.IsReminderSet) {
                    work.IsReminderSet=false;
                    changes.add(work);
                }
                continue;
            }
            Boolean late = due < Date.today();
            if (work == null && (finished.get(guest.Id)==due || (!late && guest.CIPro_Attended__c==null))) continue;
            if (guest.OwnerId.getSObjectType()!=User.SObjectType) continue;
            if (work==null) work=new Task(WhoId=guest.Id,Subject=SUBJECT);
            Boolean changed = work.Id==null || work.ActivityDate!=due || work.OwnerId!=guest.OwnerId;
            if (!changed && (late ? work.Priority=='High' : (!work.IsReminderSet && work.Priority=='Normal'))) continue;
            work.OwnerId=guest.OwnerId;
            work.ActivityDate=due;
            work.Priority=late ? 'High' : 'Normal';
            work.IsReminderSet=late;
            if (late) work.ReminderDateTime=System.now().addMinutes(10);
            changes.add(work);
        }
        if (!changes.isEmpty()) upsert changes;
    }
}
