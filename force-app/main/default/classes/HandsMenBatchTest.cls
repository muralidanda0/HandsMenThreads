@IsTest
private class HandsMenBatchTest {

    private static HandsMen_Product__c createProduct(
        String name, Decimal stock
    ) {
        HandsMen_Product__c product = new HandsMen_Product__c(
            Name = name,
            SKU__c = name,
            Price__c = 1,
            Stock_Quantity__c = stock
        );
        insert as system product;

        Inventory__c inventory = new Inventory__c(
            Product__c = product.Id,
            Warehouse__c = 'Test Warehouse',
            Stock_Quantity__c = stock
        );
        insert as system inventory;

        return product;
    }

    @IsTest
    static void testInventoryReplenishment() {

        HandsMen_Product__c product =
            createProduct('BATCH-001', 4);

        HandsMen_Product__c normalProduct =
            createProduct('BATCH-002', 20);

        Test.startTest();
        Database.executeBatch(new InventoryBatchJob(), 100);
        Test.stopTest();

        product = [
            SELECT Stock_Quantity__c
            FROM HandsMen_Product__c
            WHERE Id = :product.Id
        ];

        Inventory__c inventory = [
            SELECT Stock_Quantity__c FROM Inventory__c
            WHERE Product__c = :product.Id
        ];

        normalProduct = [
            SELECT Stock_Quantity__c
            FROM HandsMen_Product__c
            WHERE Id = :normalProduct.Id
        ];

        System.assertEquals(54, product.Stock_Quantity__c);
        System.assertEquals(54, inventory.Stock_Quantity__c);
        System.assertEquals(20, normalProduct.Stock_Quantity__c);
    }

    @IsTest
    static void testScopedInventoryBatch() {

        HandsMen_Product__c product =
            createProduct('BATCH-003', 2);

        Test.startTest();
        Database.executeBatch(
            new InventoryBatchJob(product.Id), 100
        );
        Test.stopTest();

        product = [
            SELECT Stock_Quantity__c
            FROM HandsMen_Product__c
            WHERE Id = :product.Id
        ];

        System.assertEquals(52, product.Stock_Quantity__c);
    }

    @IsTest
    static void testCustomerReconciliation() {

        HandsMen_Customer__c customer =
            new HandsMen_Customer__c(
                Name = 'Batch Test Customer',
                FirstName__c = 'Batch',
                LastName__c = 'Customer',
                Email__c = 'handsmen.batch.test@gmail.com',
                Phone__c = '9876543210',
                Total_Purchases__c = 0,
                Loyalty_Status__c = 'Bronze'
            );

        insert as system customer;

        HandsMen_Product__c product =
            createProduct('BATCH-004', 2000);

        HandsMen_Order__c order =
            new HandsMen_Order__c(
                Customer__c = customer.Id,
                Product__c = product.Id,
                Quantity__c = 1200,
                Status__c = 'Confirmed'
            );

        insert as system order;

        // Simulate incorrect purchase information.
        customer.Total_Purchases__c = 100;
        customer.Loyalty_Status__c = 'Bronze';

        update as system customer;

        Test.startTest();
        Database.executeBatch(
            new CustomerPurchaseBatchJob(customer.Id), 100
        );
        Test.stopTest();

        customer = [
            SELECT Total_Purchases__c, Loyalty_Status__c
            FROM HandsMen_Customer__c
            WHERE Id = :customer.Id
        ];

        System.assertEquals(1200, customer.Total_Purchases__c);
        System.assertEquals('Gold', customer.Loyalty_Status__c);
    }

    @IsTest
    static void testInventorySchedule() {

        String cron = '0 0 0 * * ?';

        Test.startTest();

        String jobId = System.schedule(
            'Test Inventory Schedule',
            cron,
            new InventoryBatchJob()
        );

        CronTrigger job = [
            SELECT CronExpression
            FROM CronTrigger WHERE Id = :jobId
        ];

        System.assertEquals(cron, job.CronExpression);

        Test.stopTest();
    }

    @IsTest
    static void testCustomerSchedule() {

        String cron = '0 15 0 * * ?';

        Test.startTest();

        String jobId = System.schedule(
            'Test Customer Schedule',
            cron,
            new CustomerPurchaseBatchJob()
        );

        CronTrigger job = [
            SELECT CronExpression
            FROM CronTrigger WHERE Id = :jobId
        ];

        System.assertEquals(cron, job.CronExpression);

        Test.stopTest();
    }
}