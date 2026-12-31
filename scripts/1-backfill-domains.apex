// Fills Company_Domain__c on accounts that existed before the trigger did.
// Saving an account is enough: AccountTrigger does the work.
List<Account> accounts = [SELECT Id FROM Account WHERE Website != null AND Company_Domain__c = null LIMIT 2000];
Database.DMLOptions options = new Database.DMLOptions();
options.DuplicateRuleHeader.allowSave = true;
options.OptAllOrNone = false;
Integer failed = 0;
for (Database.SaveResult r : Database.update(accounts, options)) {
    if (!r.isSuccess()) {
        failed++;
        System.debug(LoggingLevel.ERROR, r.getErrors());
    }
}
System.debug(LoggingLevel.ERROR, 'BACKFILL: ' + accounts.size() + ' accounts read, ' + failed + ' failed.');
