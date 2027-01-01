extends Node3D
const PlayerScript = preload("res://player.gd")
const EnemyScript = preload("res://enemy.gd")
var player: CharacterBody3D
var enemy: CharacterBody3D
var enemies: Array[CharacterBody3D] = []
var quest_label: Label
var defeated_count := 0
var explored_outer := false
var explored_ridge := false
var explored_south := false
var explored_east := false
var hud: Label
var bars: Array[ProgressBar] = []
var minimap: Control
var party_buttons: Array[Button] = []
var party_panel: PanelContainer

func _ready() -> void:
	_sky_and_light()
	_terrain()
	var water := _mesh(PlaneMesh.new(), _pbr(Color(0.06, 0.25, 0.32), 0.04, 6.0), Vector3(70, -1.2, -70))
	water.scale = Vector3(48, 1, 48)
	_scatter()
	_landmarks()
	player = PlayerScript.new()
	player.position = Vector3(0, height(0, 0) + 1.0, 0)
	add_child(player)
	_spawn_enemies()
	_hud()

func height(x: float, z: float) -> float:
	var flat := clampf((Vector2(x, z).length() - 14.0) / 20.0, 0.0, 1.0)
	return (sin(x * 0.07) * 2.5 + cos(z * 0.06) * 2.0 + sin((x + z) * 0.15) * 0.6) * flat

func _pbr(color: Color, rough: float, uv: float) -> StandardMaterial3D:
	var noise := FastNoiseLite.new()
	noise.frequency = 0.03
	var normal := NoiseTexture2D.new()
	normal.noise = noise
	normal.seamless = true
	normal.as_normal_map = true
	var shade := Gradient.new()
	shade.set_color(0, Color(0.7, 0.7, 0.7))
	shade.set_color(1, Color.WHITE)
	var albedo := NoiseTexture2D.new()
	albedo.noise = noise
	albedo.seamless = true
	albedo.color_ramp = shade
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.albedo_texture = albedo
	mat.roughness = rough
	mat.roughness_texture = albedo
	mat.normal_enabled = true
	mat.normal_texture = normal
	mat.uv1_scale = Vector3(uv, uv, uv)
	return mat

func _mesh(mesh: Mesh, mat: Material, pos: Vector3) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = mat
	node.position = pos
	add_child(node)
	return node

func _sky_and_light() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	env.sky.sky_material = ProceduralSkyMaterial.new()
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.fog_enabled = true
	env.fog_light_color = Color(0.65, 0.74, 0.85)
	env.fog_density = 0.006
	var world := WorldEnvironment.new()
	world.environment = env
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-38, -40, 0)
	sun.light_color = Color(1.0, 0.93, 0.82)
	sun.light_energy = 1.3
	sun.shadow_enabled = true
	add_child(sun)

func _terrain() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 420
	for z in range(n + 1):
		for x in range(n + 1):
			var px := float(x - n / 2)
			var pz := float(z - n / 2)
			st.set_uv(Vector2(px, pz) / 120.0)
			st.add_vertex(Vector3(px, height(px, pz), pz))
	for z in range(n):
		for x in range(n):
			var i := z * (n + 1) + x
			for k in [i, i + 1, i + n + 1, i + 1, i + n + 2, i + n + 1]:
				st.add_index(k)
	st.generate_normals()
	st.generate_tangents()
	var ground := _mesh(st.commit(), _pbr(Color(0.25, 0.42, 0.18), 0.95, 30.0), Vector3.ZERO)
	ground.create_trimesh_collision()

