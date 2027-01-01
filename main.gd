extends Node3D
const PlayerScript = preload("res://player.gd")
const PORT := 2456
const MAX_PLAYERS := 16
var players: Dictionary = {}
var world_root: Node3D
var status_label: Label
var address_input: LineEdit
var world_environment: Environment
var sun_light: DirectionalLight3D
var tree_nodes: Array[Node3D] = []
var graphics_option: OptionButton

func _ready() -> void:
	_build_world()
	_build_ui()
	_spawn_player(multiplayer.get_unique_id(), true)
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)

func _build_world() -> void:
	world_root = Node3D.new()
	world_root.name = "World"
	add_child(world_root)
	var env := WorldEnvironment.new()
	var environment := Environment.new()
	world_environment = environment
	environment.background_mode = Environment.BG_SKY
	environment.sky = Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.10, 0.20, 0.36)
	sky_mat.sky_horizon_color = Color(0.62, 0.77, 0.84)
	sky_mat.ground_bottom_color = Color(0.12, 0.17, 0.20)
	sky_mat.ground_horizon_color = Color(0.55, 0.62, 0.57)
	environment.sky.sky_material = sky_mat
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.68, 0.78, 0.92)
	environment.ambient_light_energy = 0.75
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.fog_enabled = true
	environment.fog_light_color = Color(0.62, 0.72, 0.76)
	environment.fog_density = 0.0018
	env.environment = environment
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun_light = sun
	sun.rotation_degrees = Vector3(-48, -32, 0)
	sun.light_energy = 1.35
	sun.shadow_enabled = false
	sun.directional_shadow_max_distance = 100.0
	add_child(sun)
	_make_terrain()
	_make_lake()
	_make_forest()
	_make_village()
	_make_crystals()

func _height(x: float, z: float) -> float:
	var hills := sin(x * 0.045) * 2.2 + cos(z * 0.052) * 1.8
	var ridge := sin((x + z) * 0.025) * 3.0
	var clearing := maxf(0.0, 1.0 - Vector2(x, z).length() / 28.0)
	return hills + ridge - clearing * 2.0

func _make_terrain() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var size := 50
	var step := 4.0
	for z in range(size):
		for x in range(size):
			var x0 := (float(x) - size / 2.0) * step
			var z0 := (float(z) - size / 2.0) * step
			var a := Vector3(x0, _height(x0, z0), z0)
			var b := Vector3(x0 + step, _height(x0 + step, z0), z0)
			var c := Vector3(x0, _height(x0, z0 + step), z0 + step)
			var d := Vector3(x0 + step, _height(x0 + step, z0 + step), z0 + step)
			_add_triangle(st, a, b, c)
			_add_triangle(st, b, d, c)
	st.generate_normals()
	var terrain := MeshInstance3D.new()
	terrain.mesh = st.commit()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 1.0
	terrain.material_override = mat
	terrain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world_root.add_child(terrain)
	terrain.create_trimesh_collision()

