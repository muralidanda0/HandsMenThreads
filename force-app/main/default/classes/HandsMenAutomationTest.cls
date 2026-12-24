@IsTest
private class HandsMenAutomationTest {

    @TestSetup
    static void setupData() {

        HandsMen_Customer__c customer = new HandsMen_Customer__c(
            Name = 'Apex Test Customer',
            FirstName__c = 'Apex',
            LastName__c = 'Customer',
            Email__c = 'handsmen.apex.test@gmail.com',
            Phone__c = '9876543210',
            Total_Purchases__c = 0,
            Loyalty_Status__c = 'Bronze'
        );
        insert as system customer;

        HandsMen_Product__c product = new HandsMen_Product__c(
            Name = 'Apex Test Product',
            SKU__c = 'TEST-001',
            Price__c = 1,
            Stock_Quantity__c = 1200
        );
        insert as system product;

        Inventory__c inventory = new Inventory__c(
            Product__c = product.Id,
            Warehouse__c = 'Test Warehouse',
            Stock_Quantity__c = 1200
        );
        insert as system inventory;
    }

    private static HandsMen_Order__c makeOrder(
        String status, Decimal quantity
    ) {
        HandsMen_Customer__c customer = [
            SELECT Id FROM HandsMen_Customer__c LIMIT 1
        ];

        HandsMen_Product__c product = [
            SELECT Id FROM HandsMen_Product__c LIMIT 1
        ];

        return new HandsMen_Order__c(
            Customer__c = customer.Id,
            Product__c = product.Id,
            Status__c = status,
            Quantity__c = quantity
        );
    }

    private static void verifyStock(Decimal expectedStock) {
        HandsMen_Product__c product = [
            SELECT Stock_Quantity__c
            FROM HandsMen_Product__c LIMIT 1
        ];

        Inventory__c inventory = [
            SELECT Stock_Quantity__c
            FROM Inventory__c LIMIT 1
        ];

        System.assertEquals(expectedStock,
                            product.Stock_Quantity__c);

        System.assertEquals(expectedStock,
                            inventory.Stock_Quantity__c);
    }

    @IsTest
    static void testPendingOrder() {

        HandsMen_Order__c order = makeOrder('Pending', 250);
        insert as system order;

        order = [
            SELECT Unit_Price__c, Total_Amount__c
            FROM HandsMen_Order__c WHERE Id = :order.Id
        ];

        System.assertEquals(1, order.Unit_Price__c);
        System.assertEquals(250, order.Total_Amount__c);

        verifyStock(1200);
    }

    @IsTest
    static void testInvalidQuantities() {

        List<HandsMen_Order__c> orders =
            new List<HandsMen_Order__c>{
                makeOrder('Pending', 200),
                makeOrder('Confirmed', 500),
                makeOrder('Rejection', 10)
            };

        List<Database.SaveResult> results =
            Database.insert(
                orders, false, AccessLevel.SYSTEM_MODE
            );

        for (Database.SaveResult result : results) {
            System.assertEquals(false, result.isSuccess());
        }

        verifyStock(1200);
    }

    @IsTest
    static void testRejectedOrder() {

        HandsMen_Order__c order = makeOrder('Rejection', 0);
        insert as system order;

        order = [
            SELECT Total_Amount__c
            FROM HandsMen_Order__c WHERE Id = :order.Id
        ];

        System.assertEquals(0, order.Total_Amount__c);

        verifyStock(1200);
    }

    @IsTest
    static void testConfirmationAndLoyalty() {

        HandsMen_Order__c order = makeOrder('Pending', 600);
        insert as system order;

        order.Status__c = 'Confirmed';
        update as system order;

        verifyStock(600);

        HandsMen_Customer__c customer = [
            SELECT Total_Purchases__c, Loyalty_Status__c
            FROM HandsMen_Customer__c LIMIT 1
        ];

        System.assertEquals(600, customer.Total_Purchases__c);
        System.assertEquals('Silver', customer.Loyalty_Status__c);

        // Verify that saving again does not deduct stock.
        update as system order;
        verifyStock(600);

        HandsMen_Order__c secondOrder =
            makeOrder('Confirmed', 600);

        insert as system secondOrder;

        verifyStock(0);

        customer = [
            SELECT Total_Purchases__c, Loyalty_Status__c
            FROM HandsMen_Customer__c LIMIT 1
        ];

        System.assertEquals(1200, customer.Total_Purchases__c);
        System.assertEquals('Gold', customer.Loyalty_Status__c);
    }

    @IsTest
    static void testInsufficientStock() {

        HandsMen_Order__c order =
            makeOrder('Confirmed', 1500);

        Database.SaveResult result = Database.insert(
            order, false, AccessLevel.SYSTEM_MODE
        );

        System.assertEquals(false, result.isSuccess());

        verifyStock(1200);
    }

    @IsTest
    static void testPricePreservation() {

        HandsMen_Order__c order = makeOrder('Pending', 250);
        insert as system order;

        HandsMen_Product__c product = [
            SELECT Id, Price__c
            FROM HandsMen_Product__c LIMIT 1
        ];

        product.Price__c = 2;
        update as system product;

        order.Quantity__c = 300;
        update as system order;

        order = [
            SELECT Unit_Price__c, Total_Amount__c
            FROM HandsMen_Order__c WHERE Id = :order.Id
        ];

        System.assertEquals(1, order.Unit_Price__c);
        System.assertEquals(300, order.Total_Amount__c);
    }

    @IsTest
    static void testBulkOrders() {

        List<HandsMen_Order__c> orders =
            new List<HandsMen_Order__c>{
                makeOrder('Confirmed', 600),
                makeOrder('Confirmed', 600)
            };

        insert as system orders;

        verifyStock(0);

        HandsMen_Customer__c customer = [
            SELECT Total_Purchases__c, Loyalty_Status__c
            FROM HandsMen_Customer__c LIMIT 1
        ];

        System.assertEquals(1200, customer.Total_Purchases__c);
        System.assertEquals('Gold', customer.Loyalty_Status__c);
    }
    @IsTest
static void testConfirmedOrderProtection() {

    HandsMen_Order__c order =
        makeOrder('Confirmed', 600);

    insert as system order;

    order.Quantity__c = 700;

    Database.SaveResult result = Database.update(
        order, false, AccessLevel.SYSTEM_MODE
    );

    System.assertEquals(false, result.isSuccess());

    Boolean deletionBlocked = false;

    try {
        delete as system order;
    } catch (DmlException e) {
        deletionBlocked = true;
    }

    System.assertEquals(true, deletionBlocked);
    verifyStock(600);
}

@IsTest
static void testMissingProduct() {

    HandsMen_Order__c order =
        makeOrder('Pending', 250);

    order.Product__c = null;

    Database.SaveResult result = Database.insert(
        order, false, AccessLevel.SYSTEM_MODE
    );

    System.assertEquals(false, result.isSuccess());
}

@IsTest
static void testMissingInventory() {

    Inventory__c inventory = [
        SELECT Id FROM Inventory__c LIMIT 1
    ];

    delete as system inventory;

    HandsMen_Order__c order =
        makeOrder('Confirmed', 600);

    Database.SaveResult result = Database.insert(
        order, false, AccessLevel.SYSTEM_MODE
    );

    System.assertEquals(false, result.isSuccess());
}
}