func _scatter() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var rock := _pbr(Color(0.42, 0.40, 0.38), 0.85, 2.0)
	var bark := _pbr(Color(0.32, 0.20, 0.12), 0.9, 3.0)
	var leaf := _pbr(Color(0.14, 0.34, 0.15), 0.8, 4.0)
	for i in range(1050):
		var x := rng.randf_range(-202, 202)
		var z := rng.randf_range(-202, 202)
		if Vector2(x, z).length() < 22:
			continue
		var pos := Vector3(x, height(x, z), z)
		if i % 3 == 0:
			var r := _mesh(SphereMesh.new(), rock, pos)
			r.scale = Vector3(rng.randf_range(1, 3), rng.randf_range(0.8, 2), rng.randf_range(1, 3))
			r.rotation = Vector3(rng.randf(), rng.randf() * TAU, rng.randf())
		else:
			var trunk := CylinderMesh.new()
			trunk.top_radius = 0.15
			trunk.bottom_radius = 0.35
			trunk.height = 4.0
			_mesh(trunk, bark, pos + Vector3(0, 2, 0))
			for j in range(4):
				var crown := _mesh(SphereMesh.new(), leaf, pos + Vector3(rng.randf_range(-1, 1), 3.8 + j * 0.6, rng.randf_range(-1, 1)))
				crown.scale = Vector3.ONE * rng.randf_range(1.8, 2.8)

func _landmarks() -> void:
	var stone := _pbr(Color(0.34, 0.36, 0.39), 0.88, 2.0)
	var gold := _pbr(Color(0.72, 0.48, 0.16), 0.42, 1.0)
	var crystal := _pbr(Color(0.12, 0.72, 0.92), 0.22, 1.0)
	crystal.emission_enabled = true
	crystal.emission = Color(0.05, 0.35, 0.65)
	crystal.emission_energy_multiplier = 1.4
	var sites := [Vector3(-150, 0, -150), Vector3(155, 0, -135), Vector3(-155, 0, 155), Vector3(150, 0, 150)]
	for p0 in sites:
		var p: Vector3 = p0
		p.y = height(p.x, p.z)
		for j in range(8):
			var a := TAU * float(j) / 8.0
			var pillar := _mesh(CylinderMesh.new(), stone, p + Vector3(cos(a) * 7.0, 2.0, sin(a) * 7.0))
			pillar.scale = Vector3(0.75, 1.8, 0.75)
			var cap := _mesh(BoxMesh.new(), gold, p + Vector3(cos(a) * 7.0, 4.0, sin(a) * 7.0))
			cap.scale = Vector3(1.1, 0.25, 1.1)
		var core := _mesh(CylinderMesh.new(), crystal, p + Vector3(0, 2.0, 0))
		core.scale = Vector3(0.9, 2.8, 0.9)
		var ring := _mesh(TorusMesh.new(), gold, p + Vector3(0, 0.35, 0))
		ring.scale = Vector3(5.5, 5.5, 5.5)
	var village := Vector3(0, height(0, -42), -42)
	for i in range(5):
		var angle := TAU * float(i) / 5.0
		var house := _mesh(BoxMesh.new(), stone, village + Vector3(cos(angle) * 13.0, 1.4, sin(angle) * 13.0))
		house.scale = Vector3(4.0, 2.8, 4.0)
		var roof := _mesh(PrismMesh.new(), gold, village + Vector3(cos(angle) * 13.0, 4.0, sin(angle) * 13.0))
		roof.scale = Vector3(4.6, 1.5, 4.6)

func _hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var col := VBoxContainer.new()
	col.position = Vector2(30, 760)
	layer.add_child(col)
	hud = Label.new()
	col.add_child(hud)
	for color in [Color(0.35, 0.85, 0.35), Color(0.95, 0.8, 0.2), Color(0.4, 0.6, 1.0), Color(0.9, 0.25, 0.25)]:
		var bar := ProgressBar.new()
		bar.custom_minimum_size = Vector2(360, 14)
		bar.show_percentage = false
		bar.modulate = color
		col.add_child(bar)
		bars.append(bar)
	var help := Label.new()
	help.position = Vector2(30, 20)
	help.text = "WASD hareket | SPACE zipla | SHIFT atil | SOL TIK kombo\nE element becerisi | Q ulti | TAB hedef kilidi | ESC fare"
	layer.add_child(help)
	var forge := Button.new()
	forge.text = "✦  KARAKTER ATÖLYESİ"
	forge.position = Vector2(30, 92)
	forge.custom_minimum_size = Vector2(245, 48)
	forge.add_theme_font_size_override("font_size", 16)
	forge.pressed.connect(func(): get_tree().change_scene_to_file("res://CharacterStudio.tscn"))
	layer.add_child(forge)
	_party_ui(layer)
	_quest_ui(layer)
	minimap = Control.new()
	minimap.position = Vector2(1400, 20)
	minimap.custom_minimum_size = Vector2(180, 180)
	minimap.draw.connect(_draw_map)
	layer.add_child(minimap)


