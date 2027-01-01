extends CharacterBody3D
signal defeated
var variant := 0
var was_defeated := false

var target: CharacterBody3D
var hp := 100.0
var home := Vector3.ZERO
var wait := 1.0
var windup := 0.0
var stun := 0.0
var body: Node3D
var shell_mat: StandardMaterial3D
var glow_mat: StandardMaterial3D
var bone_mat: StandardMaterial3D
var bone_mat: StandardMaterial3D
var anim_time := 0.0

func _ready() -> void:
	add_to_group("enemies")
	home = position
	var shape := CapsuleShape3D.new()
	shape.radius = 0.82
	shape.height = 2.8
	var col := CollisionShape3D.new()
	col.shape = shape
	col.position.y = 1.25
	add_child(col)

	var shell_colors := [Color(0.10, 0.075, 0.13), Color(0.055, 0.16, 0.19), Color(0.18, 0.075, 0.045), Color(0.12, 0.12, 0.16)]
	var glow_colors := [Color(1.0, 0.16, 0.035), Color(0.05, 0.85, 1.0), Color(1.0, 0.48, 0.04), Color(0.65, 0.25, 1.0)]
	var shell_color: Color = shell_colors[clampi(variant, 0, 3)]
	var glow_color: Color = glow_colors[clampi(variant, 0, 3)]
	shell_mat = _mat(shell_color, 0.48, 0.38)
	glow_mat = _mat(glow_color, 0.25, 0.1)
	glow_mat.emission_enabled = true
	glow_mat.emission = glow_color
	glow_mat.emission_energy_multiplier = 1.8
	var dark := _mat(Color(0.025, 0.018, 0.04), 0.5, 0.25)

	body = Node3D.new()
	add_child(body)
	_sphere(Vector3(0, 1.1, 0.05), Vector3(0.86, 0.72, 1.05), shell_mat)
	_sphere(Vector3(0, 1.3, -0.52), Vector3(0.7, 0.66, 0.62), shell_mat)
	_sphere(Vector3(0, 1.56, -0.86), Vector3(0.55, 0.5, 0.52), shell_mat)
	_sphere(Vector3(0, 1.25, -1.22), Vector3(0.42, 0.25, 0.3), dark)
	# Rigides peau, plaques organiques et details de visage
	var hide_mat := _mat(Color(0.20, 0.12, 0.16), 0.82, 0.05)
	bone_mat = _mat(Color(0.38, 0.32, 0.29), 0.72, 0.12)
	var eye_socket := _mat(Color(0.018, 0.012, 0.025), 0.9, 0.0)
	for side in [-1.0, 1.0]:
		_sphere(Vector3(side * 0.29, 1.68, -1.245), Vector3(0.17, 0.14, 0.10), eye_socket)
		_sphere(Vector3(side * 0.29, 1.68, -1.33), Vector3(0.065, 0.055, 0.035), glow_mat)
		_sphere(Vector3(side * 0.29, 1.70, -1.36), Vector3(0.018, 0.035, 0.012), _mat(Color.WHITE, 0.3, 0.0))
		_cone(Vector3(side * 0.18, 1.42, -1.38), Vector3(side * 0.04, -0.32, -0.12), 0.08, 0.34, bone_mat)
		# Grube barkowe i kolce zroznicowanej wielkosci
		_sphere(Vector3(side * 0.69, 1.47, -0.15), Vector3(0.30, 0.24, 0.38), hide_mat)
		_cone(Vector3(side * 0.78, 1.69, -0.12), Vector3(side * 0.35, 0.45, 0.05), 0.16, 0.62, shell_mat)
		_sphere(Vector3(side * 0.72, 1.10, 0.52), Vector3(0.18, 0.28, 0.22), hide_mat)
	# Szczeka i nierowne kly
	_sphere(Vector3(0, 1.12, -1.30), Vector3(0.34, 0.16, 0.34), hide_mat)
	for tooth in range(5):
		var tx := -0.25 + float(tooth) * 0.125
		_cone(Vector3(tx, 1.12, -1.53), Vector3(0, -0.18, -0.12), 0.035, 0.16, bone_mat)
	# Pancerne segmenty wzdluz grzbietu
	for plate in range(6):
		var z_plate := 0.68 - float(plate) * 0.34
		var ridge := _sphere(Vector3(0, 1.78 + sin(float(plate) * 0.5) * 0.06, z_plate), Vector3(0.30, 0.20, 0.28), hide_mat)
		ridge.rotation.z = 0.10 if plate % 2 == 0 else -0.10
		_cone(Vector3(0, 1.93, z_plate), Vector3(0, 0.55, 0.18), 0.13, 0.42, bone_mat)
	# Her bacaga eklem ve dis plaka ekleyerek silueti guclendir
	for side in [-1.0, 1.0]:
		for front in [-1.0, 1.0]:
			var z_joint := -0.58 if front < 0.0 else 0.62
			_sphere(Vector3(side * 0.55, 0.56, z_joint), Vector3(0.22, 0.20, 0.24), hide_mat)
			_sphere(Vector3(side * 0.55, 0.28, z_joint - 0.15), Vector3(0.24, 0.12, 0.28), bone_mat)
	# Kemerli, bolumlu kuyruk
	for ring in range(5):
		var ring_z := 0.98 + float(ring) * 0.30
		var ring_size := 0.29 - float(ring) * 0.035
		_sphere(Vector3(0, 0.95 - float(ring) * 0.08, ring_z), Vector3(ring_size, ring_size * 0.85, ring_size), hide_mat)


	for side in [-1.0, 1.0]:
		_sphere(Vector3(side * 0.29, 1.68, -1.28), Vector3(0.11, 0.09, 0.07), glow_mat)
		_cone(Vector3(side * 0.39, 2.0, -0.78), Vector3(side * 0.12, 0.65, 0), 0.2, 0.7, shell_mat)
		_cone(Vector3(side * 0.72, 1.55, -0.28), Vector3(side * 0.5, 0.18, 0), 0.17, 0.48, shell_mat)
		_sphere(Vector3(side * 0.48, 1.23, -0.76), Vector3(0.09, 0.22, 0.13), glow_mat)

	for i in range(4):
		var z := 0.5 - float(i) * 0.38
		_cone(Vector3(0, 1.78, z), Vector3(0, 0.7, 0.25), 0.22, 0.58, shell_mat)
		_sphere(Vector3(0, 1.58, z - 0.12), Vector3(0.07, 0.11, 0.2), glow_mat)

	for side in [-1.0, 1.0]:
		for front in [-1.0, 1.0]:
			var z_pos := -0.58 if front < 0.0 else 0.62
			_capsule(Vector3(side * 0.55, 0.62, z_pos), Vector3(0.25, 0.58, 0.25), shell_mat)
			_sphere(Vector3(side * 0.55, 0.2, z_pos - 0.15), Vector3(0.29, 0.17, 0.34), dark)
			for claw in range(3):
				_cone(Vector3(side * 0.55 + (float(claw) - 1.0) * 0.14, 0.12, z_pos - 0.38), Vector3(0, -0.15, -0.3), 0.07, 0.28, glow_mat)

	for i in range(4):
		var t := float(i)
		_sphere(Vector3(0, 0.95 - t * 0.09, 0.9 + t * 0.32), Vector3(0.34 - t * 0.055, 0.3 - t * 0.05, 0.38), shell_mat)
	_cone(Vector3(0, 0.6, 2.05), Vector3(0, 0.2, 0.5), 0.2, 0.58, glow_mat)
	_build_variant_features()

