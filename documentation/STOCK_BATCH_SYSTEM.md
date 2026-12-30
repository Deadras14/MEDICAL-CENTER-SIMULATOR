# Stock Batch System

## Status: Fully Implemented

## Overview
`StockBatchManager` (`scripts/management/stock_batch_manager.gd`) tracks batch-level stock (`BCH-000001+`) with **FEFO (First-Expired, First-Out)** allocation and automated in-game calendar expiration.

## FEFO Allocation Policy
- `get_batches_for_item(item_id, usable_only=true)` sorts eligible batches by earliest `expiration_day` first (non-expiring batches with `expiration_day == 0` sort last).
- `reserve_fefo(item_id, qty)` reserves quantities across eligible batches in FEFO order and returns exact `{batch_id, quantity}` allocations used later for either `release_allocations(...)` (on cancellation) or `deduct_allocations(...)` (on handover).

## In-Game Expiration Simulation
- Connected to `TimeManager.day_changed` (never uses the physical device clock).
- When `current_day >= batch.expiration_day`:
  1. Batch status transitions to `EXPIRED` and reservations are cleared.
  2. Remaining expired units are excluded from valid available stock.
  3. A `STOCK_EXPIRED` transaction is recorded, `pharmacy_stock_written_off` is emitted, and an `EXPIRED_BATCH` alert is raised.
  4. Expired batches cannot be selected or fulfilled for service orders.
