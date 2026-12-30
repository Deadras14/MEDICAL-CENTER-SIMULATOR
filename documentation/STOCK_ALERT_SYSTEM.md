# Stock Alert System

## Status: Fully Implemented

## Overview
`StockAlertManager` (`scripts/management/stock_alert_manager.gd`) monitors item thresholds and batch expirations to surface rate-limited, non-duplicated alerts and reorder suggestions.

## Alert Types
- `LOW_STOCK`: Triggered when `0 < available_stock < min_stock_level`.
- `OUT_OF_STOCK`: Triggered when `available_stock <= 0`.
- `EXPIRED_BATCH`: Triggered when a batch expires on the in-game calendar.

## Deduplication & Reorder Recommendations
- Active alerts are keyed by `"TYPE:ID"` so repeated evaluations or UI refreshes never spam duplicate alerts.
- Replenishing stock above `min_stock_level` automatically resolves the active `LOW_STOCK` / `OUT_OF_STOCK` alert.
- `get_recommended_reorder_qty(item)` suggests `max(item.reorder_quantity, item.preferred_stock_level - available_stock)` for player-approved purchasing (never auto-orders without player confirmation).
