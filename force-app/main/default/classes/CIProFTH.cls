global with sharing class CIProFTH implements Messaging.InboundEmailHandler {
    global Messaging.InboundEmailResult handleInboundEmail(Messaging.InboundEmail mail, Messaging.InboundEnvelope env) {
        Messaging.InboundEmailResult r = new Messaging.InboundEmailResult();
        r.success=false;
        r.message='Rejected CIPro synthetic message. Check sender, test ID and plain text fields.';
        if(mail==null || env==null || String.isBlank(env.fromAddress) ||
           !UserInfo.getUserEmail().equalsIgnoreCase(env.fromAddress) ||
           String.isBlank(mail.subject) || String.isBlank(mail.plainTextBody) ||
           mail.plainTextBody.length()>12000 || mail.plainTextBodyIsTruncated==true) return r;
        Matcher header=Pattern.compile('(?i)^(?:(?:fw|fwd): *)?\\[CIPro TEST ([0-9]{4,8})\\] Contact Us message for Toastmasters CIPro Club$').matcher(mail.subject.trim());
        if(!header.matches()) return r;
        String ticket=header.group(1);
        Map<String,String> fields=new Map<String,String>();
        Boolean reading=false;
        Boolean hasText=false;
        for(String raw : mail.plainTextBody.split('\\r?\\n')){
            String line=raw.trim().replaceFirst('^>+ *','');
            if(line.startsWith('---') && reading) break;
            Integer sep=line.indexOf(':');
            if(sep>0){
                String key=line.substring(0,sep).trim().toLowerCase();
                if(new Set<String>{'name','email','how did you hear about us','message'}.contains(key)){
                    if(fields.containsKey(key)) return r;
                    fields.put(key,line.substring(sep+1).trim());
                    reading=key=='message';
                    if(reading && !String.isBlank(fields.get(key))) hasText=true;
                    continue;
                }
            }
            if(reading && !String.isBlank(line)) hasText=true;
        }
        if(!hasText || fields.get('name')!='Sam Example' || String.isBlank(fields.get('email'))) return r;
        String address=fields.get('email').toLowerCase();
        if(!Pattern.matches('sam[0-9]{1,4}@example[.]org',address)) return r;
        String source='Other';
        for(String item : new List<String>{'YouTube','Meetup','Google','Toastmasters International','Member Referral'})
            if(item==fields.get('how did you hear about us')) source=item;
        List<Lead> existing=[SELECT Id,IsConverted,CIPro_Guest_Stage__c FROM Lead WHERE CIPro_Key__c=:address LIMIT 1 FOR UPDATE];
        Id guestId;
        if(existing.isEmpty()){
            Lead guest=new Lead(FirstName='Sam',LastName='Example',Company='CIPro Toastmasters',
                Email=address,CIPro_Key__c=address,CIPro_Referral__c=source,CIPro_Guest_Stage__c='New Inquiry');
            insert guest;
            guestId=guest.Id;
        } else {
            Lead guest=existing[0];
            if(guest.IsConverted || guest.CIPro_Guest_Stage__c=='Closed' || guest.CIPro_Guest_Stage__c=='Joined') return r;
            guestId=guest.Id;
        }
        String title='Review CIPro guest inquiry #'+ticket;
        if([SELECT count() FROM Task WHERE WhoId=:guestId AND Subject=:title]==0){
            insert new Task(WhoId=guestId,Subject=title,ActivityDate=Date.today().addDays(1),
                OwnerId=UserInfo.getUserId(),Description='Synthetic FreeToastHost test. Review the original message in the test inbox.');
        }
        r.success=true;
        r.message=null;
        return r;
    }
}
