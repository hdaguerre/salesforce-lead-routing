/**
 * Gives a new lead to the person who already owns that company's account.
 *
 * It routes to the account owner only when exactly one account matches. When no account matches,
 * RoundRobin hands the lead to the next rep on its team. In every other case the lead keeps the
 * owner it came with. Routing_Reason__c always says why.
 *
 * "without sharing": the router has to see every account, including ones that the user or
 * integration creating the lead can't see. It returns nothing to that user except the match.
 */
public without sharing class LeadRouter {
    public static void route(List<Lead> leads) {
        // 1. Collect the domains first. A trigger can receive 200 leads at once.
        Set<String> domains = new Set<String>();
        for (Lead l : leads) {
            domains.add(CompanyDomain.fromEmail(l.Email));
        }
        domains.remove(null);

        // 2. One query for the whole batch, never one per lead.
        Map<String, List<Account>> accountsByDomain = findAccounts(domains);

        // 3. Decide each lead in memory. No save here: the trigger runs before the insert.
        List<Lead> unclaimed = new List<Lead>();
        for (Lead l : leads) {
            String domain = CompanyDomain.fromEmail(l.Email);
            List<Account> matches = accountsByDomain.get(domain);
            decide(l, domain, matches);
            // No account at all: hand it to the team. Duplicates and inactive owners still need a person.
            if (matches == null) {
                unclaimed.add(l);
            }
        }

        // 4. Leads no account claimed go to the next rep on their team.
        RoundRobin.assign(unclaimed);
    }

    private static Map<String, List<Account>> findAccounts(Set<String> domains) {
        Map<String, List<Account>> byDomain = new Map<String, List<Account>>();
        if (domains.isEmpty()) {
            return byDomain;
        }
        for (Account a : [
            SELECT Id, Name, OwnerId, Owner.IsActive, Company_Domain__c
            FROM Account
            WHERE Company_Domain__c IN :domains
            WITH SYSTEM_MODE
        ]) {
            if (!byDomain.containsKey(a.Company_Domain__c)) {
                byDomain.put(a.Company_Domain__c, new List<Account>());
            }
            byDomain.get(a.Company_Domain__c).add(a);
        }
        return byDomain;
    }

    /** The whole routing rule, with no query and no save, so a test can call it directly. */
    @TestVisible
    private static void decide(Lead l, String domain, List<Account> matches) {
        // Start clean: an admin can type into these fields on the form, and only the router decides them.
        l.Matched_Account__c = null;
        l.Round_Robin_Rep__c = null;
        if (domain == null) {
            l.Routing_Reason__c = 'Not routed: no company email domain.';
        } else if (matches == null) {
            l.Routing_Reason__c = 'Not routed: no account uses ' + domain + '.';
        } else if (matches.size() > 1) {
            l.Routing_Reason__c = 'Not routed: ' + matches.size() + ' accounts use ' + domain + '. A person should pick.';
        } else if (!matches[0].Owner.IsActive) {
            l.Routing_Reason__c = 'Not routed: the owner of ' + matches[0].Name + ' is inactive.';
        } else {
            l.Matched_Account__c = matches[0].Id;
            l.OwnerId = matches[0].OwnerId;
            l.Routing_Reason__c = 'Routed: ' + domain + ' belongs to ' + matches[0].Name + '.';
        }
        l.Routing_Reason__c = l.Routing_Reason__c.left(255);
    }
}
