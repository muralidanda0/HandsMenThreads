public class OrderTriggerHandler {

    public static void validateOrderQuantity(
        List<HandsMen_Order__c> orders
    ) {
        for (HandsMen_Order__c order : orders) {

            if (order.Quantity__c == null) {
                order.Quantity__c.addError(
                    'Order quantity is required.'
                );
                continue;
            }

            if (order.Status__c == 'Confirmed'
                && order.Quantity__c <= 500) {

                order.Quantity__c.addError(
                    'Confirmed order quantity must be greater than 500.'
                );

            } else if (order.Status__c == 'Pending'
                && order.Quantity__c <= 200) {

                order.Quantity__c.addError(
                    'Pending order quantity must be greater than 200.'
                );

            } else if (order.Status__c == 'Rejection'
                && order.Quantity__c != 0) {

                order.Quantity__c.addError(
                    'Rejected order quantity must be zero.'
                );
            }
        }
    }
    
    public static void calculateOrderAmount(
    List<HandsMen_Order__c> orders,
    Map<Id, HandsMen_Order__c> oldMap
) {
    Set<Id> productIds = new Set<Id>();

    for (HandsMen_Order__c order : orders) {
        if (order.Product__c != null) {
            productIds.add(order.Product__c);
        }
    }

    Map<Id, HandsMen_Product__c> products =
        new Map<Id, HandsMen_Product__c>([
            SELECT Id, Price__c
            FROM HandsMen_Product__c
            WHERE Id IN :productIds
        ]);

    for (HandsMen_Order__c order : orders) {

        if (order.Status__c == 'Rejection') {
            order.Total_Amount__c = 0;
            continue;
        }

        if (order.Product__c == null) {
            order.Product__c.addError('Please select a product.');
            continue;
        }

        if (order.Quantity__c == null) {
            continue;
        }

        HandsMen_Order__c oldOrder =
            oldMap == null ? null : oldMap.get(order.Id);

        if (oldOrder != null
            && oldOrder.Product__c == order.Product__c
            && oldOrder.Unit_Price__c != null) {

            order.Unit_Price__c = oldOrder.Unit_Price__c;

        } else {

            HandsMen_Product__c product =
                products.get(order.Product__c);

            if (product == null || product.Price__c == null
                || product.Price__c <= 0) {

                order.Product__c.addError(
                    'The selected product must have a valid price.'
                );
                continue;
            }

            order.Unit_Price__c = product.Price__c;
        }

        order.Total_Amount__c =
            order.Unit_Price__c * order.Quantity__c;
    }
}
}