class_name InteractionVFX
extends RefCounted
## Lightweight 3D particle & glow effects for hand sanitizer mist, sink water splash,
## toilet flush sparkles, and medical equipment diagnostic pulses (mobile-friendly CPUParticles3D).


static func spawn_sanitizer_mist(host: Node, world_pos: Vector3) -> void:
	_spawn_burst(host, world_pos, Color(0.55, 0.98, 0.92, 0.9), 26, 1.1, 0.55, Vector3(0, 0.25, 0.35), 25.0, 0.032, 1.7)


static func spawn_water_splash(host: Node, world_pos: Vector3) -> void:
	_spawn_burst(host, world_pos, Color(0.42, 0.82, 1.0, 0.92), 34, 1.6, 0.75, Vector3(0, -1.0, 0.15), 22.0, 0.036, 2.2)


static func spawn_toilet_flush(host: Node, world_pos: Vector3) -> void:
	_spawn_burst(host, world_pos, Color(0.5, 0.88, 1.0, 0.92), 28, 1.3, 0.65, Vector3(0, 0.8, 0.1), 40.0, 0.034, 1.6)


static func spawn_medical_pulse(host: Node, world_pos: Vector3) -> void:
	_spawn_burst(host, world_pos, Color(0.22, 0.95, 0.78, 0.95), 20, 1.2, 0.7, Vector3(0, 1.0, 0), 38.0, 0.038, 1.5)


static func spawn_clean_sparkles(host: Node, world_pos: Vector3) -> void:
	_spawn_burst(host, world_pos, Color(1.0, 0.96, 0.72, 0.95), 18, 1.1, 0.6, Vector3(0, 1.0, 0), 45.0, 0.032, 1.4)


static func _spawn_burst(
	host: Node,
	world_pos: Vector3,
	color: Color,
	amount: int,
	vel: float,
	lifetime: float,
	direction: Vector3,
	spread: float,
	radius: float,
	total_duration: float
) -> void:
	if host == null or not host.is_inside_tree():
		return
	var scene_root := host.get_tree().current_scene
	if scene_root == null:
		scene_root = host.get_tree().root

	var p := CPUParticles3D.new()
	p.one_shot = false
	p.emitting = true
	p.amount = amount
	p.lifetime = lifetime
	p.explosiveness = 0.25
	p.direction = direction.normalized() if direction.length_squared() > 0.001 else Vector3.UP
	p.spread = spread
	p.initial_velocity_min = vel * 0.6
	p.initial_velocity_max = vel * 1.15
	p.gravity = Vector3(0, -1.8, 0) if direction.y <= 0.0 else Vector3(0, -0.45, 0)
	p.scale_amount_min = 0.55
	p.scale_amount_max = 1.15

	var sphere := SphereMesh.new()
	sphere.radius = radius
	sphere.height = radius * 2.0
	sphere.radial_segments = 6
	sphere.rings = 4
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.emission_enabled = true
	mat.emission = Color(color.r, color.g, color.b, 1.0)
	mat.emission_energy_multiplier = 1.4
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sphere.material = mat
	p.mesh = sphere

	scene_root.add_child(p)
	p.global_position = world_pos

	# Stop emitting partway through and free cleanly once particles fade
	var stop_timer := p.get_tree().create_timer(maxf(0.35, total_duration - lifetime * 0.6))
	stop_timer.timeout.connect(func() -> void:
		if is_instance_valid(p):
			p.emitting = false
	)
	var free_timer := p.get_tree().create_timer(total_duration + 0.4)
	free_timer.timeout.connect(func() -> void:
		if is_instance_valid(p):
			p.queue_free()
	)
