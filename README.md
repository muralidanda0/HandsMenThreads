# HandsMen Threads

### Elevating the Art of Sophistication in Men's Fashion

## Project Overview

HandsMen Threads is a Salesforce-based business management application developed to streamline customer management, order processing, inventory tracking, loyalty management and marketing activities in the fashion industry.

## Key Features

- Centralized customer, product, order and inventory management
- Automatic order amount calculation
- Automated order confirmation emails
- Dynamic Bronze, Silver and Gold loyalty program
- Automatic inventory deduction on order confirmation
- Low stock notifications for inventory below five units
- Scheduled inventory replenishment and purchase reconciliation
- Role-based security and record access
- Business reports and executive dashboard

## Technologies Used

- Salesforce Lightning Experience
- Salesforce Flow Builder
- Apex Classes and Triggers
- Batch Apex
- Scheduled Apex
- SOQL
- Salesforce CLI
- Visual Studio Code
- Git and GitHub

## Data Model

| Custom Object | Purpose |
|---|---|
| HandsMen Customer | Customer details and loyalty management |
| HandsMen Product | Product pricing and stock availability |
| HandsMen Order | Customer order processing |
| Inventory | Warehouse inventory management |
| Marketing Campaign | Marketing activities |

## Business Automation

- Order confirmation and customer email notifications
- Automatic customer purchase and loyalty updates
- Critical inventory alerts
- Daily inventory synchronization at 12:00 AM IST
- Daily customer purchase reconciliation at 12:15 AM IST

Inventory replenishment represents a simulated warehouse operation.

## Testing Results

| Parameter | Result |
|---|---|
| CLI Reported Tests | 16 |
| Test Pass Rate | 100% |
| Failed Tests | 0 |
| Organization-Wide Apex Coverage | 95% |

## Reports and Dashboards

The application includes nine business reports and a centralized executive dashboard covering sales, inventory, customer loyalty and marketing activities.

## Implementation Approach

The application was primarily implemented manually using Salesforce Setup, Lightning App Builder, Flow Builder and Developer Console.

Salesforce CLI was used for metadata retrieval, automated testing, deployment validation and GitHub synchronization.

## Developed By

Murali Krishna Danda


## Conclusion

HandsMen Threads demonstrates how Salesforce can automate business processes, improve data consistency, strengthen customer relationships and support operational decision-making within the fashion industry.