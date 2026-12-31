// Keeps Company_Domain__c in step with Website, so the lead router can search an indexed field.
trigger AccountTrigger on Account(before insert, before update) {
    for (Account a : Trigger.new) {
        a.Company_Domain__c = CompanyDomain.fromWebsite(a.Website);
    }
}
