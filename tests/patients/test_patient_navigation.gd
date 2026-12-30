extends RefCounted
## Tests RHUNavigationRegion setup, NavigationAgent3D configuration, and destination handling.


static func run(rhu: Node, assert_fn: Callable) -> void:
	var nav := rhu.get_node_or_null("RHUNavigation") as RHUNavigationRegion
	assert_fn.call(nav != null and nav.navigation_mesh != null, "PatientNavigation: RHUNavigationRegion & NavigationMesh present")
	assert_fn.call(is_equal_approx(nav.navigation_mesh.agent_radius, 0.42), "PatientNavigation: NavigationMesh agent_radius tuned (0.42m)")

	var spawn_mgr := rhu.get_node("PatientSpawnSystem") as PatientSpawnManager
	spawn_mgr.clear_all_patients()
	var npc := spawn_mgr.spawn_one_patient()
	assert_fn.call(npc.navigation.has_active_destination(), "PatientNavigation: spawned patient receives active destination")
	npc.navigation.clear_destination()
	assert_fn.call(not npc.navigation.has_active_destination(), "PatientNavigation: clear_destination stops active target")
	spawn_mgr.clear_all_patients()
