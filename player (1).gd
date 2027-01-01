extends CharacterBody3D
const HEROES := [
	{"name": "Alev (Ates)", "hair": Color(0.75, 0.12, 0.08), "cloth": Color(0.16, 0.07, 0.09), "power": Color(1.0, 0.4, 0.05)},
	{"name": "Deniz (Su)", "hair": Color(0.15, 0.35, 0.85), "cloth": Color(0.82, 0.86, 0.94), "power": Color(0.1, 0.6, 1.0)}
]
var hp := 100.0
var stamina := 100.0
var energy := 0.0
var skill_wait := 0.0
var hero := 0
var combo := 0
var combo_left := 0.0
var attack_wait := 0.0
var dash_left := 0.0
var shake := 0.0
var walk := 0.0
var pitch := -0.2
var yaw := 0.0
var locked: Node3D
var model: Node3D
var joints: Array[Node3D] = []
var cape: Node3D
var rig: Node3D
var arm: SpringArm3D
var camera: Camera3D

func _ready() -> void:
	var col := CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = 0.35
	shape.height = 1.8
	col.shape = shape
	col.position.y = 0.9
	add_child(col)
	_build_model()
	rig = Node3D.new()
	rig.top_level = true
	add_child(rig)
	rig.global_position = global_position + Vector3(0, 1.6, 0)
	arm = SpringArm3D.new()
	arm.spring_length = 4.5
	var probe := SphereShape3D.new()
	probe.radius = 0.25
	arm.shape = probe
	arm.add_excluded_object(get_rid())
	rig.add_child(arm)
	camera = Camera3D.new()
	camera.h_offset = 0.65
	camera.current = true
	arm.add_child(camera)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func hero_name() -> String:
	return HEROES[hero]["name"]

func _part(parent: Node3D, mesh: Mesh, color: Color, pos: Vector3) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = pos
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.65
	mat.rim_enabled = true
	mat.rim = 0.3
	node.material_override = mat
	parent.add_child(node)
	return node

func _capsule(r: float, h: float) -> CapsuleMesh:
	var mesh := CapsuleMesh.new()
	mesh.radius = r
	mesh.height = h
	return mesh

func _joint(pos: Vector3, r: float, length: float, color: Color) -> Node3D:
	var joint := Node3D.new()
	joint.position = pos
	model.add_child(joint)
	_part(joint, _capsule(r, length), color, Vector3(0, -length / 2.0, 0))
	return joint

func _build_model() -> void:
	if model:
		model.queue_free()
	joints.clear()
	model = Node3D.new()
	add_child(model)
	var data: Dictionary = HEROES[hero]
	var hair: Color = data["hair"]
	var cloth: Color = data["cloth"]
	var skin := Color(0.96, 0.78, 0.66)
	var dark := Color(0.1, 0.09, 0.12)
	joints.append(_joint(Vector3(-0.12, 0.92, 0), 0.09, 0.92, dark))
	joints.append(_joint(Vector3(0.12, 0.92, 0), 0.09, 0.92, dark))
	joints.append(_joint(Vector3(-0.28, 1.45, 0), 0.06, 0.65, skin))
	joints.append(_joint(Vector3(0.28, 1.45, 0), 0.06, 0.65, skin))
	_part(model, _capsule(0.2, 0.72), cloth, Vector3(0, 1.22, 0))
	var head := SphereMesh.new()
	head.radius = 0.16
	head.height = 0.36
	_part(model, head, skin, Vector3(0, 1.7, 0))
	_part(model, head, hair, Vector3(0, 1.75, 0.05)).scale = Vector3(1.15, 1.05, 1.15)
	for x in [-0.055, 0.055]:
		var px: float = x
		_part(model, _capsule(0.018, 0.05), dark, Vector3(px, 1.7, -0.155))
	cape = Node3D.new()
	cape.position = Vector3(0, 1.48, 0.18)
	model.add_child(cape)
	_part(cape, _capsule(0.2, 0.95), hair, Vector3(0, -0.45, 0.03)).scale = Vector3(1.2, 1.0, 0.2)
	var blade := _part(joints[3], _capsule(0.035, 1.1), data["power"], Vector3(0, -0.65, -0.5))
	blade.rotation.x = PI / 2.0

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		yaw -= event.relative.x * 0.003
		pitch = clampf(pitch - event.relative.y * 0.003, -1.0, 0.4)
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			_attack()
		else:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_ESCAPE:
				Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
			KEY_SHIFT:
				if stamina >= 25.0:
					stamina -= 25.0
					dash_left = 0.18
			KEY_TAB:
				locked = null if locked else get_tree().get_first_node_in_group("enemies") as Node3D
			KEY_1, KEY_2:
				hero = event.keycode - KEY_1
				_build_model()
			KEY_E:
				if skill_wait <= 0.0:
					skill_wait = 5.0
					_blast(4.5, 25.0)
			KEY_Q:
				if energy >= 100.0:
					energy = 0.0
					_blast(9.0, 60.0)

