# Employee Payroll System

## Overview
`PayrollManager` (`scripts/management/payroll_manager.gd`) handles fictional Philippine Peso (`₱`) payroll previewing, posting, adjustments, and payment history. UI is provided in `scenes/ui/employees/payroll_screen.tscn` (`scripts/ui/employees/payroll_screen.gd`).

> All salaries, allowances, and payroll periods are fictional game-economy values.

## Payroll Workflow
1. **Preview Payroll (`preview_payroll`)**: Aggregates all active `EmployeeContractData` records (`CTR-000001+`) for the target pay period and computes gross fictional salary in `₱`.
2. **Post Payroll (`post_payroll`)**: Records a permanent payroll ledger entry (`PAY-000001+`) with optional bonuses/deductions and per-employee breakdown.
3. **Duplicate-Payment Protection**: Attempting to post payroll twice for the same pay period ID is blocked and returns an error.
4. **Persistence**: Posted payroll records and next sequence IDs persist to `user://medical_center_data/payroll_records.json`.
