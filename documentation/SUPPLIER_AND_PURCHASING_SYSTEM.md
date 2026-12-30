# Supplier and Purchasing System

## Status: Fully Implemented

## Fictional Supplier Catalog (`SupplierManager`, `scripts/management/supplier_manager.gd`)
| Supplier ID | Display Name | Price Mult | Delivery Window | Min Order (`₱`) | Reliability |
|---|---|---|---|---|---|
| `SUP-001` | San Isidro Medical Supplies | 1.00× | 20–45 min | `₱300` | 96% |
| `SUP-002` | Bayanihan Health Products | 0.95× | 35–75 min | `₱500` | 92% |
| `SUP-003` | Luzon Healthcare Distribution | 1.05× | 15–35 min | `₱400` | 98% |
| `SUP-004` | Community Care Wholesale | 0.90× | 45–90 min | `₱800` | 89% |
| `SUP-005` | Metro Clinic Supply | 1.08× | 15–30 min | `₱350` | 97% |

## Purchase Orders (`PurchaseOrderManager`, `scripts/management/purchase_order_manager.gd`)
- Sequential IDs (`PO-000001+`) with 8 validated states (`DRAFT`, `CONFIRMED`, `PROCESSING`, `IN_TRANSIT`, `ARRIVED`, `PARTIALLY_RECEIVED`, `RECEIVED`, `CANCELLED`).
- Validates active supplier, active items, positive quantities, supplier minimum order (`₱`), and `GameManager.current_budget_php`.
- Emits typed economy signals (`inventory_purchase_requested`, `inventory_purchase_completed`) for Phase 9 `EconomyManager` integration without creating a competing money ledger.
- Cancelling a confirmed/in-transit PO refunds the spent budget and prevents any inventory increase.