func _attack() -> void:
	if attack_wait > 0.0:
		return
	combo = combo % 3 + 1 if combo_left > 0.0 else 1
	combo_left = 0.8
	attack_wait = 0.32
	for enemy in get_tree().get_nodes_in_group("enemies"):
		var to: Vector3 = enemy.global_position - global_position
		if enemy.visible and to.length() < 2.8:
			model.rotation.y = atan2(-to.x, -to.z) - rotation.y
			_hit(enemy, 6.0 + combo * 3.0)

func _blast(radius: float, damage: float) -> void:
	var sphere := SphereMesh.new()
	var wave := _part(self, sphere, HEROES[hero]["power"], Vector3(0, 0.9, 0))
	var mat: StandardMaterial3D = wave.material_override
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color.a = 0.4
	var tween := create_tween()
	tween.tween_property(wave, "scale", Vector3.ONE * radius * 2.0, 0.35)
	tween.parallel().tween_property(mat, "albedo_color:a", 0.0, 0.35)
	tween.tween_callback(wave.queue_free)
	shake = 0.2
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if enemy.visible and global_position.distance_to(enemy.global_position) < radius:
			_hit(enemy, damage)

func _hit(enemy: Node3D, damage: float) -> void:
	enemy.call("take_hit", damage, global_position)
	energy = minf(energy + 10.0, 100.0)
	shake = maxf(shake, 0.12)
	var sparks := CPUParticles3D.new()
	var dot := SphereMesh.new()
	dot.radius = 0.04
	dot.height = 0.08
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = HEROES[hero]["power"]
	dot.material = mat
	sparks.mesh = dot
	sparks.amount = 24
	sparks.one_shot = true
	sparks.explosiveness = 1.0
	sparks.lifetime = 0.4
	sparks.spread = 180.0
	sparks.initial_velocity_min = 3.0
	sparks.initial_velocity_max = 6.0
	get_parent().add_child(sparks)
	sparks.global_position = enemy.global_position + Vector3(0, 1.1, 0)
	sparks.emitting = true
	get_tree().create_timer(1.0).timeout.connect(sparks.queue_free)
	Engine.time_scale = 0.05
	await get_tree().create_timer(0.06, true, false, true).timeout
	Engine.time_scale = 1.0

func hurt(damage: float) -> void:
	if dash_left > 0.0:
		return
	hp -= damage
	shake = 0.2
	if hp <= 0.0:
		hp = 100.0
		global_position = Vector3(0, 1.5, 0)

func _physics_process(delta: float) -> void:
	skill_wait -= delta
	attack_wait -= delta
	combo_left -= delta
	dash_left -= delta
	stamina = minf(stamina + 18.0 * delta, 100.0)
	var input := Vector2(
		float(Input.is_key_pressed(KEY_D)) - float(Input.is_key_pressed(KEY_A)),
		float(Input.is_key_pressed(KEY_S)) - float(Input.is_key_pressed(KEY_W))).normalized()
	var dir := Basis(Vector3.UP, yaw) * Vector3(input.x, 0, input.y)
	var speed := 6.0
	if dash_left > 0.0:
		speed = 22.0
		if dir == Vector3.ZERO:
			dir = -model.global_transform.basis.z
	velocity.x = move_toward(velocity.x, dir.x * speed, 120.0 * delta)
	velocity.z = move_toward(velocity.z, dir.z * speed, 120.0 * delta)
	if not is_on_floor():
		velocity.y -= 22.0 * delta
	elif Input.is_key_pressed(KEY_SPACE):
		velocity.y = 8.0
	move_and_slide()
	if locked and locked.visible:
		var to := locked.global_position - global_position
		yaw = lerp_angle(yaw, atan2(-to.x, -to.z), 8.0 * delta)
		model.rotation.y = lerp_angle(model.rotation.y, atan2(-to.x, -to.z), 12.0 * delta)
	elif dir.length() > 0.1 and attack_wait <= 0.0:
		model.rotation.y = lerp_angle(model.rotation.y, atan2(-dir.x, -dir.z), 12.0 * delta)
	var moving := Vector2(velocity.x, velocity.z).length()
	walk += delta * moving * 1.6
	var swing := sin(walk) * minf(moving / 6.0, 1.0) * 0.7
	joints[0].rotation.x = swing
	joints[1].rotation.x = -swing
	joints[2].rotation.x = -swing
	joints[3].rotation.x = 0.4 + sin((0.32 - attack_wait) / 0.32 * PI) * (1.6 + combo * 0.3) if attack_wait > 0.0 else swing
	cape.rotation.x = lerpf(cape.rotation.x, -minf(moving * 0.09, 1.1) + sin(walk) * 0.08, 6.0 * delta)
	rig.global_position = rig.global_position.lerp(global_position + Vector3(0, 1.6, 0), minf(12.0 * delta, 1.0))
	rig.rotation = Vector3(pitch, yaw, 0)
	shake = move_toward(shake, 0.0, delta)
	camera.v_offset = randf_range(-shake, shake)
	camera.h_offset = 0.65 + randf_range(-shake, shake)