func _build_variant_features() -> void:
	# Each creature gets a distinct silhouette and elemental details.
	match variant:
		0: # Ember brute: crown horns and molten shoulder vents.
			for side in [-1.0, 1.0]:
				_cone(Vector3(side * 0.48, 2.0, -0.65), Vector3(side * 0.18, 0.9, -0.15), 0.24, 1.0, glow_mat)
				_sphere(Vector3(side * 0.82, 1.55, -0.1), Vector3(0.2, 0.16, 0.2), glow_mat)
			for i in range(3):
				_cone(Vector3(0, 1.98, 0.35 + i * 0.24), Vector3(0, 0.8, 0.2), 0.18, 0.62, shell_mat)
		1: # Tide stalker: swept fins and a luminous dorsal ridge.
			for side in [-1.0, 1.0]:
				var fin := _sphere(Vector3(side * 0.88, 1.35, 0.15), Vector3(0.12, 0.48, 0.72), glow_mat)
				fin.rotation.z = side * -0.35
			for i in range(5):
				_sphere(Vector3(0, 1.9, 0.55 - i * 0.28), Vector3(0.11, 0.12, 0.22), glow_mat)
		2: # Gale hunter: branching antlers and narrow wind blades.
			for side in [-1.0, 1.0]:
				_cone(Vector3(side * 0.38, 1.95, -0.55), Vector3(side * 0.65, 1.0, 0.0), 0.14, 1.05, bone_mat)
				_cone(Vector3(side * 0.72, 2.45, -0.55), Vector3(side * 0.35, 0.65, 0.0), 0.10, 0.7, glow_mat)
				var blade := _sphere(Vector3(side * 0.95, 1.4, 0.1), Vector3(0.08, 0.38, 0.8), glow_mat)
				blade.rotation.z = side * 0.3
		3: # Rift guardian: extra asymmetric horns and crystal growths.
			_cone(Vector3(-0.42, 2.05, -0.62), Vector3(-0.5, 0.9, -0.1), 0.22, 1.1, shell_mat)
			_cone(Vector3(0.45, 1.95, -0.62), Vector3(0.65, 0.8, 0.1), 0.18, 0.9, glow_mat)
			for side in [-1.0, 1.0]:
				_sphere(Vector3(side * 0.82, 1.25, -0.45), Vector3(0.14, 0.34, 0.18), glow_mat)

