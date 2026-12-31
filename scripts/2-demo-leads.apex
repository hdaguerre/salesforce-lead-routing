// Creates made-up reps, accounts and leads, one lead per outcome. All names, emails and sites are invented.
// You own the accounts, so the matched lead and its call task land with you.
// Needs the two demo users (Title 'Demo sales rep'): Laura Vidal and Marc Puig.
// Script 3 removes everything this creates, so keep its lists in step with this one.
Database.DMLOptions options = new Database.DMLOptions();
options.DuplicateRuleHeader.allowSave = true; // two of the accounts are duplicates on purpose
options.OptAllOrNone = true;

Map<String, Id> users = new Map<String, Id>();
for (User u : [SELECT Id, FirstName FROM User WHERE Title = 'Demo sales rep' AND IsActive = true]) {
    users.put(u.FirstName, u.Id);
}
insert new List<Routing_Rep__c>{
    new Routing_Rep__c(Name = 'Laura (Motor)', User__c = users.get('Laura'), Team__c = 'Motor'),
    new Routing_Rep__c(Name = 'Marc (Motor)', User__c = users.get('Marc'), Team__c = 'Motor'),
    new Routing_Rep__c(Name = 'Marc (Consumer Goods)', User__c = users.get('Marc'), Team__c = 'Consumer Goods')
};

Database.insert(
    new List<Account>{
        new Account(Name = 'Autos Ferrer', Website = 'https://www.autosferrer.example.com'),
        new Account(Name = 'Grupo Calder', Website = 'https://grupocalder.example.com'),
        new Account(Name = 'Grupo Calder Iberia', Website = 'grupocalder.example.com/es')
    },
    options
);
Database.insert(
    new List<Lead>{
        new Lead(FirstName = 'Lucía', LastName = 'Ferrer', Company = 'Autos Ferrer', Email = 'lucia@autosferrer.example.com', Vertical__c = 'Motor'),
        new Lead(FirstName = 'Pablo', LastName = 'Ruiz', Company = 'Grupo Calder', Email = 'pablo@grupocalder.example.com', Vertical__c = 'Motor'),
        new Lead(FirstName = 'Eva', LastName = 'Soler', Company = 'Talleres Soler', Email = 'eva@tallerssoler.example.com', Vertical__c = 'Motor'),
        new Lead(FirstName = 'Miguel', LastName = 'Torres', Company = 'Torres Motos', Email = 'torresmotos.demo@gmail.com', Vertical__c = 'Motor'),
        new Lead(FirstName = 'Nuria', LastName = 'Campos', Company = 'Moda Campos', Email = 'modacampos.demo@gmail.com', Vertical__c = 'Consumer Goods'),
        new Lead(FirstName = 'Sergio', LastName = 'Blanco', Company = 'Blanco Electrónica', Email = 'blancoelectronica.demo@gmail.com')
    },
    options
);
