# Pharmacy Service Order System

## Status: Fully Implemented

## Overview
`PharmacyServiceOrderManager` (`scripts/management/pharmacy_service_order_manager.gd`) manages fictional patient pharmacy service orders (`PSO-000001+`) connected directly to Phase 3 `PatientVisitData` and Phase 4 `ConsultationManager` completion events.

> Service orders represent abstract fictional inventory package fulfillment only — no clinical diagnosis, dosage, or treatment instructions.

## Lifecycle States (10)
`CREATED`, `QUEUED`, `ASSIGNED`, `PREPARING`, `PARTIALLY_FULFILLED`, `READY_FOR_PICKUP`, `HANDED_OVER`, `COMPLETED`, `CANCELLED`, `UNAVAILABLE`.

## Fulfillment & Handover Rules
1. **Creation**: Requires valid `patient_id`, `visit_id`, and active catalog items; prevents duplicate active orders for the same visit.
2. **Preparation (`prepare_order`)**: Reserves eligible FEFO stock via `InventoryManager.reserve_stock(...)`. Supports strict full mode (blocks if stock is insufficient) and partial mode (`PARTIALLY_FULFILLED`).
3. **Handover (`complete_handover`)**: Deducts reserved stock, blocks duplicate handover, completes the assigned pharmacist task (+20 XP), advances the linked `PatientVisitData` to `COMPLETED`, and emits `pharmacy_order_fulfilled`.
4. **Cancellation (`cancel_order`)**: Releases all reserved batch quantities back to available stock, cancels any active pharmacist task, and preserves order history.
