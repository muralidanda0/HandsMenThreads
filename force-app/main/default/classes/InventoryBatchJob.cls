public without sharing class InventoryBatchJob
    implements Database.Batchable<SObject>, Schedulable {

    private Id targetProductId;

    public InventoryBatchJob() {
    }

    public InventoryBatchJob(Id productId) {
        targetProductId = productId;
    }

    public Database.QueryLocator start(
        Database.BatchableContext bc
    ) {
        if (targetProductId != null) {
            return Database.getQueryLocator([
                SELECT Id
                FROM HandsMen_Product__c
                WHERE Id = :targetProductId
                AND Stock_Quantity__c < 10
                WITH SYSTEM_MODE
            ]);
        }

        return Database.getQueryLocator([
            SELECT Id
            FROM HandsMen_Product__c
            WHERE Stock_Quantity__c < 10
            WITH SYSTEM_MODE
        ]);
    }

    public void execute(
        Database.BatchableContext bc,
        List<SObject> scope
    ) {
        Set<Id> productIds = new Set<Id>();

        for (SObject record : scope) {
            productIds.add((Id) record.get('Id'));
        }

        List<HandsMen_Product__c> products = [
            SELECT Id, Stock_Quantity__c
            FROM HandsMen_Product__c
            WHERE Id IN :productIds
            WITH SYSTEM_MODE
            FOR UPDATE
        ];

        Map<Id, List<Inventory__c>> inventoryMap =
            new Map<Id, List<Inventory__c>>();

        for (Inventory__c inv : [
            SELECT Id, Product__c, Stock_Quantity__c
            FROM Inventory__c
            WHERE Product__c IN :productIds
            WITH SYSTEM_MODE
            FOR UPDATE
        ]) {
            if (!inventoryMap.containsKey(inv.Product__c)) {
                inventoryMap.put(inv.Product__c,
                    new List<Inventory__c>());
            }

            inventoryMap.get(inv.Product__c).add(inv);
        }

        List<HandsMen_Product__c> productUpdates =
            new List<HandsMen_Product__c>();

        List<Inventory__c> inventoryUpdates =
            new List<Inventory__c>();

        for (HandsMen_Product__c product : products) {

            List<Inventory__c> stock =
                inventoryMap.get(product.Id);

            if (product.Stock_Quantity__c != null
                && product.Stock_Quantity__c >= 0
                && product.Stock_Quantity__c < 10
                && stock != null
                && stock.size() == 1
                && stock[0].Stock_Quantity__c ==
                   product.Stock_Quantity__c) {

                product.Stock_Quantity__c += 50;
                stock[0].Stock_Quantity__c += 50;

                productUpdates.add(product);
                inventoryUpdates.add(stock[0]);
            }
        }

        if (!productUpdates.isEmpty()) {
            update as system productUpdates;
            update as system inventoryUpdates;
        }
    }

    public void finish(Database.BatchableContext bc) {
        System.debug('Inventory batch execution completed.');
    }

    public void execute(SchedulableContext sc) {
        Database.executeBatch(new InventoryBatchJob(), 100);
    }
}