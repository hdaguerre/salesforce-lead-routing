// Deletes only what script 2 made. Every one of those records is named "Routing Demo".
delete [SELECT Id FROM Lead WHERE LastName LIKE 'Routing Demo %'];
delete [SELECT Id FROM Account WHERE Name LIKE 'Routing Demo %'];
delete [SELECT Id FROM Routing_Rep__c WHERE Name LIKE 'Routing Demo%'];
