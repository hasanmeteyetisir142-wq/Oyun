extends Node3D

var character: Node3D
var camera: Camera3D
var selected: MeshInstance3D
var list: ItemList
var status: Label
var color_button: ColorPickerButton
var pos_fields: Array[SpinBox] = []
var scale_fields: Array[SpinBox] = []
var rot_fields: Array[SpinBox] = []
var part_count := 0
var dragging := false
var orbit := Vector2(-0.25, 0.0)

func _ready() -> void:
	_build_stage()
	_build_ui()
	_make_base_character()
	_refresh_list()

func _build_stage() -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.035, 0.045, 0.075)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.65, 0.72, 0.9)
	e.ambient_light_energy = 0.8
	env.environment = e
	add_child(env)
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-35, -25, 0)
	light.light_energy = 1.7
	add_child(light)
	var fill := OmniLight3D.new()
	fill.position = Vector3(-3, 3, 2)
	fill.light_energy = 450.0
	fill.omni_range = 12.0
	add_child(fill)
	character = Node3D.new()
	character.name = "TASARIM"
	add_child(character)
	var floor_mesh := CylinderMesh.new()
	floor_mesh.top_radius = 2.7
	floor_mesh.bottom_radius = 2.7
	floor_mesh.height = 0.12
	var floor_node := MeshInstance3D.new()
	floor_node.mesh = floor_mesh
	floor_node.position.y = -0.12
	var floor_mat := StandardMaterial3D.new()
	floor_mat.albedo_color = Color(0.08, 0.11, 0.17)
	floor_mat.metallic = 0.45
	floor_node.material_override = floor_mat
	add_child(floor_node)
	camera = Camera3D.new()
	camera.position = Vector3(0, 2.0, 7.2)
	camera.look_at(Vector3(0, 1.15, 0))
	camera.current = true
	add_child(camera)

func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(root)
	var top := PanelContainer.new()
	top.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	top.custom_minimum_size.y = 66
	root.add_child(top)
	var top_row := HBoxContainer.new()
	top_row.add_theme_constant_override("separation", 14)
	top.add_child(top_row)
	var title := Label.new()
	title.text = "✦  NOVARA  /  CHARACTER FORGE"
	title.add_theme_font_size_override("font_size", 22)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_row.add_child(title)
	var back := Button.new()
	back.text = "← DÜNYAYA DÖN"
	back.pressed.connect(func(): get_tree().change_scene_to_file("res://Main.tscn"))
	top_row.add_child(back)
	var left := PanelContainer.new()
	left.position = Vector2(18, 88)
	left.size = Vector2(260, 680)
	root.add_child(left)
	var left_col := VBoxContainer.new()
	left_col.add_theme_constant_override("separation", 8)
	left.add_child(left_col)
	var h := Label.new()
	h.text = "PARÇA KÜTÜPHANESİ"
	h.add_theme_font_size_override("font_size", 17)
	left_col.add_child(h)
	var desc := Label.new()
	desc.text = "Her parçayı ekle, seç ve düzenle."
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	left_col.add_child(desc)
	for spec in [["Küre / organik", 0], ["Küp / kumaş paneli", 1], ["Silindir / kol-bacak", 2], ["Konik / saç tutamı", 3], ["Torus / halka aksesuar", 4]]:
		var b := Button.new()
		b.text = "+ " + spec[0]
		b.pressed.connect(_add_part.bind(int(spec[1])))
		left_col.add_child(b)
	var sep := HSeparator.new()
	left_col.add_child(sep)
	var sub := Label.new()
	sub.text = "KARAKTER PARÇALARI"
	left_col.add_child(sub)
	list = ItemList.new()
	list.custom_minimum_size.y = 260
	list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	list.item_selected.connect(_on_item_selected)
	left_col.add_child(list)
	var right := PanelContainer.new()
	right.anchor_left = 1.0
	right.anchor_right = 1.0
	right.offset_left = -310
	right.offset_top = 88
	right.offset_right = -18
	right.offset_bottom = 768
	root.add_child(right)
	var edit := VBoxContainer.new()
	edit.add_theme_constant_override("separation", 7)
	right.add_child(edit)
	var eh := Label.new()
	eh.text = "SERBEST DÜZENLEME"
	eh.add_theme_font_size_override("font_size", 17)
	edit.add_child(eh)
	var note := Label.new()
	note.text = "Konum • Boyut • Döndürme • Malzeme"
	edit.add_child(note)
	color_button = ColorPickerButton.new()
	color_button.custom_minimum_size.y = 38
	color_button.color = Color(0.25, 0.55, 0.9)
	color_button.color_changed.connect(_on_color_changed)
	edit.add_child(color_button)
	_add_transform_group(edit, "KONUM", pos_fields, Vector3(0, 1, 0), 0.05)
	_add_transform_group(edit, "BOYUT", scale_fields, Vector3.ONE, 0.05)
	_add_transform_group(edit, "DÖNDÜRME", rot_fields, Vector3.ZERO, 5.0)
	var actions := HBoxContainer.new()
	edit.add_child(actions)
	var duplicate := Button.new()
	duplicate.text = "Kopyala"
	duplicate.pressed.connect(_duplicate_selected)
	actions.add_child(duplicate)
	var delete := Button.new()
	delete.text = "Sil"
	delete.pressed.connect(_delete_selected)
	actions.add_child(delete)
	var save := Button.new()
	save.text = "TASARIMI KAYDET"
	save.pressed.connect(_save_design)
	edit.add_child(save)
	var load_button := Button.new()
	load_button.text = "TASARIMI YÜKLE"
	load_button.pressed.connect(_load_design)
	edit.add_child(load_button)
	status = Label.new()
	status.text = "Hazır. Bir parça seç veya yeni parça ekle."
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	edit.add_child(status)
	var hint := Label.new()
	hint.position = Vector2(300, 690)
	hint.text = "İPUCU  •  Parçaları ekleyerek kendi saçını, yüzünü, kıyafetini ve aksesuarlarını oluştur."
	hint.add_theme_color_override("font_color", Color(0.8, 0.85, 0.95))
	root.add_child(hint)

