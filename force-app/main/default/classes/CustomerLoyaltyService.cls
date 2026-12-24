public without sharing class CustomerLoyaltyService {

    public static void updateCustomerPurchases(
        List<HandsMen_Order__c> orders,
        Map<Id, HandsMen_Order__c> oldMap
    ) {
        Set<Id> customerIds = new Set<Id>();

        for (HandsMen_Order__c order : orders) {

            if (order.Status__c == 'Confirmed'
                && order.Customer__c != null
                && (oldMap == null ||
                    oldMap.get(order.Id).Status__c
                    != 'Confirmed')) {

                customerIds.add(order.Customer__c);
            }
        }

            reconcileCustomers(customerIds);
}

public static void reconcileCustomers(
    Set<Id> customerIds
) {
        
        if (customerIds.isEmpty()) {
            return;
        }
        

        List<HandsMen_Customer__c> customers = [
            SELECT Id, Total_Purchases__c, Loyalty_Status__c
            FROM HandsMen_Customer__c
            WHERE Id IN :customerIds
            WITH SYSTEM_MODE
            FOR UPDATE
        ];

        Map<Id, Decimal> purchaseTotals =
            new Map<Id, Decimal>();

        for (AggregateResult result : [
            SELECT Customer__c, SUM(Total_Amount__c) total
            FROM HandsMen_Order__c
            WHERE Customer__c IN :customerIds
            AND Status__c = 'Confirmed'
            WITH SYSTEM_MODE
            GROUP BY Customer__c
        ]) {
            purchaseTotals.put(
                (Id) result.get('Customer__c'),
                (Decimal) result.get('total')
            );
        }

        for (HandsMen_Customer__c customer : customers) {

            Decimal total = purchaseTotals.containsKey(customer.Id)
                ? purchaseTotals.get(customer.Id) : 0;

            customer.Total_Purchases__c = total;

            if (total > 1000) {
                customer.Loyalty_Status__c = 'Gold';
            } else if (total >= 500) {
                customer.Loyalty_Status__c = 'Silver';
            } else {
                customer.Loyalty_Status__c = 'Bronze';
            }
        }

        update as system customers;
    }
}