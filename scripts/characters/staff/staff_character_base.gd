class_name StaffCharacterBase
extends CharacterBody3D
## Reusable wrapper for employee 3D characters supporting rigged navigation or static workstation display.

signal task_destination_reached(staff_npc: StaffCharacterBase)

@onready var visual_root: Node3D = $VisualRoot
@onready var character_model: Node3D = $VisualRoot/CharacterModel
@onready var nav_agent: NavigationAgent3D = $NavigationAgent3D
@onready var state_machine: StaffStateMachine = $StateMachine
@onready var navigation: StaffNavigation = $StaffNavigation
@onready var anim_controller: StaffAnimationController = $AnimationController

var employee_data: EmployeeData = null
var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity", 9.8)


func _ready() -> void:
	navigation.setup(self, nav_agent, visual_root)
	navigation.destination_reached.connect(func() -> void: task_destination_reached.emit(self))
	state_machine.state_changed.connect(func(_o: int, n: int) -> void:
		if employee_data != null:
			employee_data.current_ai_state = StaffStateMachine.get_state_name(n)
	)


func initialize(emp: EmployeeData) -> bool:
	employee_data = emp
	if emp == null or emp.appearance_model_path.is_empty() or not ResourceLoader.exists(emp.appearance_model_path):
		return false
	for c in character_model.get_children():
		c.queue_free()
	var packed := load(emp.appearance_model_path) as PackedScene
	if packed == null:
		return false
	var inst := packed.instantiate() as Node3D
	if inst == null:
		return false
	character_model.add_child(inst)
	var aabb := _compute_aabb(inst)
	if aabb.size.y > 0.01:
		var factor := 1.68 / aabb.size.y
		inst.scale = Vector3.ONE * factor
		inst.position.y = -aabb.position.y * factor
	anim_controller.bind_model(inst)
	emp.is_rigged_model = anim_controller.has_valid_rig
	return true


func _physics_process(delta: float) -> void:
	var spd := 0.0
	if anim_controller.has_valid_rig:
		spd = navigation.step_navigation(delta, _gravity)
	anim_controller.update_for_state(state_machine.current_state, spd)


func navigate_to(world_pos: Vector3) -> void:
	if anim_controller.has_valid_rig:
		navigation.set_destination(world_pos)
	else:
		# Static medical staff meshes remain stationary at assigned workstation without distorted walking
		global_position = world_pos
		task_destination_reached.emit(self)


func _compute_aabb(root: Node3D) -> AABB:
	var combined := AABB()
	var has_mesh := false
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var cur: Node = stack.pop_back()
		if cur is MeshInstance3D:
			var mi := cur as MeshInstance3D
			var ab := mi.get_aabb()
			if ab.size != Vector3.ZERO:
				combined = ab if not has_mesh else combined.merge(ab)
				has_mesh = true
		for ch in cur.get_children():
			stack.append(ch)
	return combined
