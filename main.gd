extends Node3D
const PlayerScript = preload("res://player.gd")
const EnemyScript = preload("res://enemy.gd")
var player: CharacterBody3D
var enemy: CharacterBody3D
var hud: Label
var bars: Array[ProgressBar] = []
var minimap: Control

func _ready() -> void:
	_sky_and_light()
	_terrain()
	var water := _mesh(PlaneMesh.new(), _pbr(Color(0.06, 0.25, 0.32), 0.04, 6.0), Vector3(24, -1.2, -24))
	water.scale = Vector3(16, 1, 16)
	_scatter()
	player = PlayerScript.new()
	player.position = Vector3(0, height(0, 0) + 1.0, 0)
	add_child(player)
	enemy = EnemyScript.new()
	enemy.position = Vector3(0, height(0, -10) + 1.0, -10)
	enemy.set("target", player)
	add_child(enemy)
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
	var n := 120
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
	for i in range(100):
		var x := rng.randf_range(-55, 55)
		var z := rng.randf_range(-55, 55)
		if Vector2(x, z).length() < 16:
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
	help.text = "WASD hareket | SPACE zipla | SHIFT atil | SOL TIK kombo\nE beceri | Q ulti | TAB kilitlen | 1-2 karakter | ESC fare"
	layer.add_child(help)
	minimap = Control.new()
	minimap.position = Vector2(1420, 20)
	minimap.draw.connect(_draw_map)
	layer.add_child(minimap)

func _draw_map() -> void:
	var c := Vector2(80, 80)
	minimap.draw_circle(c, 80, Color(0, 0, 0, 0.5))
	minimap.draw_circle(c, 5, Color.WHITE)
	var d := enemy.global_position - player.global_position
	if enemy.visible:
		minimap.draw_circle(c + (Vector2(d.x, d.z) * 3.0).limit_length(74), 6, Color.RED)

func _process(_delta: float) -> void:
	var values := [player.get("hp"), player.get("stamina"), player.get("energy"), enemy.get("hp")]
	for i in range(4):
		bars[i].value = values[i]
	var wait: float = player.get("skill_wait")
	hud.text = "%s   |   E: %.1f sn   |   Q: %d%%   (alt kirmizi: dusman)" % [player.call("hero_name"), maxf(wait, 0.0), int(values[2])]
	minimap.queue_redraw()