func _add_transform_group(parent: VBoxContainer, heading: String, fields: Array, defaults: Vector3, step_value: float) -> void:
	var label := Label.new()
	label.text = heading
	parent.add_child(label)
	var row := HBoxContainer.new()
	parent.add_child(row)
	for axis in range(3):
		var field := SpinBox.new()
		field.min_value = -20.0 if heading != "BOYUT" else 0.02
		field.max_value = 20.0
		field.step = step_value
		field.value = defaults[axis]
		field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		field.value_changed.connect(_apply_transform)
		row.add_child(field)
		fields.append(field)

func _mat(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.48
	m.metallic = 0.08
	m.rim_enabled = true
	m.rim = 0.18
	return m

func _part(name: String, mesh: Mesh, pos: Vector3, color: Color) -> MeshInstance3D:
	part_count += 1
	var node := MeshInstance3D.new()
	node.name = name + "_" + str(part_count)
	node.mesh = mesh
	node.position = pos
	node.material_override = _mat(color)
	character.add_child(node)
	return node

func _make_base_character() -> void:
	var skin := Color(0.88, 0.66, 0.55)
	_part("Gövde", _capsule(0.34, 1.0), Vector3(0, 1.25, 0), Color(0.18, 0.28, 0.48))
	_part("Baş", _sphere(0.32), Vector3(0, 2.05, 0), skin)
	_part("Saç", _sphere(0.34), Vector3(0, 2.24, 0.02), Color(0.12, 0.08, 0.16))
	for side in [-1.0, 1.0]:
		_part("Kol", _capsule(0.12, 0.72), Vector3(side * 0.48, 1.3, 0), Color(0.18, 0.28, 0.48))
		_part("Bacak", _capsule(0.15, 0.78), Vector3(side * 0.19, 0.42, 0), Color(0.10, 0.13, 0.22))
		_part("Göz", _sphere(0.055), Vector3(side * 0.12, 2.08, -0.285), Color(0.08, 0.2, 0.35))
	_part("Ayakkabı", _box(Vector3(0.3, 0.16, 0.42)), Vector3(-0.19, 0.08, -0.08), Color(0.06, 0.07, 0.1))
	_part("Ayakkabı", _box(Vector3(0.3, 0.16, 0.42)), Vector3(0.19, 0.08, -0.08), Color(0.06, 0.07, 0.1))

func _sphere(radius: float) -> SphereMesh:
	var m := SphereMesh.new()
	m.radius = radius
	m.height = radius * 2.0
	m.radial_segments = 32
	m.rings = 20
	return m

func _capsule(radius: float, height_value: float) -> CapsuleMesh:
	var m := CapsuleMesh.new()
	m.radius = radius
	m.height = height_value
	return m

func _box(size_value: Vector3) -> BoxMesh:
	var m := BoxMesh.new()
	m.size = size_value
	return m

func _add_part(kind: int) -> void:
	var mesh: Mesh
	var name := ""
	match kind:
		0:
			mesh = _sphere(0.22)
			name = "Organik şekil"
		1:
			mesh = _box(Vector3(0.5, 0.6, 0.16))
			name = "Kumaş paneli"
		2:
			mesh = _capsule(0.13, 0.7)
			name = "Eklemli parça"
		3:
			var cone := CylinderMesh.new()
			cone.top_radius = 0.015
			cone.bottom_radius = 0.13
			cone.height = 0.55
			mesh = cone
			name = "Saç tutamı"
		_:
			var torus := TorusMesh.new()
			torus.inner_radius = 0.13
			torus.outer_radius = 0.19
			mesh = torus
			name = "Halka aksesuar"
	var node := _part(name, mesh, Vector3(0, 1.2, 0), color_button.color)
	_select_node(node)
	_refresh_list()
	status.text = "Yeni parça eklendi. Konumunu ve boyutunu düzenle."

func _refresh_list() -> void:
	list.clear()
	for child in character.get_children():
		if child is MeshInstance3D:
			list.add_item(child.name)
			if child == selected:
				list.select(list.item_count - 1)

func _on_item_selected(index: int) -> void:
	var nodes := character.get_children()
	var meshes: Array[MeshInstance3D] = []
	for n in nodes:
		if n is MeshInstance3D:
			meshes.append(n)
	if index >= 0 and index < meshes.size():
		_select_node(meshes[index])

func _select_node(node: MeshInstance3D) -> void:
	selected = node
	color_button.color = (node.material_override as StandardMaterial3D).albedo_color
	var vals := [node.position, node.scale, node.rotation_degrees]
	var groups := [pos_fields, scale_fields, rot_fields]
	for g in range(3):
		for a in range(3):
			groups[g][a].set_value_no_signal(vals[g][a])
	status.text = "Seçili: " + node.name

func _apply_transform(_value: float = 0.0) -> void:
	if not is_instance_valid(selected):
		return
	selected.position = Vector3(pos_fields[0].value, pos_fields[1].value, pos_fields[2].value)
	selected.scale = Vector3(scale_fields[0].value, scale_fields[1].value, scale_fields[2].value)
	selected.rotation_degrees = Vector3(rot_fields[0].value, rot_fields[1].value, rot_fields[2].value)

func _on_color_changed(color: Color) -> void:
	if is_instance_valid(selected):
		selected.material_override = _mat(color)

func _duplicate_selected() -> void:
	if not is_instance_valid(selected):
		return
	var copy := selected.duplicate() as MeshInstance3D
	character.add_child(copy)
	copy.name = selected.name + "_Kopya"
	copy.position += Vector3(0.18, 0.12, 0)
	_select_node(copy)
	_refresh_list()

func _delete_selected() -> void:
	if not is_instance_valid(selected):
		return
	selected.queue_free()
	selected = null
	_refresh_list()
	status.text = "Parça silindi."

func _save_design() -> void:
	var data: Array = []
	for child in character.get_children():
		if child is MeshInstance3D:
			var mat := child.material_override as StandardMaterial3D
			data.append({"name": child.name, "kind": _mesh_kind(child.mesh), "position": [child.position.x, child.position.y, child.position.z], "scale": [child.scale.x, child.scale.y, child.scale.z], "rotation": [child.rotation_degrees.x, child.rotation_degrees.y, child.rotation_degrees.z], "color": [mat.albedo_color.r, mat.albedo_color.g, mat.albedo_color.b, mat.albedo_color.a]})
	var file := FileAccess.open("user://novara_character.json", FileAccess.WRITE)
	file.store_string(JSON.stringify(data, "\t"))
	status.text = "Tasarım kaydedildi: user://novara_character.json"

func _mesh_kind(mesh: Mesh) -> String:
	if mesh is SphereMesh: return "sphere"
	if mesh is CapsuleMesh: return "capsule"
	if mesh is BoxMesh: return "box"
	if mesh is TorusMesh: return "torus"
	return "cylinder"

func _load_design() -> void:
	if not FileAccess.file_exists("user://novara_character.json"):
		status.text = "Henüz kayıtlı tasarım bulunamadı."
		return
	var file := FileAccess.open("user://novara_character.json", FileAccess.READ)
	var parsed = JSON.parse_string(file.get_as_text())
	if not parsed is Array:
		status.text = "Kayıt dosyası okunamadı."
		return
	for child in character.get_children():
		child.queue_free()
	selected = null
	for item in parsed:
		var mesh: Mesh
		match item.kind:
			"sphere": mesh = _sphere(0.5)
			"capsule": mesh = _capsule(0.2, 1.0)
			"box": mesh = _box(Vector3.ONE)
			"torus":
				var torus := TorusMesh.new()
				mesh = torus
			_: mesh = CylinderMesh.new()
		var color_data: Array = item.color
		var node := _part(str(item.name), mesh, Vector3(item.position[0], item.position[1], item.position[2]), Color(color_data[0], color_data[1], color_data[2], color_data[3]))
		node.scale = Vector3(item.scale[0], item.scale[1], item.scale[2])
		node.rotation_degrees = Vector3(item.rotation[0], item.rotation[1], item.rotation[2])
	_refresh_list()
	status.text = "Kayıtlı karakter yüklendi."

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT:
		dragging = event.pressed
	elif event is InputEventMouseMotion and dragging:
		orbit.x = clampf(orbit.x - event.relative.y * 0.006, -1.1, 1.1)
		orbit.y -= event.relative.x * 0.006
		camera.position = Vector3(0, 1.2, 7.2).rotated(Vector3.UP, orbit.y).rotated(Vector3.RIGHT, orbit.x)
		camera.look_at(Vector3(0, 1.15, 0))
