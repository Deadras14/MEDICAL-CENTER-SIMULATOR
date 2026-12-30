extends RefCounted
## Tests WaitingSeatManager single-occupancy, reservation, occupancy, and release guarantees.


static func run(rhu: Node, assert_fn: Callable) -> void:
	var seats := rhu.get_node("WaitingAreaSeats") as WaitingSeatManager
	seats.reset_all_seats()
	assert_fn.call(seats.get_total_count() == 6 and seats.get_available_count() == 6, "WaitingSeats: 6 seats discovered & available")

	var s1 := seats.reserve_best_seat("pat_a", Vector3(2.0, 0.0, 4.0))
	var s2 := seats.reserve_best_seat("pat_b", Vector3(2.0, 0.0, 4.0))
	assert_fn.call(not s1.is_empty() and not s2.is_empty() and s1 != s2, "WaitingSeats: distinct seats assigned to two patients")
	assert_fn.call(seats.reserve_best_seat("pat_a", Vector3(6.0, 0.0, 4.0)) == s1, "WaitingSeats: patient cannot reserve a second seat")

	assert_fn.call(seats.mark_seat_occupied(s1, "pat_a"), "WaitingSeats: marks reserved seat OCCUPIED")
	assert_fn.call(seats.get_seat_state(s1) == WaitingSeatManager.SeatState.OCCUPIED, "WaitingSeats: occupied seat state verified")
	assert_fn.call(not seats.reserve_specific_seat(s1, "pat_c"), "WaitingSeats: occupied seat cannot be reused by another patient")

	seats.release_patient_seat("pat_a")
	assert_fn.call(seats.get_seat_state(s1) == WaitingSeatManager.SeatState.AVAILABLE, "WaitingSeats: releasing seat restores AVAILABLE")
	seats.reset_all_seats()
