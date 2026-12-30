extends Node3D
## Interactive QA Asset Gallery that previews every cataloged 3D model and PBR/Glass material by category.

const CATALOG_PATH: String = "res://assets/_catalog/asset_inventory.json"

const MATERIAL_PREVIEWS: Array[Dictionary] = [
	{"name": "White Stucco (Walls)", "path": "res://assets/materials/walls/white_stucco.tres"},
	{"name": "Teal Accent Wall", "path": "res://assets/materials/walls/teal_accent_wall.tres"},
	{"name": "Clean Clinic Floor (Polished Concrete)", "path": "res://assets/materials/floors/clean_clinic_floor.tres"},
	{"name": "Worn Concrete (Exterior Only)", "path": "res://assets/materials/floors/worn_concrete_exterior.tres"},
	{"name": "Oak Wood Planks", "path": "res://assets/materials/wood/oak_wood_planks.tres"},
	{"name": "Blue Metal Plate", "path": "res://assets/materials/metal/blue_metal_plate.tres"},
	{"name": "Facade 001", "path": "res://assets/materials/facade/facade001.tres"},
	{"name": "Clear Glass", "path": "res://assets/materials/glass/clear_glass.tres"},
	{"name": "Frosted Glass", "path": "res://assets/materials/glass/frosted_glass.tres"},
	{"name": "Blue-Tinted Glass", "path": "res://assets/materials/glass/blue_tinted_glass.tres"},
	{"name": "Reflective Glass", "path": "res://assets/materials/glass/reflective_glass.tres"},
]

const CATEGORIES: Array[String] = [
	"All Models",
	"Medical Equipment",
	"Furniture",
	"Medical Staff",
	"Characters & Rigged",
	"Plants",
	"Room Models",
	"Nature Models",
	"Materials",
]

@onready var preview_mount: Node3D = $PreviewStage/PreviewMount
@onready var camera_pivot: Node3D = $CameraPivot
@onready var camera: Camera3D = $CameraPivot/Camera3D
@onready var category_option: OptionButton = $UI/TopBar/HBox/CategoryOption
@onready var item_list: ItemList = $UI/LeftPanel/VBox/ItemList
@onready var info_label: RichTextLabel = $UI/RightPanel/VBox/InfoLabel
@onready var count_label: Label = $UI/LeftPanel/VBox/CountLabel

var _all_models: Array[Dictionary] = []
var _filtered_items: Array[Dictionary] = []
var _current_category: String = "All Models"
var _auto_rotate: bool = true
var _is_dragging: bool = false
var _zoom_distance: float = 4.5


func _ready() -> void:
	_load_catalog()
	_setup_ui()
	_select_category(0)


func _process(delta: float) -> void:
	if _auto_rotate and preview_mount != null:
		preview_mount.rotate_y(delta * 0.45)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_RIGHT or mb.button_index == MOUSE_BUTTON_LEFT:
			_is_dragging = mb.pressed
		elif mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			_zoom_distance = clampf(_zoom_distance - 0.5, 1.2, 22.0)
			camera.position.z = _zoom_distance
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			_zoom_distance = clampf(_zoom_distance + 0.5, 1.2, 22.0)
			camera.position.z = _zoom_distance
	elif event is InputEventMouseMotion and _is_dragging:
		var mm := event as InputEventMouseMotion
		camera_pivot.rotate_y(-mm.relative.x * 0.008)
		var rx: float = clampf(camera_pivot.rotation.x - mm.relative.y * 0.008, -1.1, 0.25)
		camera_pivot.rotation.x = rx


func _load_catalog() -> void:
	_all_models.clear()
	if not FileAccess.file_exists(CATALOG_PATH):
		push_warning("AssetGallery: Catalog JSON not found at " + CATALOG_PATH)
		return
	var f := FileAccess.open(CATALOG_PATH, FileAccess.READ)
	if f == null:
		return
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	if typeof(parsed) == TYPE_DICTIONARY and parsed.has("models"):
		for m in parsed["models"]:
			if typeof(m) == TYPE_DICTIONARY:
				_all_models.append(m)


func _setup_ui() -> void:
	category_option.clear()
	for cat in CATEGORIES:
		category_option.add_item(cat)
	category_option.item_selected.connect(_select_category)
	item_list.item_selected.connect(_on_item_selected)

	var rotate_btn := $UI/TopBar/HBox/RotateToggle as CheckButton
	rotate_btn.button_pressed = _auto_rotate
	rotate_btn.toggled.connect(func(v: bool) -> void: _auto_rotate = v)

	var back_btn := $UI/TopBar/HBox/BackButton as Button
	back_btn.pressed.connect(func() -> void:
		AudioManager.play_ui_back()
		SceneManager.go_to_main_menu()
	)


