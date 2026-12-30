# Stock Location System

## Status: Fully Implemented

## Overview
`StockLocationManager` (`scripts/management/stock_location_manager.gd`) maps inventory batches to physical RHU pharmacy storage units and enforces storage capacity limits.

## Registered Stage 1 RHU Locations
| Location ID | Display Name | Storage Class | Capacity | Room |
|---|---|---|---|---|
| `PHARMACY-SHELF-01` | Pharmacy Wall Shelving 01 | `GENERAL_SHELF` | 350 | `PharmacyRoom` |
| `PHARMACY-DRAWER-01` | Medicine Drawer Wall 01 | `DRAWER_STORAGE` | 260 | `PharmacyRoom` |
| `PHARMACY-CABINET-01` | Supply Storage Cabinet 01 | `CABINET` | 250 | `PharmacyRoom` |
| `PHARMACY-FRIDGE-01` | Cold-Storage Fridge 01 | `COLD_STORAGE` | 120 | `PharmacyRoom` |
| `PHARMACY-COUNTER-01` | Dispensing Counter Stock | `GENERAL_SHELF` | 220 | `PharmacyRoom` |

## Capacity & Occupancy Rules
- `can_accept_stock(loc_id, qty)` rejects unknown locations, unavailable locations, or quantities exceeding remaining capacity.
- `recalculate_occupancy(batches)` derives real-time occupied units and fill ratios (`0.0`–`1.0`) directly from usable batches.
