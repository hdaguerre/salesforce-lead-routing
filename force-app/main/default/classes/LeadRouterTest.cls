/**
 * Tests create their own records and can't see the org's data. Everything rolls back afterwards.
 * The call-task checks also cover the Flow, so the Flow must be active.
 */
@IsTest
private class LeadRouterTest {
    private static final String DOMAIN = 'northwind-test.example.com';

    @IsTest
    static void readsTheDomainFromAnEmail() {
        Assert.areEqual('acme.com', CompanyDomain.fromEmail(' Ana@ACME.com '), 'Case and spaces are ignored');
        Assert.isNull(CompanyDomain.fromEmail('ana@gmail.com'), 'Shared mail providers are not companies');
        Assert.isNull(CompanyDomain.fromEmail('not an email'), 'No @ means no domain');
        Assert.isNull(CompanyDomain.fromEmail(null), 'Blank is allowed');
    }

    @IsTest
    static void readsTheDomainFromAWebsite() {
        Assert.areEqual('acme.com', CompanyDomain.fromWebsite('https://www.Acme.com/es/contact?x=1'), 'Full address');
        Assert.areEqual('acme.com', CompanyDomain.fromWebsite('acme.com:8080'), 'Bare domain with a port');
        Assert.isNull(CompanyDomain.fromWebsite('coming soon'), 'Text that is not a site');
        Assert.isNull(CompanyDomain.fromWebsite(null), 'Blank is allowed');
    }

    @IsTest
    static void accountDomainFollowsTheWebsite() {
        Account a = newAccount('Northwind Test');
        save(new List<Account>{ a });
        Assert.areEqual(DOMAIN, domainOf(a), 'Set on insert');

        a.Website = 'https://renamed-test.example.com';
        Test.startTest();
        update a;
        Test.stopTest();
        Assert.areEqual('renamed-test.example.com', domainOf(a), 'Updated with the website');
    }

    @IsTest
    static void oneMatchingAccountRoutesTheLeadAndCreatesACallTask() {
        Account a = newAccount('Northwind Test');
        save(new List<Account>{ a });

        Test.startTest();
        Lead saved = saveLead('ana@' + DOMAIN);
        Test.stopTest();

        Assert.areEqual(a.Id, saved.Matched_Account__c, saved.Routing_Reason__c);
        List<Task> tasks = [SELECT OwnerId FROM Task WHERE WhoId = :saved.Id];
        Assert.areEqual(1, tasks.size(), 'The Flow creates one call task');
        Assert.areEqual(saved.OwnerId, tasks[0].OwnerId, 'The task goes to the account owner, who now owns the lead');
    }

    @IsTest
    static void twoAccountsWithTheSameDomainAreLeftToAPerson() {
        save(new List<Account>{ newAccount('Northwind Test'), newAccount('Northwind Test Iberia') });

        Test.startTest();
        Lead saved = saveLead('ana@' + DOMAIN);
        Test.stopTest();

        Assert.isNull(saved.Matched_Account__c, 'A duplicate account must not be picked at random');
        Assert.isTrue(saved.Routing_Reason__c.contains('2 accounts'), saved.Routing_Reason__c);
        Assert.areEqual(0, [SELECT COUNT() FROM Task WHERE WhoId = :saved.Id], 'No match, no task');
    }

    @IsTest
    static void leadsWithNoAccountKeepTheirOwnerAndSayWhy() {
        Test.startTest();
        Lead unknown = saveLead('ana@unknown-test.example.com');
        Lead freeMail = saveLead('ana@gmail.com');
        Test.stopTest();

        Assert.areEqual(UserInfo.getUserId(), unknown.OwnerId, 'Owner unchanged');
        Assert.isTrue(unknown.Routing_Reason__c.contains('no account uses'), unknown.Routing_Reason__c);
        Assert.isTrue(freeMail.Routing_Reason__c.contains('no company email'), freeMail.Routing_Reason__c);
    }

    // The next two call the rule directly with records that exist only in memory. A free Developer
    // Edition org has few user licenses, so the tests don't try to create a second user.
    @IsTest
    static void theLeadGetsTheAccountOwner() {
        Id owner = '005000000000001';
        Lead l = new Lead();
        LeadRouter.decide(l, DOMAIN, new List<Account>{ inMemoryAccount(owner, true) });
        Assert.areEqual(owner, l.OwnerId, 'The account owner takes the lead');
    }