func _select_category(index: int) -> void:
	_current_category = CATEGORIES[clampi(index, 0, CATEGORIES.size() - 1)]
	_filtered_items.clear()
	item_list.clear()

	if _current_category == "Materials":
		for mat_entry in MATERIAL_PREVIEWS:
			_filtered_items.append({"is_material": true, "name": mat_entry["name"], "path": mat_entry["path"]})
			item_list.add_item(mat_entry["name"])
	else:
		for m in _all_models:
			if _matches_category(m, _current_category):
				_filtered_items.append(m)
				item_list.add_item(str(m.get("imported_filename", "model")))

	count_label.text = "%s (%d items)" % [_current_category, _filtered_items.size()]
	if not _filtered_items.is_empty():
		item_list.select(0)
		_on_item_selected(0)


func _matches_category(m: Dictionary, cat: String) -> bool:
	var ac: String = str(m.get("asset_category", ""))
	match cat:
		"All Models":
			return true
		"Medical Equipment":
			return ac.begins_with("medical_equipment/")
		"Furniture":
			return ac.begins_with("furniture/")
		"Medical Staff":
			return ac in [
				"characters/doctors", "characters/nurses", "characters/dentists",
				"characters/pharmacists", "characters/paramedics", "characters/scientists"
			]
		"Characters & Rigged":
			return ac in ["characters/patients", "characters/rigged_characters", "characters/animations"]
		"Plants":
			return ac in ["environment/trees", "environment/vegetation"]
		"Room Models":
			return ac.begins_with("buildings/")
		"Nature Models":
			return ac == "environment/vegetation/quaternius_nature" or ac.begins_with("environment/roads") or ac.begins_with("environment/street") or ac.begins_with("environment/exterior")
	return false


func _on_item_selected(index: int) -> void:
	if index < 0 or index >= _filtered_items.size():
		return
	for child in preview_mount.get_children():
		child.queue_free()
	preview_mount.rotation = Vector3.ZERO

	var item: Dictionary = _filtered_items[index]
	if item.get("is_material", false):
		_preview_material(item)
	else:
		_preview_model(item)


func _preview_material(item: Dictionary) -> void:
	var mat := load(str(item["path"])) as Material
	var sphere := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.85
	sm.height = 1.7
	sphere.mesh = sm
	sphere.material_override = mat
	sphere.position.y = 1.0
	preview_mount.add_child(sphere)

	var panel := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(1.6, 1.6, 0.12)
	panel.mesh = bm
	panel.material_override = mat
	panel.position = Vector3(1.8, 1.0, 0.0)
	preview_mount.add_child(panel)

	_zoom_distance = 4.2
	camera.position.z = _zoom_distance
	info_label.text = "[b]%s[/b]\n\n[b]Resource:[/b] %s\n[b]Type:[/b] StandardMaterial3D\n[b]Status:[/b] Loaded & Verified" % [item["name"], item["path"]]


func _preview_model(m: Dictionary) -> void:
	var path: String = str(m.get("runtime_path", ""))
	if not ResourceLoader.exists(path):
		info_label.text = "[color=red]Missing resource:[/color] " + path
		return
	var packed := load(path) as PackedScene
	if packed == null:
		info_label.text = "[color=red]Failed to load PackedScene:[/color] " + path
		return

	var inst := packed.instantiate() as Node3D
	preview_mount.add_child(inst)

	# Auto-frame to comfortable preview scale
	var aabb := _compute_aabb(inst)
	if aabb.size != Vector3.ZERO:
		var max_dim: float = maxf(aabb.size.x, maxf(aabb.size.y, aabb.size.z))
		if max_dim > 0.001:
			var target_size: float = 2.4 if not str(m.get("asset_category", "")).begins_with("buildings/") else 6.0
			var factor: float = target_size / max_dim
			inst.scale = Vector3.ONE * factor
			inst.position = Vector3(
				-(aabb.position.x + aabb.size.x * 0.5) * factor,
				-aabb.position.y * factor,
				-(aabb.position.z + aabb.size.z * 0.5) * factor
			)
			_zoom_distance = clampf(target_size * 1.9, 2.5, 14.0)
			camera.position.z = _zoom_distance

	var skel_txt := "Yes (Rigged)" if bool(m.get("has_skeleton", false)) else "No (Static Mesh)"
	var anim_cnt := int(m.get("animation_count", 0))
	info_label.text = (
		"[b]%s[/b]\n"
		+ "[b]Original:[/b] %s\n"
		+ "[b]Category:[/b] %s\n"
		+ "[b]Stage:[/b] %s\n"
		+ "[b]Meshes / Nodes / Mats:[/b] %d / %d / %d\n"
		+ "[b]Skeleton:[/b] %s\n"
		+ "[b]Animations:[/b] %d\n"
		+ "[b]Size:[/b] %d KB\n\n"
		+ "[b]Gameplay Use:[/b]\n%s"
	) % [
		m.get("imported_filename", ""),
		m.get("original_filename", ""),
		m.get("asset_category", ""),
		m.get("facility_stage", ""),
		int(m.get("mesh_count", 0)),
		int(m.get("node_count", 0)),
		int(m.get("material_count", 0)),
		skel_txt,
		anim_cnt,
		int(m.get("file_size_bytes", 0)) / 1024,
		m.get("intended_gameplay_use", ""),
	]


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
				if not has_mesh:
					combined = ab
					has_mesh = true
				else:
					combined = combined.merge(ab)
		for c in cur.get_children():
			stack.append(c)
	return combined
