trigger OrderTrigger on HandsMen_Order__c (
    before insert, before update, before delete,
    after insert, after update
) {
    if (Trigger.isBefore) {

        if (Trigger.isDelete) {
            for (HandsMen_Order__c order : Trigger.old) {
                if (order.Status__c == 'Confirmed') {
                    order.addError(
                        'Confirmed orders cannot be deleted.'
                    );
                }
            }
        } else {

            if (Trigger.isUpdate) {
                for (HandsMen_Order__c order : Trigger.new) {

                    HandsMen_Order__c oldOrder =
                        Trigger.oldMap.get(order.Id);

                    if (oldOrder.Status__c == 'Confirmed' &&
                        (order.Status__c != oldOrder.Status__c ||
                         order.Quantity__c != oldOrder.Quantity__c ||
                         order.Product__c != oldOrder.Product__c ||
                         order.Customer__c != oldOrder.Customer__c)) {

                        order.addError(
                            'Confirmed order details cannot be changed.'
                        );
                    }
                }
            }

            OrderTriggerHandler.validateOrderQuantity(
                Trigger.new
            );

            OrderTriggerHandler.calculateOrderAmount(
                Trigger.new,
                Trigger.isUpdate ? Trigger.oldMap : null
            );
        }
    } else if (Trigger.isInsert || Trigger.isUpdate) {
        OrderInventoryService.deductStock(
            Trigger.new,
            Trigger.isUpdate ? Trigger.oldMap : null
        );
        CustomerLoyaltyService.updateCustomerPurchases(
    Trigger.new,
    Trigger.isUpdate ? Trigger.oldMap : null
);
    }
}