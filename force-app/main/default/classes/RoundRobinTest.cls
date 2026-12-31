/**
 * Round robin for leads that no account claimed.
 * A free Developer Edition org has few user licenses, so every test rep points at the running user.
 * The tests tell reps apart by Round_Robin_Rep__c, not by owner.
 */
@IsTest
private class RoundRobinTest {
    @IsTest
    static void theRepWhoWaitedLongestGoesNextAndTurnsRotate() {
        Routing_Rep__c ana = rep('Ana', 'Motor', 5);
        Routing_Rep__c ben = rep('Ben', 'Motor', null); // never had a lead, so goes first
        Routing_Rep__c cris = rep('Cris', 'Motor', 7);
        insert new List<Routing_Rep__c>{ ana, ben, cris };

        List<Lead> leads = new List<Lead>();
        for (Integer i = 0; i < 4; i++) {
            leads.add(gmailLead('Motor', i));
        }
        Test.startTest();
        insert leads;
        Test.stopTest();

        Assert.areEqual(
            new List<Id>{ ben.Id, ana.Id, cris.Id, ben.Id },
            repsOf(leads),
            'Order: blank turn, then lowest turn, then back to the start'
        );
        Assert.areEqual(11, [SELECT Last_Turn__c FROM Routing_Rep__c WHERE Id = :ben.Id].Last_Turn__c, 'Ben took turns 8 and 11');
    }

    @IsTest
    static void turnsCarryOverToTheNextSave() {
        Routing_Rep__c ana = rep('Ana', 'Motor', null);
        Routing_Rep__c ben = rep('Ben', 'Motor', null);
        insert new List<Routing_Rep__c>{ ana, ben };

        Test.startTest();
        Lead first = gmailLead('Motor', 1);
        insert first;
        Lead second = gmailLead('Motor', 2);
        insert second;
        Test.stopTest();

        List<Id> reps = repsOf(new List<Lead>{ first, second });
        Assert.areNotEqual(reps[0], reps[1], 'The second lead goes to the other rep');
    }

    @IsTest
    static void eachTeamHasItsOwnTurns() {
        Routing_Rep__c motor = rep('Motor Rep', 'Motor', null);
        Routing_Rep__c goods = rep('Goods Rep', 'Consumer Goods', null);
        insert new List<Routing_Rep__c>{ motor, goods };

        Test.startTest();
        Lead carDealer = gmailLead('Motor', 1);
        Lead shop = gmailLead('Consumer Goods', 2);
        insert new List<Lead>{ carDealer, shop };
        Test.stopTest();

        Assert.areEqual(new List<Id>{ motor.Id, goods.Id }, repsOf(new List<Lead>{ carDealer, shop }), 'Each lead stays in its vertical');
    }

    @IsTest
    static void pausedRepsAreSkipped() {
        Routing_Rep__c paused = rep('Paused', 'Motor', null);
        paused.Active__c = false;
        Routing_Rep__c working = rep('Working', 'Motor', 99);
        insert new List<Routing_Rep__c>{ paused, working };

        Test.startTest();
        Lead l = gmailLead('Motor', 1);
        insert l;
        Test.stopTest();

        Assert.areEqual(working.Id, repsOf(new List<Lead>{ l })[0], 'Only active reps take turns');
    }

    @IsTest
    static void aTeamWithNoRepSaysSo() {
        Test.startTest();
        Lead l = gmailLead('Motor', 1);
        insert l;
        Test.stopTest();

        Lead saved = reload(l);
        Assert.areEqual(UserInfo.getUserId(), saved.OwnerId, 'Owner unchanged');
        Assert.isNull(saved.Round_Robin_Rep__c, 'No rep');
        Assert.isTrue(saved.Routing_Reason__c.contains('no active rep on the Motor team'), saved.Routing_Reason__c);
    }

    @IsTest
    static void aLeadWithNoVerticalKeepsTheOldReason() {
        insert rep('Ana', 'Motor', null);

        Test.startTest();
        Lead l = gmailLead(null, 1);
        insert l;
        Test.stopTest();

        Lead saved = reload(l);
        Assert.isNull(saved.Round_Robin_Rep__c, 'No vertical, no team to pick from');
        Assert.isTrue(saved.Routing_Reason__c.startsWith('Not routed: no company email'), saved.Routing_Reason__c);
    }

    // Found in the demo: a lead with no Vertical saved next to leads with one said "the null team".
    @IsTest
    static void aLeadWithNoVerticalInAMixedBatchKeepsTheOldReason() {
        insert rep('Ana', 'Motor', null);

        Test.startTest();
        Lead withTeam = gmailLead('Motor', 1);
        Lead withoutTeam = gmailLead(null, 2);
        insert new List<Lead>{ withTeam, withoutTeam };
        Test.stopTest();

        Lead saved = reload(withoutTeam);
        Assert.isNull(saved.Round_Robin_Rep__c, 'No vertical, no team to pick from');
        Assert.isFalse(saved.Routing_Reason__c.contains('team'), saved.Routing_Reason__c);
        String reason = reload(withTeam).Routing_Reason__c;
        Assert.isTrue(reason.contains(UserInfo.getName()), 'The reason names the person, not the rep record: ' + reason);
    }

