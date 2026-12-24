public without sharing class CustomerPurchaseBatchJob
    implements Database.Batchable<SObject>, Schedulable {

    private Id targetCustomerId;

    public CustomerPurchaseBatchJob() {
    }

    public CustomerPurchaseBatchJob(Id customerId) {
        targetCustomerId = customerId;
    }

    public Database.QueryLocator start(
        Database.BatchableContext bc
    ) {
        if (targetCustomerId != null) {
            return Database.getQueryLocator([
                SELECT Id
                FROM HandsMen_Customer__c
                WHERE Id = :targetCustomerId
                AND Id IN (
                    SELECT Customer__c
                    FROM HandsMen_Order__c
                    WHERE Status__c = 'Confirmed'
                )
                WITH SYSTEM_MODE
            ]);
        }

        return Database.getQueryLocator([
            SELECT Id
            FROM HandsMen_Customer__c
            WHERE Id IN (
                SELECT Customer__c
                FROM HandsMen_Order__c
                WHERE Status__c = 'Confirmed'
            )
            WITH SYSTEM_MODE
        ]);
    }

    public void execute(
        Database.BatchableContext bc,
        List<SObject> scope
    ) {
        Set<Id> customerIds = new Set<Id>();

        for (SObject record : scope) {
            customerIds.add((Id) record.get('Id'));
        }

        CustomerLoyaltyService.reconcileCustomers(
            customerIds
        );
    }

    public void finish(Database.BatchableContext bc) {
        System.debug(
            'Customer purchase reconciliation completed.'
        );
    }

    public void execute(SchedulableContext sc) {
        Database.executeBatch(
            new CustomerPurchaseBatchJob(), 100
        );
    }
}