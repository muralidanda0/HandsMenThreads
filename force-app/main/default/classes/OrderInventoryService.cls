public without sharing class OrderInventoryService {

    public static void deductStock(
        List<HandsMen_Order__c> orders,
        Map<Id, HandsMen_Order__c> oldMap
    ) {
        Map<Id, Decimal> quantities = new Map<Id, Decimal>();
        Map<Id, List<HandsMen_Order__c>> orderGroups =
            new Map<Id, List<HandsMen_Order__c>>();

        for (HandsMen_Order__c order : orders) {

            if (order.Status__c != 'Confirmed') {
                continue;
            }

            if (oldMap != null &&
                oldMap.get(order.Id).Status__c == 'Confirmed') {
                continue;
            }

            if (order.Product__c == null) {
                order.addError('Please select a product.');
                continue;
            }

            Id productId = order.Product__c;

            if (!quantities.containsKey(productId)) {
                quantities.put(productId, 0);
                orderGroups.put(productId,
                    new List<HandsMen_Order__c>());
            }

            quantities.put(productId,
                quantities.get(productId) + order.Quantity__c);

            orderGroups.get(productId).add(order);
        }

        if (quantities.isEmpty()) {
            return;
        }

        Set<Id> productIds = quantities.keySet();

        Map<Id, HandsMen_Product__c> products =
            new Map<Id, HandsMen_Product__c>([
                SELECT Id, Stock_Quantity__c
                FROM HandsMen_Product__c
                WHERE Id IN :productIds
                FOR UPDATE
            ]);

        Map<Id, List<Inventory__c>> inventoryMap =
            new Map<Id, List<Inventory__c>>();

        for (Inventory__c inv : [
            SELECT Id, Product__c, Stock_Quantity__c
            FROM Inventory__c
            WHERE Product__c IN :productIds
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

        for (Id productId : productIds) {

            HandsMen_Product__c product = products.get(productId);
            List<Inventory__c> stock = inventoryMap.get(productId);
            Decimal requiredQty = quantities.get(productId);
            String errorMessage;

            if (product == null || stock == null ||
                stock.size() != 1) {

                errorMessage =
                    'Exactly one inventory record is required per product.';

            } else if (product.Stock_Quantity__c == null ||
                       stock[0].Stock_Quantity__c == null ||
                       product.Stock_Quantity__c !=
                       stock[0].Stock_Quantity__c) {

                errorMessage =
                    'Product and inventory stock must be synchronized.';

            } else if (product.Stock_Quantity__c < requiredQty) {

                errorMessage = 'Insufficient stock available.';

            } else {

                product.Stock_Quantity__c -= requiredQty;
                stock[0].Stock_Quantity__c -= requiredQty;

                productUpdates.add(product);
                inventoryUpdates.add(stock[0]);
            }

            if (errorMessage != null) {
                for (HandsMen_Order__c order :
                     orderGroups.get(productId)) {
                    order.addError(errorMessage);
                }
            }
        }

        if (!productUpdates.isEmpty()) {
    update as system productUpdates;
    update as system inventoryUpdates;
		}
    }
}