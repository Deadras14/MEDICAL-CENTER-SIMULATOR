extends Node3D
## Character Animation Lab for inspecting rigged mannequins, patient skeletons, and testing locomotion blending.

const RIGGED_SOURCES: Array[Dictionary] = [
	{"name": "Mannequin Man (36 Animations)", "path": "res://assets/characters/animations/mannequin-man-36anims.glb"},
	{"name": "Mannequin Woman (36 Animations)", "path": "res://assets/characters/animations/mannequin-woman-36anims.glb"},
	{"name": "Vinish Mannequin Man (4 Animations)", "path": "res://assets/characters/rigged_characters/vd-mannequin-man.glb"},
	{"name": "Vinish Mannequin Woman (4 Animations)", "path": "res://assets/characters/rigged_characters/vd-mannequin-woman.glb"},
	{"name": "Patient: Casual Man (Rigged, 3 Anims)", "path": "res://assets/characters/patients/casual-man.glb"},
	{"name": "Patient: Casual Woman (Rigged, 3 Anims)", "path": "res://assets/characters/patients/casual-woman.glb"},
	{"name": "Patient: Business Man (Rigged, 3 Anims)", "path": "res://assets/characters/patients/business-man.glb"},
	{"name": "Patient: Business Woman (Rigged, 3 Anims)", "path": "res://assets/characters/patients/business-woman.glb"},
]

@onready var character_mount: Node3D = $CharacterMount
@onready var camera_pivot: Node3D = $CameraPivot
@onready var char_option: OptionButton = $UI/TopBar/HBox/CharacterOption
@onready var anim_list: ItemList = $UI/LeftPanel/VBox/AnimList
@onready var speed_slider: HSlider = $UI/RightPanel/VBox/SpeedSlider
@onready var speed_label: Label = $UI/RightPanel/VBox/SpeedLabel
@onready var status_label: RichTextLabel = $UI/RightPanel/VBox/StatusLabel

var _anim_player: AnimationPlayer = null
var _skeleton: Skeleton3D = null
var _current_anim: String = ""
var _is_dragging: bool = false


func _ready() -> void:
	char_option.clear()
	for src in RIGGED_SOURCES:
		char_option.add_item(src["name"])
	char_option.item_selected.connect(_load_character)
	anim_list.item_selected.connect(_on_anim_selected)
	speed_slider.value_changed.connect(_on_speed_changed)

	($UI/RightPanel/VBox/Buttons/PlayBtn as Button).pressed.connect(_play_selected)
	($UI/RightPanel/VBox/Buttons/StopBtn as Button).pressed.connect(_stop_playback)
	($UI/RightPanel/VBox/BlendButtons/IdleBtn as Button).pressed.connect(func() -> void: _blend_to("Idle"))
	($UI/RightPanel/VBox/BlendButtons/WalkBtn as Button).pressed.connect(func() -> void: _blend_to("Walk"))
	($UI/RightPanel/VBox/BlendButtons/RunBtn as Button).pressed.connect(func() -> void: _blend_to("Run"))
	($UI/TopBar/HBox/BackButton as Button).pressed.connect(func() -> void:
		AudioManager.play_ui_back()
		SceneManager.go_to_main_menu()
	)

	_load_character(0)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_RIGHT or mb.button_index == MOUSE_BUTTON_LEFT:
			_is_dragging = mb.pressed
	elif event is InputEventMouseMotion and _is_dragging:
		var mm := event as InputEventMouseMotion
		camera_pivot.rotate_y(-mm.relative.x * 0.008)


func _load_character(index: int) -> void:
	for c in character_mount.get_children():
		c.queue_free()
	_anim_player = null
	_skeleton = null
	anim_list.clear()

	var entry := RIGGED_SOURCES[clampi(index, 0, RIGGED_SOURCES.size() - 1)]
	var path: String = entry["path"]
	if not ResourceLoader.exists(path):
		status_label.text = "[color=red]Missing rigged character:[/color] " + path
		return

	var packed := load(path) as PackedScene
	if packed == null:
		return
	var inst := packed.instantiate() as Node3D
	character_mount.add_child(inst)

	_anim_player = _find_node_of_type(inst, "AnimationPlayer") as AnimationPlayer
	_skeleton = _find_node_of_type(inst, "Skeleton3D") as Skeleton3D

	var anim_names: PackedStringArray = PackedStringArray()
	if _anim_player != null:
		anim_names = _anim_player.get_animation_list()
		for aname in anim_names:
			anim_list.add_item(aname)

	var bone_count: int = _skeleton.get_bone_count() if _skeleton != null else 0
	var sample_bones: Array[String] = []
	if _skeleton != null:
		for i in range(mini(10, bone_count)):
			sample_bones.append(_skeleton.get_bone_name(i))

	status_label.text = (
		"[b]%s[/b]\n"
		+ "[b]Skeleton3D:[/b] %s (%d bones)\n"
		+ "[b]Sample Bones:[/b] %s\n"
		+ "[b]Animations Found:[/b] %d\n\n"
		+ "[color=gray]Note: The 10 medical staff GLBs and hospital-patient-in-gown.glb are static meshes (0 bones) and require rigging before retargeting.[/color]"
	) % [
		entry["name"],
		"Found" if _skeleton != null else "None",
		bone_count,
		", ".join(sample_bones),
		anim_names.size(),
	]

	if not anim_names.is_empty():
		anim_list.select(0)
		_on_anim_selected(0)


func _on_anim_selected(index: int) -> void:
	if _anim_player == null:
		return
	_current_anim = anim_list.get_item_text(index)
	_play_selected()


func _play_selected() -> void:
	if _anim_player == null or _current_anim.is_empty():
		return
	var anim := _anim_player.get_animation(_current_anim)
	if anim != null:
		anim.loop_mode = Animation.LOOP_LINEAR
	_anim_player.speed_scale = speed_slider.value
	_anim_player.play(_current_anim, 0.2)


func _stop_playback() -> void:
	if _anim_player != null:
		_anim_player.stop()


func _blend_to(clip_name: String) -> void:
	if _anim_player == null:
		return
	if _anim_player.has_animation(clip_name):
		var anim := _anim_player.get_animation(clip_name)
		if anim != null:
			anim.loop_mode = Animation.LOOP_LINEAR
		_current_anim = clip_name
		_anim_player.play(clip_name, 0.25)


func _on_speed_changed(val: float) -> void:
	speed_label.text = "Playback Speed: %.2fx" % val
	if _anim_player != null:
		_anim_player.speed_scale = val


func _find_node_of_type(root: Node, type_name: String) -> Node:
	if root.is_class(type_name):
		return root
	for c in root.get_children():
		var found := _find_node_of_type(c, type_name)
		if found != null:
			return found
	return null