func _party_ui(layer: CanvasLayer) -> void:
	party_panel = PanelContainer.new()
	party_panel.position = Vector2(1330, 250)
	party_panel.custom_minimum_size = Vector2(230, 310)
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color(0.035, 0.055, 0.09, 0.82)
	panel_style.border_color = Color(0.78, 0.72, 0.55, 0.8)
	panel_style.set_border_width_all(2)
	panel_style.set_corner_radius_all(16)
	panel_style.content_margin_left = 12
	panel_style.content_margin_right = 12
	panel_style.content_margin_top = 12
	panel_style.content_margin_bottom = 12
	party_panel.add_theme_stylebox_override("panel", panel_style)
	layer.add_child(party_panel)
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 10)
	party_panel.add_child(stack)
	var heading := Label.new()
	heading.text = "✦  MACERACILAR"
	heading.add_theme_font_size_override("font_size", 18)
	heading.add_theme_color_override("font_color", Color(0.95, 0.87, 0.68))
	stack.add_child(heading)
	var sub := Label.new()
	sub.text = "Karakterini seç"
	sub.add_theme_font_size_override("font_size", 12)
	sub.add_theme_color_override("font_color", Color(0.68, 0.73, 0.82))
	stack.add_child(sub)
	var names := ["✧   ALEV  ·  ATEŞ", "❖   DENİZ  ·  SU", "✦   HIKARI  ·  RÜZGÂR"]
	var colors := [Color(0.95, 0.30, 0.16), Color(0.25, 0.65, 1.0), Color(0.35, 0.85, 0.55)]
	for i in range(names.size()):
		var button := Button.new()
		button.custom_minimum_size = Vector2(195, 66)
		button.text = names[i]
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.add_theme_font_size_override("font_size", 14)
		button.add_theme_color_override("font_color", Color(0.95, 0.96, 1.0))
		var normal := StyleBoxFlat.new()
		normal.bg_color = Color(0.10, 0.13, 0.19, 0.95)
		normal.border_color = colors[i].darkened(0.25)
		normal.set_border_width_all(1)
		normal.set_corner_radius_all(10)
		normal.content_margin_left = 10
		var hover := normal.duplicate()
		hover.bg_color = colors[i].darkened(0.68)
		button.add_theme_stylebox_override("normal", normal)
		button.add_theme_stylebox_override("hover", hover)
		button.pressed.connect(_select_party_member.bind(i))
		stack.add_child(button)
		party_buttons.append(button)
	_refresh_party_ui()

func _select_party_member(index: int) -> void:
	player.call("switch_hero", index)
	_refresh_party_ui()

func _refresh_party_ui() -> void:
	for i in range(party_buttons.size()):
		var button := party_buttons[i]
		if i == int(player.get("hero")):
			button.text = ["✧   ALEV  ·  ATEŞ   ✓", "❖   DENİZ  ·  SU   ✓", "✦   HIKARI  ·  RÜZGÂR   ✓"][i]
			button.modulate = Color(1.0, 0.94, 0.78)
		else:
			button.text = ["✧   ALEV  ·  ATEŞ", "❖   DENİZ  ·  SU", "✦   HIKARI  ·  RÜZGÂR"][i]
			button.modulate = Color(0.72, 0.78, 0.88)

func _draw_map() -> void:
	var c := Vector2(80, 80)
	minimap.draw_circle(c, 80, Color(0, 0, 0, 0.5))
	minimap.draw_circle(c, 5, Color.WHITE)
	for mob in enemies:
		if is_instance_valid(mob) and mob.visible:
			var d := mob.global_position - player.global_position
			minimap.draw_circle(c + (Vector2(d.x, d.z) * 0.30).limit_length(72), 3.5, Color(1.0, 0.25, 0.16))
	for mark in [Vector2(-150, -150), Vector2(155, -135), Vector2(-155, 155), Vector2(150, 150)]:
		minimap.draw_circle(c + mark * 0.30, 4.0, Color(0.2, 0.85, 1.0))

