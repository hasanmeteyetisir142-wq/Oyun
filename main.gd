extends Node3D

const PlayerScript = preload("res://player.gd")
var players: Dictionary = {}
var world_root: Node3D
var status_label: Label
var address_input: LineEdit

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
	environment.background_mode = Environment.BG_SKY
	environment.sky = Sky.new()
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.68, 0.78, 0.92)
	environment.ambient_light_energy = 0.7
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.environment = environment
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -32, 0)
	sun.light_energy = 1.25
	sun.shadow_enabled = true
	add_child(sun)
	_make_terrain()
	_make_forest()

func _make_terrain() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var size := 100
	var step := 2.0
	for z in range(size):
		for x in range(size):
			var x0 := (float(x) - size / 2.0) * step
			var z0 := (float(z) - size / 2.0) * step
			var a := Vector3(x0, _height(x0, z0), z0)
			var b := Vector3(x0 + step, _height(x0 + step, z0), z0)
			var c := Vector3(x0, _height(x0, z0 + step), z0 + step)
			var d := Vector3(x0 + step, _height(x0 + step, z0 + step), z0 + step)
			_add_triangle(st, a, c, b)
			_add_triangle(st, b, c, d)
	st.generate_normals()
	var mesh := st.commit()
	var terrain := MeshInstance3D.new()
	terrain.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 1.0
	terrain.material_override = mat
	world_root.add_child(terrain)
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(200, 1.5, 200)
	shape.shape = box
	shape.position.y = -1.2
	body.add_child(shape)
	world_root.add_child(body)

func _height(x: float, z: float) -> float:
	var hills := sin(x * 0.045) * 2.2 + cos(z * 0.052) * 1.8
	var ridge := sin((x + z) * 0.025) * 3.0
	var clearing := max(0.0, 1.0 - Vector2(x, z).length() / 28.0)
	return hills + ridge - clearing * 2.0

func _add_triangle(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	for v in [a, b, c]:
		var h := v.y
		var color := Color(0.18, 0.39, 0.24)
		if h > 4.0:
			color = Color(0.38, 0.42, 0.39)
		elif h < -0.5:
			color = Color(0.22, 0.43, 0.29)
		st.set_color(color)
		st.add_vertex(v)

func _make_forest() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 9137
	for i in range(125):
		var x := rng.randf_range(-85, 85)
		var z := rng.randf_range(-85, 85)
		if Vector2(x, z).length() < 13:
			continue
		var y := _height(x, z)
		var tree := Node3D.new()
		tree.position = Vector3(x, y, z)
		world_root.add_child(tree)
		var trunk := MeshInstance3D.new()
		var trunk_mesh := CylinderMesh.new()
		trunk_mesh.top_radius = 0.22
		trunk_mesh.bottom_radius = 0.34
		trunk_mesh.height = 2.4
		trunk.mesh = trunk_mesh
		trunk.position.y = 1.2
		var bark := StandardMaterial3D.new()
		bark.albedo_color = Color(0.29, 0.17, 0.10)
		trunk.material_override = bark
		tree.add_child(trunk)
		var crown := MeshInstance3D.new()
		var crown_mesh := SphereMesh.new()
		crown_mesh.radius = rng.randf_range(1.1, 1.7)
		crown_mesh.height = crown_mesh.radius * 1.8
		crown.mesh = crown_mesh
		crown.position.y = 3.0
		var leaves := StandardMaterial3D.new()
		leaves.albedo_color = Color(0.12 + rng.randf() * 0.08, 0.32 + rng.randf() * 0.12, 0.20)
		crown.material_override = leaves
		tree.add_child(crown)

func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var panel := PanelContainer.new()
	panel.position = Vector2(18, 18)
	panel.custom_minimum_size = Vector2(285, 0)
	layer.add_child(panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	panel.add_child(col)
	var title := Label.new()
	title.text = "NOVARA  /  PRE-ALPHA 0.1"
	title.add_theme_font_size_override("font_size", 18)
	col.add_child(title)
	var info := Label.new()
	info.text = "Yaşayan dünya • Keşfet • İnşa et"
	info.add_theme_color_override("font_color", Color(0.65, 0.82, 0.72))
	col.add_child(info)
	address_input = LineEdit.new()
	address_input.placeholder_text = "Sunucu adresi (örn. 127.0.0.1)"
	address_input.text = "127.0.0.1"
	col.add_child(address_input)
	var host_button := Button.new()
	host_button.text = "Dünya oluştur (Host)"
	host_button.pressed.connect(_host_game)
	col.add_child(host_button)
	var join_button := Button.new()
	join_button.text = "Dünyaya katıl"
	join_button.pressed.connect(_join_game)
	col.add_child(join_button)
	status_label = Label.new()
	status_label.text = "Tek oyunculu keşif hazır"
	status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(status_label)
	var help := Label.new()
	help.text = "WASD: hareket  •  Space: zıpla\nSol tık: blok koy  •  Sağ tık: blok kaldır\nESC: fareyi serbest bırak"
	help.add_theme_font_size_override("font_size", 12)
	col.add_child(help)

func _host_game() -> void:
	var peer := ENetMultiplayerPeer.new()
	var error := peer.create_server(2456, 16)
	if error != OK:
		status_label.text = "Sunucu açılamadı: " + error_string(error)
		return
	multiplayer.multiplayer_peer = peer
	status_label.text = "Dünya açık • Port 2456 • Arkadaşların IP ile katılabilir"
	for id in multiplayer.get_peers():
		rpc_id(id, "_spawn_player_rpc", 1)
		_spawn_player(id, false)

func _join_game() -> void:
	var peer := ENetMultiplayerPeer.new()
	var error := peer.create_client(address_input.text.strip_edges(), 2456)
	if error != OK:
		status_label.text = "Bağlantı başlatılamadı: " + error_string(error)
		return
	multiplayer.multiplayer_peer = peer
	# Remove the temporary offline player; the server assigns the real peer ID.
	for old_player in players.values():
		old_player.queue_free()
	players.clear()
	status_label.text = "Sunucuya bağlanılıyor..."

func _on_peer_connected(id: int) -> void:
	if multiplayer.is_server():
		for existing_id in players.keys():
			rpc_id(id, "_spawn_player_rpc", int(existing_id))
		_spawn_player(id, false)
		rpc("_spawn_player_rpc", id)

func _on_peer_disconnected(id: int) -> void:
	var node_name := "Player_" + str(id)
	if players.has(id):
		players[id].queue_free()
		players.erase(id)
	if status_label:
		status_label.text = "Oyuncu ayrıldı: " + str(id)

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
	p.position = Vector3(float(players.size()) * 2.0, 5.0, 3.0)
	p.set("local_control", local_control)
	add_child(p)
	players[id] = p

func _process(_delta: float) -> void:
	if multiplayer.multiplayer_peer != null and multiplayer.multiplayer_peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED:
		if status_label and status_label.text.begins_with("Sunucuya bağlanılıyor"):
			status_label.text = "Bağlandı • NOVARA dünyasına hoş geldin"
