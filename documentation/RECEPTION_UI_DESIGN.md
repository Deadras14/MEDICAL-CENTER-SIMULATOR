# Reception UI Design

## Screens Implemented (`scenes/ui/reception/`)
- `reception_dashboard.tscn`: Unified tabbed Reception Management modal (Overview, Register, Directory, Appointments, Queue) opened from the actual `ReceptionDesk` interactable.
- `patient_registration_screen.tscn`: Arrived NPC selector, New Profile form, Walk-In Registration & Ticket issuance.
- `patient_directory.tscn`: Searchable/filterable patient list + Profile Detail & Visit History + Archive / New Visit actions.
- `appointment_scheduler.tscn`: Appointment booking, calendar list, Check-In, Reschedule, and Cancel controls.
- `queue_management_screen.tscn`: Department-filtered active queue list with Call Next, Call Selected, Cancel Visit, and Refresh.
- `scenes/development/reception_debugger.tscn`: Dev-only `F4` overlay hidden in production gameplay.

## Mobile Responsiveness
- Uses `TabContainer`, scrollable `ItemList`/`RichTextLabel`, `>= 40px` touch buttons, consistent white/teal `medical_ui_theme.tres`, movement lock while open, and `ui_cancel`/Android Back close handling.
