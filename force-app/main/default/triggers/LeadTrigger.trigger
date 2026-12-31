// Before insert: the lead isn't saved yet, so changing it here needs no second save.
trigger LeadTrigger on Lead(before insert) {
    LeadRouter.route(Trigger.new);
}