func _mat(color: Color, rough: float, metal: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rough
	m.metallic = metal
	return m

func _sphere(pos: Vector3, size: Vector3, material: Material) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	node.position = pos
	node.scale = size
	body.add_child(node)
	return node

func _capsule(pos: Vector3, size: Vector3, material: Material) -> void:
	var node := MeshInstance3D.new()
	node.mesh = CapsuleMesh.new()
	node.material_override = material
	node.position = pos
	node.scale = size * 1.5
	body.add_child(node)

func _cone(pos: Vector3, direction: Vector3, radius: float, height: float, material: Material) -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.015
	mesh.bottom_radius = radius
	mesh.height = height
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	node.position = pos
	node.look_at(pos + direction.normalized(), Vector3.UP)
	node.rotate_object_local(Vector3.RIGHT, -PI / 2.0)
	body.add_child(node)

func take_hit(damage: float, from: Vector3) -> void:
	hp -= damage
	stun = 0.25
	windup = 0.0
	var push := global_position - from
	push.y = 0.0
	velocity = push.normalized() * 5.0
	if hp <= 0.0:
		if not was_defeated:
			was_defeated = true
			defeated.emit()
		visible = false
		collision_layer = 0
		await get_tree().create_timer(4.0).timeout
		hp = 100.0
		was_defeated = false
		position = home
		velocity = Vector3.ZERO
		collision_layer = 1
		visible = true

func _physics_process(delta: float) -> void:
	if not visible:
		return
	anim_time += delta
	wait -= delta
	stun -= delta
	var to := target.global_position - global_position
	var flat := Vector3(to.x, 0, to.z)
	if stun <= 0.0:
		velocity.x = 0.0
		velocity.z = 0.0
		rotation.y = atan2(-flat.x, -flat.z)
		if windup > 0.0:
			windup -= delta
			if windup <= 0.0 and to.length() < 3.0:
				target.call("hurt", 15.0)
		elif flat.length() < 2.2:
			if wait <= 0.0:
				windup = 0.6
				wait = 2.0
		elif flat.length() < 25.0:
			velocity.x = flat.normalized().x * 3.0
			velocity.z = flat.normalized().z * 3.0

	body.position.y = 0.04 + sin(anim_time * 5.0) * (0.05 if flat.length() > 2.5 else 0.02)
	body.scale = Vector3.ONE * (1.12 if windup > 0.0 else 1.0)
	glow_mat.emission_energy_multiplier = 4.5 if windup > 0.0 else 2.8
	shell_mat.albedo_color = Color(0.24, 0.07, 0.12) if windup > 0.0 else Color(0.11, 0.07, 0.2)
	if not is_on_floor():
		velocity.y -= 22.0 * delta
	move_and_slide()
