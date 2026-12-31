# Lead routing demo

A new lead should reach the right rep. If the company is already an account, that is the account owner. If not, it is the next rep on the lead's sales team. This Salesforce project does both, and writes the reason on every lead, routed or not.

![A gmail lead from a car dealer goes to the next Motor rep, with the reason and a call task](docs/lead-routing-demo.gif)

This is my first Apex project. The starter code was written with Claude. It's built for a free Developer Edition org, and all data is made up.

## What happens to a new lead

| The lead's email domain | Result |
|---|---|
| Matches one account | The account owner gets the lead, plus a task to call today |
| Matches two or more accounts | Owner unchanged. A person should pick, and the duplicate needs fixing |
| Matches one account whose owner is inactive | Owner unchanged |
| Matches no account | The next rep on the lead's team (Motor or Consumer Goods) gets it, plus a task to call today |
| Is missing, or is a shared provider such as gmail.com | Same: round robin on the lead's team |
| Matches no account, and the lead has no Vertical or the team has no active rep | Owner unchanged |

`Routing_Reason__c` says which of these happened, in plain words.

## Why each part is code or Flow

- **Apex for the matching.** It parses text, groups accounts by domain and handles 200 leads in one save with one query. Tests cover each outcome.
- **Apex for the round robin.** It locks the rep records while it picks, so two leads saved at the same moment can't take the same turn.
- **A record for each rep, not code.** Sales ops add, pause or move reps in the Routing Reps tab.
- **Flow for the call task.** One step, no logic. An admin can change the wording or the due date without a developer.

## What's in here

- `LeadTrigger` and `LeadRouter`: the routing rule. The trigger has one line; the class holds the logic.
- `AccountTrigger` and `CompanyDomain`: turn a website or an email into a plain domain, so both sides compare like for like.
- `RoundRobin` and the `Routing_Rep__c` object: who is next on each team. The lowest turn number goes next.
- `Lead_Tell_Account_Owner`: the Flow. It gives the call task to the lead's new owner.
- `Routing_Fields_Set_By_Router`: a validation rule. Only the router writes the three routing fields; to re-route, change the owner.
- `LeadRouterTest` and `RoundRobinTest`: 22 tests, including 200-lead batches.
- `Lead_Routing_Demo`: a permission set to see the router's fields, set a lead's Vertical and manage reps.

## Known limits

- It routes on create only. A lead whose email changes later isn't routed again.
- Subdomains don't match: `ana@es.acme.com` won't find `acme.com`.
- The list of shared mail providers is short and sits in the code. In a real org it belongs in custom metadata, so an admin can edit it.
- Salesforce runs lead assignment rules after this trigger. An active rule can change the owner again.
- The round robin counts turns, not workload. A rep with a full pipeline gets the same share until someone pauses them.
- The lead's Vertical must come from the form or the import. Nothing guesses it.
- If the Flow fails, the lead isn't saved. A production version needs a fault path.