func _add_triangle(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	for v in [a, b, c]:
		var h: float = v.y
		var color := Color(0.20, 0.43, 0.27)
		if h > 4.0:
			color = Color(0.39, 0.43, 0.41)
		elif h < -0.5:
			color = Color(0.24, 0.45, 0.30)
		st.set_color(color.lightened(0.025 * sin(v.x * 0.7 + v.z * 0.4)))
		st.add_vertex(v)

func _make_lake() -> void:
	var lake := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(34, 24)
	lake.mesh = plane
	lake.position = Vector3(27, -0.2, -23)
	var water := StandardMaterial3D.new()
	water.albedo_color = Color(0.10, 0.42, 0.57, 0.82)
	water.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	water.roughness = 0.18
	water.metallic = 0.18
	lake.material_override = water
	world_root.add_child(lake)

func _make_forest() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 9137
	for i in range(90):
		var x := rng.randf_range(-88, 88)
		var z := rng.randf_range(-88, 88)
		if Vector2(x, z).length() < 18 or (x > 8 and x < 47 and z < -8 and z > -39):
			continue
		_make_tree(Vector3(x, _height(x, z), z), rng.randf_range(0.8, 1.35), rng)

func _make_tree(pos: Vector3, scale_factor: float, rng: RandomNumberGenerator) -> void:
	var tree := Node3D.new()
	tree.position = pos
	tree.scale = Vector3.ONE * scale_factor
	world_root.add_child(tree)
	tree_nodes.append(tree)
	var trunk := MeshInstance3D.new()
	var trunk_mesh := CylinderMesh.new()
	trunk_mesh.top_radius = 0.20
	trunk_mesh.bottom_radius = 0.32
	trunk_mesh.height = 2.5
	trunk.mesh = trunk_mesh
	trunk.position.y = 1.25
	var bark := StandardMaterial3D.new()
	bark.albedo_color = Color(0.29, 0.17, 0.10)
	trunk.material_override = bark
	trunk.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	tree.add_child(trunk)
	for j in range(3):
		var crown := MeshInstance3D.new()
		var crown_mesh := SphereMesh.new()
		crown_mesh.radius = rng.randf_range(1.0, 1.5)
		crown_mesh.height = crown_mesh.radius * 1.65
		crown.mesh = crown_mesh
		crown.position = Vector3(rng.randf_range(-0.35, 0.35), 2.45 + j * 0.52, rng.randf_range(-0.3, 0.3))
		var leaves := StandardMaterial3D.new()
		leaves.albedo_color = Color(0.10 + rng.randf() * 0.08, 0.29 + rng.randf() * 0.12, 0.19)
		leaves.roughness = 0.92
		crown.material_override = leaves
		crown.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		tree.add_child(crown)

func _make_village() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 441
	for i in range(7):
		var angle := TAU * float(i) / 7.0
		var x := cos(angle) * rng.randf_range(13, 20)
		var z := sin(angle) * rng.randf_range(13, 20)
		_make_house(Vector3(x, _height(x, z), z), rng)

func _make_house(pos: Vector3, rng: RandomNumberGenerator) -> void:
	var house := Node3D.new()
	house.position = pos
	world_root.add_child(house)
	var body := MeshInstance3D.new()
	var body_mesh := BoxMesh.new()
	body_mesh.size = Vector3(5.0, 3.3, 4.2)
	body.mesh = body_mesh
	body.position.y = 1.65
	var wall := StandardMaterial3D.new()
	wall.albedo_color = [Color(0.76, 0.62, 0.43), Color(0.68, 0.72, 0.61), Color(0.72, 0.52, 0.39)][rng.randi_range(0, 2)]
	body.material_override = wall
	house.add_child(body)
	var roof := MeshInstance3D.new()
	var roof_mesh := PrismMesh.new()
	roof_mesh.size = Vector3(5.8, 2.0, 5.0)
	roof.mesh = roof_mesh
	roof.position.y = 4.25
	roof.rotation.z = PI
	var roof_mat := StandardMaterial3D.new()
	roof_mat.albedo_color = Color(0.28, 0.18, 0.16)
	roof.material_override = roof_mat
	house.add_child(roof)
	var door := MeshInstance3D.new()
	var door_mesh := BoxMesh.new()
	door_mesh.size = Vector3(0.9, 1.8, 0.12)
	door.mesh = door_mesh
	door.position = Vector3(0, 0.9, -2.16)
	var door_mat := StandardMaterial3D.new()
	door_mat.albedo_color = Color(0.24, 0.13, 0.08)
	door.material_override = door_mat
	house.add_child(door)

func _make_crystals() -> void:
	for i in range(9):
		var angle := TAU * float(i) / 9.0
		var x := cos(angle) * 42.0
		var z := sin(angle) * 42.0
		var crystal := MeshInstance3D.new()
		var mesh := PrismMesh.new()
		mesh.size = Vector3(1.3, 3.0, 1.3)
		crystal.mesh = mesh
		crystal.position = Vector3(x, _height(x, z) + 1.5, z)
		crystal.rotation.y = angle
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.20, 0.78, 0.95)
		mat.emission_enabled = true
		mat.emission = Color(0.08, 0.48, 0.85)
		mat.emission_energy_multiplier = 1.4
		crystal.material_override = mat
		world_root.add_child(crystal)

