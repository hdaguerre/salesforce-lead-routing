// Deletes only what script 2 made, plus the two leads the click script creates by hand.
// Matches exact emails and websites, so real records with the same names are safe.
delete [
    SELECT Id FROM Lead WHERE Email IN (
        'lucia@autosferrer.example.com', 'pablo@grupocalder.example.com', 'eva@tallerssoler.example.com',
        'torresmotos.demo@gmail.com', 'modacampos.demo@gmail.com', 'blancoelectronica.demo@gmail.com',
        'autos.rossi@gmail.com', 'garcia.motor@gmail.com'
    )
];
delete [
    SELECT Id FROM Account WHERE Website IN (
        'https://www.autosferrer.example.com', 'https://grupocalder.example.com', 'grupocalder.example.com/es'
    )
];
delete [SELECT Id FROM Routing_Rep__c WHERE User__r.Title = 'Demo sales rep'];
