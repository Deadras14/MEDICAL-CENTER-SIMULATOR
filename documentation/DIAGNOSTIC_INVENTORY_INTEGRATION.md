# Diagnostic Inventory Integration

- **Shared Phase 6 `InventoryManager`**: Diagnostic services reserve and deduct fictional supply packs (`PHR-000008` Patient Support Pack) through Phase 6's `InventoryManager`.
- **Registered Location**: `DIAG-STORAGE-01` (Diagnostic Room Supply Cabinet).
- **Safeguards**: If stock is insufficient, equipment reservation is rolled back cleanly; if an order is cancelled, reserved stock is released immediately without deduction (`test_diagnostic_cancellation.gd`).
