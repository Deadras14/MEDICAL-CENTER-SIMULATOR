class_name SystemInterfaces
extends RefCounted
## Architectural interface definitions for Phase 1+ simulation managers.
## Phase 0 establishes contracts and integration points without premature full simulation logic.


class FacilityManagerInterface extends Node:
	## Manages active facility stage (1-5), building upgrades, and unlocked room slots.
	func get_current_stage() -> int: return 1
	func can_upgrade_facility() -> bool: return false


class RoomManagerInterface extends Node:
	## Tracks rooms, operational readiness, assigned equipment, and capacity.
	func list_rooms() -> Array[String]: return []
	func is_room_operational(_room_id: String) -> bool: return true


class DepartmentManagerInterface extends Node:
	## Groups rooms into clinical departments (Consultation, Dental, Pharmacy, Lab, Emergency, Ward).
	func list_departments() -> Array[String]: return []


class PatientManagerInterface extends Node:
	## Spawns walk-in and appointment patients, manages queues and room routing.
	func get_active_patient_count() -> int: return 0


class EmployeeManagerInterface extends Node:
	## Handles hiring, shift schedules, room assignments, and staff fatigue.
	func get_active_staff_count() -> int: return 0


class AppointmentManagerInterface extends Node:
	## Schedules daily clinic appointments and balances walk-in overflow.
	func get_scheduled_today_count() -> int: return 0


class InventoryManagerInterface extends Node:
	## Tracks essential medicines, vaccines, dental consumables, and lab reagents.
	func get_stock_count(_item_id: String) -> int: return 0


class EconomyManagerInterface extends Node:
	## Manages municipal RHU budget, clinic fees, supply costs, salaries, and expansion funding.
	func get_balance_php() -> int: return 0


class ConstructionManagerInterface extends Node:
	## Places equipment, upgrades rooms, and executes Stage 1 -> Stage 5 facility expansions.
	func is_build_mode_active() -> bool: return false


class ReputationManagerInterface extends Node:
	## Tracks community trust, cleanliness, wait times, and patient satisfaction.
	func get_reputation() -> float: return 50.0


class QuestManagerInterface extends Node:
	## Provides community health milestones (e.g., vaccination drives, clinic accreditation).
	func get_active_milestones() -> Array[String]: return []


class TimeManagerInterface extends Node:
	## Advances in-game time of day, clinic operating hours, and calendar days.
	func get_formatted_time() -> String: return "08:00 AM"
