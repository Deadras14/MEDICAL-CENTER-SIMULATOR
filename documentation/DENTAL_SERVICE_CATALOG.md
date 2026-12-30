# Dental Service Catalog

All dental services are strictly **fictional, abstract, non-clinical entertainment categories** designed for clinic management gameplay. No clinical procedures, drilling/extraction instructions, anesthesia protocols, or diagnostic guidelines are included.

## Registered Dental Services (`DentalServiceManager`)

| Service ID | Display Name | Duration (Game Min) | Required Supply SKU | Abstract Progress Steps | Fictional Fee (PHP) |
|---|---|---|---|---|---|
| `DENTAL-GENERAL` | General Dental Visit | 20 min | `PHR-000005` (Dental Care Kit) | Check-in Greeting → Chair Comfort Setup → General Wellness Review → Visit Wrap-Up | ₱350 |
| `DENTAL-PREVENTIVE` | Preventive Care Session | 25 min | `PHR-000004` (Hygiene Kit) | Check-in Greeting → Hygiene Prep → Preventive Care Session → Care Summary | ₱450 |
| `DENTAL-FOLLOWUP` | Dental Follow-Up Check | 15 min | `PHR-000008` (Patient Support Pack) | Greeting & Record Review → Comfort Check → Follow-Up Summary → Next Steps | ₱250 |
| `DENTAL-CONSULT` | Dental Consultation | 15 min | None (optional `PHR-000008`) | Welcome & Intake → Fictional Q&A → Care Plan Overview → Checkout | ₱300 |

## Non-Clinical Outcomes (`DentalEncounterData.DentalOutcome`)
1. `SERVICE_COMPLETED` — Standard completed dental visit
2. `PREVENTIVE_ADVICE_GIVEN` — Fictional preventive wellness tips shared
3. `FOLLOWUP_SCHEDULED` — Automatically books a linked Phase 3 follow-up appointment
4. `REFERRED_TO_PHARMACY` — Optional referral note to RHU Pharmacy
5. `RESCHEDULED` — Visit deferred to a later slot
6. `CANCELLED_BY_PATIENT` — Encounter cancelled; chair and reserved supplies released immediately