    @IsTest
    static void anAccountMatchWinsOverTheRoundRobin() {
        Routing_Rep__c ana = rep('Ana', 'Motor', null);
        insert ana;
        insert new Account(Name = 'Ferris Test', Website = 'ferris-test.example.com');

        Test.startTest();
        Lead l = new Lead(LastName = 'Known', Company = 'Ferris', Email = 'eva@ferris-test.example.com', Vertical__c = 'Motor');
        insert l;
        Test.stopTest();

        Lead saved = reload(l);
        Assert.isNotNull(saved.Matched_Account__c, saved.Routing_Reason__c);
        Assert.isNull(saved.Round_Robin_Rep__c, 'The account owner keeps the relationship');
        Assert.isNull([SELECT Last_Turn__c FROM Routing_Rep__c WHERE Id = :ana.Id].Last_Turn__c, 'No turn used');
    }

    @IsTest
    static void duplicateAccountsStillWaitForAPerson() {
        insert rep('Ana', 'Motor', null);
        Database.DMLOptions options = new Database.DMLOptions();
        options.DuplicateRuleHeader.allowSave = true;
        Database.insert(
            new List<Account>{
                new Account(Name = 'Ferris Test', Website = 'ferris-test.example.com'),
                new Account(Name = 'Ferris Test Iberia', Website = 'ferris-test.example.com')
            },
            options
        );

        Test.startTest();
        Lead l = new Lead(LastName = 'Dupe', Company = 'Ferris', Email = 'eva@ferris-test.example.com', Vertical__c = 'Motor');
        insert l;
        Test.stopTest();

        Assert.isNull(reload(l).Round_Robin_Rep__c, 'A data problem is not hidden by handing the lead out');
    }

    @IsTest
    static void aRoundRobinLeadGetsACallTask() {
        insert rep('Ana', 'Motor', null);

        Test.startTest();
        Lead l = gmailLead('Motor', 1);
        insert l;
        Test.stopTest();

        List<Task> tasks = [SELECT OwnerId, Subject FROM Task WHERE WhoId = :l.Id];
        Assert.areEqual(1, tasks.size(), 'The Flow creates one call task');
        Assert.areEqual(reload(l).OwnerId, tasks[0].OwnerId, 'The task goes to the lead owner');
        Assert.isTrue(tasks[0].Subject.contains('Motor'), tasks[0].Subject);
    }

    // One query and one update for the whole batch, whatever its size.
    @IsTest
    static void twoHundredLeadsSplitEvenly() {
        Routing_Rep__c ana = rep('Ana', 'Motor', null);
        Routing_Rep__c ben = rep('Ben', 'Motor', null);
        insert new List<Routing_Rep__c>{ ana, ben };
        List<Lead> leads = new List<Lead>();
        for (Integer i = 0; i < 200; i++) {
            leads.add(gmailLead('Motor', i));
        }

        Test.startTest();
        insert leads;
        Test.stopTest();

        Assert.areEqual(100, [SELECT COUNT() FROM Lead WHERE Round_Robin_Rep__c = :ana.Id], 'Half each');
        Assert.areEqual(100, [SELECT COUNT() FROM Lead WHERE Round_Robin_Rep__c = :ben.Id], 'Half each');
    }

    private static Routing_Rep__c rep(String name, String team, Integer lastTurn) {
        return new Routing_Rep__c(Name = name, Team__c = team, User__c = UserInfo.getUserId(), Last_Turn__c = lastTurn);
    }

    // Free mail providers never match an account, so these leads always reach the round robin.
    private static Lead gmailLead(String vertical, Integer i) {
        return new Lead(LastName = 'Seller ' + i, Company = 'Seller ' + i, Email = 'seller' + i + '@gmail.com', Vertical__c = vertical);
    }

    private static Lead reload(Lead l) {
        return [SELECT OwnerId, Matched_Account__c, Round_Robin_Rep__c, Routing_Reason__c FROM Lead WHERE Id = :l.Id];
    }

    private static List<Id> repsOf(List<Lead> leads) {
        Map<Id, Lead> saved = new Map<Id, Lead>([SELECT Round_Robin_Rep__c FROM Lead WHERE Id IN :leads]);
        List<Id> reps = new List<Id>();
        for (Lead l : leads) {
            reps.add(saved.get(l.Id).Round_Robin_Rep__c);
        }
        return reps;
    }
}
