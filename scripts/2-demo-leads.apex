// Creates made-up reps, accounts and leads, one lead per outcome.
// You own the accounts, so the matched lead and its call task land with you.
// Needs the two demo users, Laura Vidal and Marc Puig.
Database.DMLOptions options = new Database.DMLOptions();
options.DuplicateRuleHeader.allowSave = true; // two of the accounts are duplicates on purpose
options.OptAllOrNone = true;

Map<String, Id> users = new Map<String, Id>();
for (User u : [SELECT Id, FirstName FROM User WHERE Title = 'Demo sales rep' AND IsActive = true]) {
    users.put(u.FirstName, u.Id);
}
insert new List<Routing_Rep__c>{
    new Routing_Rep__c(Name = 'Routing Demo: Laura (Motor)', User__c = users.get('Laura'), Team__c = 'Motor'),
    new Routing_Rep__c(Name = 'Routing Demo: Marc (Motor)', User__c = users.get('Marc'), Team__c = 'Motor'),
    new Routing_Rep__c(Name = 'Routing Demo: Marc (Consumer Goods)', User__c = users.get('Marc'), Team__c = 'Consumer Goods')
};

Database.insert(
    new List<Account>{
        new Account(Name = 'Routing Demo Ferris', Website = 'https://www.ferris-demo.example.com'),
        new Account(Name = 'Routing Demo Calder', Website = 'https://calder-demo.example.com'),
        new Account(Name = 'Routing Demo Calder Iberia', Website = 'calder-demo.example.com/es')
    },
    options
);
Database.insert(
    new List<Lead>{
        new Lead(LastName = 'Routing Demo 1', Company = 'Ferris', Email = 'ana@ferris-demo.example.com', Vertical__c = 'Motor'),
        new Lead(LastName = 'Routing Demo 2', Company = 'Calder', Email = 'ben@calder-demo.example.com', Vertical__c = 'Motor'),
        new Lead(LastName = 'Routing Demo 3', Company = 'Autos Unknown', Email = 'eva@unknown-demo.example.com', Vertical__c = 'Motor'),
        new Lead(LastName = 'Routing Demo 4', Company = 'Free Mail Motors', Email = 'routing.demo4@gmail.com', Vertical__c = 'Motor'),
        new Lead(LastName = 'Routing Demo 5', Company = 'Free Mail Shop', Email = 'routing.demo5@gmail.com', Vertical__c = 'Consumer Goods'),
        new Lead(LastName = 'Routing Demo 6', Company = 'No Vertical Co', Email = 'routing.demo6@gmail.com')
    },
    options
);