func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var panel := PanelContainer.new()
	panel.position = Vector2(18, 18)
	panel.custom_minimum_size = Vector2(310, 0)
	layer.add_child(panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	panel.add_child(col)
	var title := Label.new()
	title.text = "✦  NOVARA"
	title.add_theme_font_size_override("font_size", 27)
	title.add_theme_color_override("font_color", Color(0.45, 0.83, 0.95))
	col.add_child(title)
	var subtitle := Label.new()
	subtitle.text = "THE LIVING FRONTIER  •  PRE-ALPHA"
	subtitle.add_theme_font_size_override("font_size", 10)
	subtitle.add_theme_color_override("font_color", Color(0.67, 0.76, 0.79))
	col.add_child(subtitle)
	col.add_child(HSeparator.new())
	var info := Label.new()
	info.text = "Keşfet  /  İnşa et  /  Birlikte yaşa"
	info.add_theme_font_size_override("font_size", 14)
	col.add_child(info)
	address_input = LineEdit.new()
	address_input.placeholder_text = "Sunucu IP adresi"
	address_input.text = "127.0.0.1"
	col.add_child(address_input)
	var host_button := Button.new()
	host_button.text = "✦  Yeni dünya oluştur"
	host_button.custom_minimum_size.y = 38
	host_button.pressed.connect(_host_game)
	col.add_child(host_button)
	var join_button := Button.new()
	join_button.text = "➜  Arkadaşının dünyasına katıl"
	join_button.custom_minimum_size.y = 38
	join_button.pressed.connect(_join_game)
	col.add_child(join_button)
	var graphics_label := Label.new()
	graphics_label.text = "GRAFİK KALİTESİ"
	graphics_label.add_theme_font_size_override("font_size", 11)
	col.add_child(graphics_label)
	graphics_option = OptionButton.new()
	graphics_option.add_item("Düşük • Performans")
	graphics_option.add_item("Orta • Dengeli")
	graphics_option.add_item("Yüksek • Görsellik")
	graphics_option.selected = 1
	graphics_option.item_selected.connect(_apply_graphics)
	col.add_child(graphics_option)
	status_label = Label.new()
	status_label.text = "Dünya hazır • Tek başına keşfedebilirsin"
	status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status_label.add_theme_color_override("font_color", Color(0.56, 0.83, 0.69))
	col.add_child(status_label)
	var help := Label.new()
	help.text = "WASD  Hareket     SPACE  Zıpla\nSOL TIK  Blok koy     SAĞ TIK  Blok kaldır\nORTA TIK  Fareyi yakala     ESC  Fareyi bırak"
	help.add_theme_font_size_override("font_size", 11)
	help.add_theme_color_override("font_color", Color(0.75, 0.79, 0.82))
	col.add_child(help)

func _apply_graphics(index: int) -> void:
	var low := index == 0
	var high := index == 2
	if sun_light:
		sun_light.shadow_enabled = not low
		sun_light.directional_shadow_max_distance = 55.0 if low else (100.0 if not high else 160.0)
	if world_environment:
		world_environment.fog_enabled = not low
		world_environment.ambient_light_energy = 0.85 if low else (0.75 if not high else 1.0)
	var visible_tree_count := 45 if low else (70 if not high else tree_nodes.size())
	for i in range(tree_nodes.size()):
		tree_nodes[i].visible = i < visible_tree_count
	if status_label:
		status_label.text = "Grafik ayarı: " + ["Düşük • Performans", "Orta • Dengeli", "Yüksek • Görsellik"][index]

func _host_game() -> void:
	var peer := ENetMultiplayerPeer.new()
	var error := peer.create_server(PORT, MAX_PLAYERS)
	if error != OK:
		status_label.text = "Sunucu açılamadı: " + error_string(error)
		return
	multiplayer.multiplayer_peer = peer
	status_label.text = "Dünya açık • Port " + str(PORT) + " • Oyuncular bekleniyor"

func _join_game() -> void:
	var address := address_input.text.strip_edges()
	if address.is_empty():
		status_label.text = "Önce sunucu IP adresini yaz."
		return
	var peer := ENetMultiplayerPeer.new()
	var error := peer.create_client(address, PORT)
	if error != OK:
		status_label.text = "Bağlantı başlatılamadı: " + error_string(error)
		return
	multiplayer.multiplayer_peer = peer
	for old_player in players.values():
		old_player.queue_free()
	players.clear()
	status_label.text = "Sunucuya bağlanılıyor..."

func _on_peer_connected(id: int) -> void:
	if not multiplayer.is_server():
		return
	for existing_id in players.keys():
		rpc_id(id, "_spawn_player_rpc", int(existing_id))
	_spawn_player(id, false)
	rpc("_spawn_player_rpc", id)

func _on_peer_disconnected(id: int) -> void:
	if players.has(id):
		players[id].queue_free()
		players.erase(id)
	if status_label:
		status_label.text = "Bir oyuncu dünyadan ayrıldı."

@rpc("authority", "reliable")
func _spawn_player_rpc(id: int) -> void:
	if not players.has(id):
		_spawn_player(id, id == multiplayer.get_unique_id())

func _spawn_player(id: int, local_control: bool) -> void:
	if players.has(id):
		return
	var p := CharacterBody3D.new()
	p.name = "Player_" + str(id)
	p.set_script(PlayerScript)
	p.set_multiplayer_authority(id)
	p.position = Vector3(float(players.size()) * 2.0, _height(float(players.size()) * 2.0, 4.0) + 2.0, 4.0)
	p.set("local_control", local_control)
	add_child(p)
	players[id] = p

func request_place_block(pos: Vector3) -> void:
	if multiplayer.multiplayer_peer == null:
		place_block_network(pos)
	elif multiplayer.is_server():
		rpc("place_block_network", pos)
	else:
		rpc_id(1, "request_place_block_rpc", pos)

@rpc("any_peer", "reliable")
func request_place_block_rpc(pos: Vector3) -> void:
	if multiplayer.is_server() and pos.length() < 220.0:
		rpc("place_block_network", pos)

@rpc("authority", "call_local", "reliable")
func place_block_network(pos: Vector3) -> void:
	var block := StaticBody3D.new()
	block.add_to_group("player_blocks")
	block.position = pos
	var mesh_instance := MeshInstance3D.new()
	var box_mesh := BoxMesh.new()
	box_mesh.size = Vector3.ONE
	mesh_instance.mesh = box_mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.58, 0.43, 0.28)
	mesh_instance.material_override = mat
	block.add_child(mesh_instance)
	var collision := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3.ONE
	collision.shape = box
	block.add_child(collision)
	add_child(block)

func request_remove_block(pos: Vector3) -> void:
	if multiplayer.multiplayer_peer == null:
		remove_block_network(pos)
	elif multiplayer.is_server():
		rpc("remove_block_network", pos)
	else:
		rpc_id(1, "request_remove_block_rpc", pos)

@rpc("any_peer", "reliable")
func request_remove_block_rpc(pos: Vector3) -> void:
	if multiplayer.is_server():
		rpc("remove_block_network", pos)

@rpc("authority", "call_local", "reliable")
func remove_block_network(pos: Vector3) -> void:
	for block in get_tree().get_nodes_in_group("player_blocks"):
		if block is Node3D and block.position.distance_to(pos) < 0.15:
			block.queue_free()

func _process(_delta: float) -> void:
	if multiplayer.multiplayer_peer != null and multiplayer.multiplayer_peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED:
		if status_label and status_label.text.begins_with("Sunucuya bağlanılıyor"):
			status_label.text = "Bağlandı • NOVARA dünyasına hoş geldin"