    @IsTest
    static void anInactiveOwnerDoesNotGetLeads() {
        Lead l = new Lead();
        LeadRouter.decide(l, DOMAIN, new List<Account>{ inMemoryAccount('005000000000001', false) });
        Assert.isNull(l.OwnerId, 'Owner untouched');
        Assert.isTrue(l.Routing_Reason__c.contains('inactive'), l.Routing_Reason__c);
    }

    // Admins can type into read-only fields on the form, so the router must overwrite whatever comes in.
    @IsTest
    static void valuesTypedIntoTheRoutingFieldsAreReplaced() {
        Account a = newAccount('Northwind Test');
        save(new List<Account>{ a });
        Routing_Rep__c typedRep = new Routing_Rep__c(Name = 'Typed', Team__c = 'Motor', User__c = UserInfo.getUserId());
        insert typedRep;

        Lead l = newLead('ana@' + DOMAIN);
        l.Routing_Reason__c = 'Typed by hand';
        l.Round_Robin_Rep__c = typedRep.Id;
        Test.startTest();
        save(new List<Lead>{ l });
        Test.stopTest();

        Lead saved = [SELECT Matched_Account__c, Round_Robin_Rep__c, Routing_Reason__c FROM Lead WHERE Id = :l.Id];
        Assert.areEqual(a.Id, saved.Matched_Account__c, saved.Routing_Reason__c);
        Assert.isNull(saved.Round_Robin_Rep__c, 'An account match uses no round robin turn');
        Assert.isTrue(saved.Routing_Reason__c.startsWith('Routed'), saved.Routing_Reason__c);
    }

    @IsTest
    static void theRoutingFieldsCannotBeEditedAfterwards() {
        Lead saved = saveLead('ana@unknown-test.example.com');
        saved.Routing_Reason__c = 'Changed by hand';

        Test.startTest();
        Database.SaveResult result = Database.update(saved, false);
        Test.stopTest();

        Assert.isFalse(result.isSuccess(), 'Only the router writes these fields');
        Assert.isTrue(result.getErrors()[0].getMessage().contains('router'), result.getErrors()[0].getMessage());
    }

    // Salesforce allows 100 queries per transaction. One query per lead would fail this test.
    @IsTest
    static void twoHundredLeadsAreRoutedAtOnce() {
        save(new List<Account>{ newAccount('Northwind Test') });
        List<Lead> leads = new List<Lead>();
        for (Integer i = 0; i < 200; i++) {
            leads.add(newLead('person' + i + '@' + DOMAIN));
        }

        Test.startTest();
        save(leads);
        Test.stopTest();

        Assert.areEqual(200, [SELECT COUNT() FROM Lead WHERE Matched_Account__c != null], 'All routed');
        Assert.areEqual(200, [SELECT COUNT() FROM Task WHERE WhoId IN :leads], 'One call task each');
    }

    private static Account newAccount(String name) {
        return new Account(Name = name, Website = 'https://www.' + DOMAIN);
    }

    private static Account inMemoryAccount(Id owner, Boolean active) {
        return new Account(
            Id = '001000000000001',
            Name = 'Northwind Test',
            OwnerId = owner,
            Owner = new User(IsActive = active)
        );
    }

    private static Lead newLead(String email) {
        return new Lead(LastName = email.substringBefore('@'), Company = 'Northwind Test', Email = email);
    }

    private static Lead saveLead(String email) {
        Lead l = newLead(email);
        save(new List<Lead>{ l });
        return [SELECT OwnerId, Matched_Account__c, Routing_Reason__c FROM Lead WHERE Id = :l.Id];
    }

    private static String domainOf(Account a) {
        return [SELECT Company_Domain__c FROM Account WHERE Id = :a.Id].Company_Domain__c;
    }

    // Test records look alike on purpose, so the org's duplicate rules are told to let them through.
    private static void save(List<SObject> records) {
        Database.DMLOptions options = new Database.DMLOptions();
        options.DuplicateRuleHeader.allowSave = true;
        options.OptAllOrNone = true;
        Database.insert(records, options);
    }
}