func _process(_delta: float) -> void:
	var enemy_hp: float = float(enemy.get("hp")) if is_instance_valid(enemy) else 0.0
	var values := [player.get("hp"), player.get("stamina"), player.get("energy"), enemy_hp]
	for i in range(4):
		bars[i].value = values[i]
	var wait: float = player.get("skill_wait")
	hud.text = "%s   |   E: %.1f sn   |   Q: %d%%   (alt kirmizi: dusman)" % [player.call("hero_name"), maxf(wait, 0.0), int(values[2])]
	minimap.queue_redraw()
	_refresh_party_ui()
	_update_quests()

func _spawn_enemies() -> void:
	var spots := [Vector3(0, 0, -18), Vector3(24, 0, -32), Vector3(-30, 0, -22), Vector3(48, 0, 18), Vector3(-52, 0, 35), Vector3(82, 0, -70), Vector3(-96, 0, -82), Vector3(118, 0, 64), Vector3(-145, 0, -145), Vector3(150, 0, -130), Vector3(-150, 0, 145), Vector3(145, 0, 150), Vector3(185, 0, 25), Vector3(-185, 0, -20), Vector3(25, 0, 185), Vector3(-25, 0, -185)]
	for i in range(spots.size()):
		var mob := EnemyScript.new()
		mob.set("target", player)
		mob.set("variant", i % 4)
		mob.position = Vector3(spots[i].x, height(spots[i].x, spots[i].z) + 1.0, spots[i].z)
		add_child(mob)
		mob.defeated.connect(_on_enemy_defeated)
		enemies.append(mob)
	if not enemies.is_empty():
		enemy = enemies[0]

func _quest_ui(layer: CanvasLayer) -> void:
	var panel := PanelContainer.new()
	panel.position = Vector2(30, 170)
	panel.custom_minimum_size = Vector2(360, 190)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.025, 0.045, 0.075, 0.88)
	style.border_color = Color(0.72, 0.64, 0.43, 0.85)
	style.set_border_width_all(1)
	style.set_corner_radius_all(12)
	style.content_margin_left = 14
	style.content_margin_right = 14
	style.content_margin_top = 10
	style.content_margin_bottom = 10
	panel.add_theme_stylebox_override("panel", style)
	layer.add_child(panel)
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 7)
	panel.add_child(stack)
	var title := Label.new()
	title.text = "✦  GÖREV GÜNLÜĞÜ"
	title.add_theme_font_size_override("font_size", 16)
	title.add_theme_color_override("font_color", Color(1.0, 0.86, 0.61))
	stack.add_child(title)
	quest_label = Label.new()
	quest_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	quest_label.add_theme_font_size_override("font_size", 13)
	stack.add_child(quest_label)

func _on_enemy_defeated() -> void:
	defeated_count += 1

func _update_quests() -> void:
	if not quest_label:
		return
	var distance := Vector2(player.global_position.x, player.global_position.z).length()
	if distance >= 170.0:
		explored_outer = true
	if player.global_position.z <= -175.0:
		explored_ridge = true
	if player.global_position.z >= 175.0:
		explored_south = true
	if player.global_position.x >= 175.0:
		explored_east = true
	var hunt := "✓" if defeated_count >= 8 else "•"
	var outer := "✓" if explored_outer else "•"
	var ridge := "✓" if explored_ridge else "•"
	var south := "✓" if explored_south else "•"
	var east := "✓" if explored_east else "•"
	quest_label.text = "%s Yaratıkları yen: %d/8\n%s Uzak topraklara ulaş\n%s Kuzeydeki kadim sırtı keşfet\n%s Güney ormanını keşfet\n%s Doğu kristal tapınağını bul" % [hunt, mini(defeated_count, 8), outer, ridge, south, east]
