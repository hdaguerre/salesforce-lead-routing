/**
 * Hands leads that no account claimed to the next rep on their sales team.
 *
 * Each rep has a turn number. The lowest number on the team goes next (blank counts as lowest),
 * then gets the team's highest number plus one. That keeps the order fair across saves.
 *
 * "without sharing": the router must see every rep record, whoever creates the lead.
 */
public without sharing class RoundRobin {
    public static void assign(List<Lead> leads) {
        Set<String> teams = new Set<String>();
        for (Lead l : leads) {
            teams.add(l.Vertical__c);
        }
        teams.remove(null);
        if (teams.isEmpty()) {
            return;
        }

        Map<String, List<Routing_Rep__c>> queues = queuesByTeam(teams);
        Map<Id, Routing_Rep__c> taken = new Map<Id, Routing_Rep__c>();
        for (Lead l : leads) {
            if (l.Vertical__c == null) {
                continue; // no team to pick from, so the router's reason stands
            }
            Routing_Rep__c rep = nextRep(queues.get(l.Vertical__c));
            give(l, rep);
            if (rep != null) {
                taken.put(rep.Id, rep);
            }
        }
        // One update for the whole batch. Rep is a plain custom object, so saving it here is allowed.
        update taken.values();
    }

    // FOR UPDATE locks these reps until the save ends, so two saves at the same moment can't take
    // the same turn. Salesforce doesn't allow ORDER BY with a lock, so the sort happens in Apex.
    private static Map<String, List<Routing_Rep__c>> queuesByTeam(Set<String> teams) {
        Map<String, List<Routing_Rep__c>> queues = new Map<String, List<Routing_Rep__c>>();
        for (Routing_Rep__c r : [
            SELECT Id, Name, User__c, User__r.Name, Team__c, Last_Turn__c
            FROM Routing_Rep__c
            WHERE Team__c IN :teams AND Active__c = TRUE AND User__r.IsActive = TRUE
            WITH SYSTEM_MODE
            FOR UPDATE
        ]) {
            if (!queues.containsKey(r.Team__c)) {
                queues.put(r.Team__c, new List<Routing_Rep__c>());
            }
            queues.get(r.Team__c).add(r);
        }
        for (List<Routing_Rep__c> queue : queues.values()) {
            queue.sort(new ByTurn());
        }
        return queues;
    }

    /** Takes the first rep in line and moves them to the back. Null when the team has nobody. */
    @TestVisible
    private static Routing_Rep__c nextRep(List<Routing_Rep__c> queue) {
        if (queue == null || queue.isEmpty()) {
            return null;
        }
        Routing_Rep__c last = queue[queue.size() - 1];
        Decimal highest = last.Last_Turn__c == null ? 0 : last.Last_Turn__c;
        Routing_Rep__c rep = queue.remove(0);
        rep.Last_Turn__c = highest + 1;
        queue.add(rep);
        return rep;
    }

    private static void give(Lead l, Routing_Rep__c rep) {
        if (rep == null) {
            l.Routing_Reason__c = (l.Routing_Reason__c + ' And no active rep on the ' + l.Vertical__c + ' team.').left(255);
            return;
        }
        l.OwnerId = rep.User__c;
        l.Round_Robin_Rep__c = rep.Id;
        l.Routing_Reason__c = ('Round robin: no account match, so the next ' + l.Vertical__c + ' rep, ' + rep.User__r.Name + '.').left(255);
    }

    /** Lowest turn first, blank before any number. Ties go by name so the order never depends on the query. */
    private class ByTurn implements Comparator<Routing_Rep__c> {
        public Integer compare(Routing_Rep__c a, Routing_Rep__c b) {
            if (a.Last_Turn__c == b.Last_Turn__c) {
                return a.Name.compareTo(b.Name);
            }
            if (a.Last_Turn__c == null) {
                return -1;
            }
            if (b.Last_Turn__c == null) {
                return 1;
            }
            return a.Last_Turn__c < b.Last_Turn__c ? -1 : 1;
        }
    }
}
