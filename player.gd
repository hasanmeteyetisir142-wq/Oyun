extends CharacterBody3D
const HEROES := [
	{"name": "Alev (Ates)", "hair": Color(0.75, 0.12, 0.08), "cloth": Color(0.16, 0.07, 0.09), "power": Color(1.0, 0.4, 0.05)},
	{"name": "Deniz (Su)", "hair": Color(0.15, 0.35, 0.85), "cloth": Color(0.82, 0.86, 0.94), "power": Color(0.1, 0.6, 1.0)},
	{"name": "Hikari (Ruzgar)", "hair": Color(0.28, 0.72, 0.48), "cloth": Color(0.92, 0.78, 0.48), "power": Color(0.45, 1.0, 0.72)}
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
var body: Node3D
var anim: AnimationPlayer
var attack_anim := 0.0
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

func switch_hero(index: int) -> void:
	if index < 0 or index >= HEROES.size() or index == hero:
		return
	hero = index
	attack_anim = 0.0
	combo = 0
	_build_model()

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
	model = Node3D.new()
	add_child(model)
	body = Node3D.new()
	model.add_child(body)
	anim = null
	var hair: Color = HEROES[hero]["hair"]
	var cloth: Color = HEROES[hero]["cloth"]
	var power: Color = HEROES[hero]["power"]
	var skin := Color(0.94, 0.72, 0.61)
	var dark := cloth.darkened(0.55)
	# Procedural full-body hero fallback: head, torso, sleeves, legs, boots and hair.
	_part(body, _capsule(0.34, 0.78), cloth, Vector3(0, 1.02, 0))
	_part(body, _capsule(0.22, 0.66), skin, Vector3(0, 1.77, 0))
	_part(body, _capsule(0.25, 0.38), skin, Vector3(0, 2.28, 0))
	_part(body, _capsule(0.29, 0.32), hair, Vector3(0, 2.48, 0.02))
	_part(body, _capsule(0.13, 0.48), hair, Vector3(-0.23, 2.12, 0.03))
	_part(body, _capsule(0.13, 0.48), hair, Vector3(0.23, 2.12, 0.03))
	for side in [-1.0, 1.0]:
		var arm_node := Node3D.new()
		arm_node.position = Vector3(side * 0.42, 1.35, 0)
		body.add_child(arm_node)
		_part(arm_node, _capsule(0.12, 0.62), cloth, Vector3(0, -0.28, 0))
		_part(arm_node, _capsule(0.10, 0.20), skin, Vector3(0, -0.66, 0))
		var leg_node := Node3D.new()
		leg_node.position = Vector3(side * 0.17, 0.62, 0)
		body.add_child(leg_node)
		_part(leg_node, _capsule(0.15, 0.68), dark, Vector3(0, -0.28, 0))
		_part(leg_node, _capsule(0.16, 0.22), power, Vector3(0, -0.66, -0.04))
	# Elemental shoulder accents and a distinct back ornament.
	_part(body, SphereMesh.new(), power, Vector3(-0.34, 1.55, -0.02)).scale = Vector3(0.18, 0.18, 0.18)
	_part(body, SphereMesh.new(), power, Vector3(0.34, 1.55, -0.02)).scale = Vector3(0.18, 0.18, 0.18)
	var ornament := _part(body, _capsule(0.08, 0.62), power, Vector3(0, 1.25, 0.27))
	ornament.rotation.x = PI / 2.0


func _build_fallback_model() -> void:
	# Self-contained stylized hero so the game remains playable without optional GLB files.
	var palette: Dictionary = HEROES[hero]
	var cloth: Color = palette["cloth"]
	var hair: Color = palette["hair"]
	var power: Color = palette["power"]
	body = Node3D.new()
	model.add_child(body)
	_part(body, _capsule(0.34, 0.92), cloth, Vector3(0, 1.02, 0))
	_part(body, SphereMesh.new(), Color(0.94, 0.78, 0.66), Vector3(0, 1.82, 0))
	var hair_mesh := SphereMesh.new()
	hair_mesh.radius = 0.43
	hair_mesh.height = 0.85
	_part(body, hair_mesh, hair, Vector3(0, 2.02, 0.05))
	_part(body, _capsule(0.11, 0.82), cloth.darkened(0.12), Vector3(-0.43, 1.05, 0))
	_part(body, _capsule(0.11, 0.82), cloth.darkened(0.12), Vector3(0.43, 1.05, 0))
	_part(body, _capsule(0.14, 0.9), cloth, Vector3(-0.18, 0.38, 0))
	_part(body, _capsule(0.14, 0.9), cloth, Vector3(0.18, 0.38, 0))
	_part(body, _capsule(0.045, 0.75), power, Vector3(0.52, 1.12, -0.08))

func _setup_animations() -> void:
	var found := body.find_children("*", "Skeleton3D", true, false)
	if found.is_empty():
		return
	var skeleton := found[0] as Skeleton3D
	var lib := AnimationLibrary.new()
	for file in ["res://UAL2_Standard.glb", "res://UAL1_Standard.glb"]:
		if not ResourceLoader.exists(file):
			continue
		var source: Node = (load(file) as PackedScene).instantiate()
		for node in source.find_children("*", "AnimationPlayer", true, false):
			var from := node as AnimationPlayer
			for title in from.get_animation_list():
				var clip := from.get_animation(title).duplicate() as Animation
				for t in range(clip.get_track_count() - 1, -1, -1):
					var bone := String(clip.track_get_path(t).get_concatenated_subnames())
					var kind := clip.track_get_type(t)
					var keep := bone != "root" and skeleton.find_bone(bone) >= 0
					if kind == Animation.TYPE_SCALE_3D or (kind == Animation.TYPE_POSITION_3D and bone != "pelvis"):
						keep = false
					if keep:
						clip.track_set_path(t, NodePath(str(body.get_path_to(skeleton)) + ":" + bone))
					else:
						clip.remove_track(t)
				if not lib.has_animation(title):
					lib.add_animation(title, clip)
		source.free()
	anim = AnimationPlayer.new()
	body.add_child(anim)
	anim.add_animation_library("u", lib)
	var hand := BoneAttachment3D.new()
	skeleton.add_child(hand)
	hand.bone_name = "hand_r"
	var blade := _part(hand, _capsule(0.025, 1.0), HEROES[hero]["power"], Vector3(0, 0.05, 0.45))
	blade.rotation.x = PI / 2.0

# Listedeki ilk bulunan animasyonu oynatir
func _play(names: Array, rate: float = 1.0) -> void:
	if not anim:
		return
	for wanted in names:
		for title in [wanted, wanted + "_Loop"]:
			var full: String = "u/" + title
			if anim.has_animation(full):
				if anim.current_animation != full:
					if not (wanted.begins_with("Sword") or wanted.begins_with("Slide")):
						anim.get_animation(full).loop_mode = Animation.LOOP_LINEAR
					anim.play(full, 0.15, rate)
				return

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
			KEY_1, KEY_2, KEY_3:
				switch_hero(event.keycode - KEY_1)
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
	attack_wait = 0.45
	attack_anim = 0.45
	if anim:
		anim.stop()
	_play([["Sword_Regular_A", "Sword_Regular_B", "Sword_Regular_C"][combo - 1]], 1.8)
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
	attack_anim -= delta
	if attack_anim <= 0.0:
		if dash_left > 0.0:
			_play(["Sword_Dash", "Slide"], 1.5)
		elif moving > 0.5:
			_play(["Jog_Fwd", "Sprint", "Walk_Carry"], 1.6)
		else:
			_play(["Idle", "Idle_FoldArms"])
	rig.global_position = rig.global_position.lerp(global_position + Vector3(0, 1.6, 0), minf(12.0 * delta, 1.0))
	rig.rotation = Vector3(pitch, yaw, 0)
	shake = move_toward(shake, 0.0, delta)
	camera.v_offset = randf_range(-shake, shake)
	camera.h_offset = 0.65 + randf_range(-shake, shake)
