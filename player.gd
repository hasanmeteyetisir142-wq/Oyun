extends CharacterBody3D
var local_control := true
var gravity := 22.0
var speed := 7.5
var jump_velocity := 8.0
var camera_pivot: Node3D
var camera: Camera3D
var pitch := -0.28
var sync_timer := 0.0
var remote_target := Vector3.ZERO
var remote_yaw := 0.0

# Ozgun karakterler: isim, sac, kiyafet, goz ve element rengi
const HEROES := [
	{"name": "Alev - Ates", "hair": Color(0.85, 0.16, 0.12), "cloth": Color(0.22, 0.08, 0.10), "eye": Color(1.0, 0.65, 0.1), "power": Color(1.0, 0.35, 0.05, 0.45)},
	{"name": "Deniz - Su", "hair": Color(0.18, 0.45, 0.95), "cloth": Color(0.90, 0.93, 0.98), "eye": Color(0.1, 0.8, 1.0), "power": Color(0.1, 0.55, 1.0, 0.45)},
	{"name": "Yaprak - Ruzgar", "hair": Color(0.93, 0.86, 0.55), "cloth": Color(0.13, 0.48, 0.38), "eye": Color(0.2, 0.9, 0.5), "power": Color(0.3, 1.0, 0.7, 0.45)}
]
var hero := 0
var visual: Node3D
var legs: Array[Node3D] = []
var arms: Array[Node3D] = []
var glider: MeshInstance3D
var name_tag: Label3D
var walk_time := 0.0
var skill_wait := 0.0

func _ready() -> void:
	_build_character()
	remote_target = global_position
	if local_control:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _part(parent: Node3D, mesh: Mesh, color: Color, pos: Vector3) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.position = pos
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.8
	part.material_override = mat
	parent.add_child(part)
	return part

func _box(x: float, y: float, z: float) -> BoxMesh:
	var mesh := BoxMesh.new()
	mesh.size = Vector3(x, y, z)
	return mesh

func _ball(r: float) -> SphereMesh:
	var mesh := SphereMesh.new()
	mesh.radius = r
	mesh.height = r * 2.0
	return mesh

func _limb(pos: Vector3, size: Vector3, color: Color) -> Node3D:
	var joint := Node3D.new()
	joint.position = pos
	visual.add_child(joint)
	_part(joint, _box(size.x, size.y, size.z), color, Vector3(0, -size.y / 2.0, 0))
	return joint

func _build_model() -> void:
	if visual:
		visual.queue_free()
	legs.clear()
	arms.clear()
	visual = Node3D.new()
	add_child(visual)
	var data: Dictionary = HEROES[hero]
	var hair: Color = data["hair"]
	var cloth: Color = data["cloth"]
	var eye: Color = data["eye"]
	var skin := Color(1.0, 0.82, 0.70)
	var dark := Color(0.12, 0.10, 0.14)
	var gold := Color(0.95, 0.76, 0.28)
	for side in [-1.0, 1.0]:
		var s: float = side
		legs.append(_limb(Vector3(s * 0.13, 0.72, 0), Vector3(0.17, 0.72, 0.2), dark))
		arms.append(_limb(Vector3(s * 0.34, 1.28, 0), Vector3(0.12, 0.58, 0.14), skin))
		_part(visual, _box(0.09, 0.11, 0.03), eye, Vector3(s * 0.1, 1.54, -0.265))
	var coat := CylinderMesh.new()
	coat.top_radius = 0.22
	coat.bottom_radius = 0.40
	coat.height = 0.65
	_part(visual, coat, cloth, Vector3(0, 0.98, 0))
	_part(visual, _box(0.46, 0.08, 0.36), gold, Vector3(0, 1.02, 0))
	_part(visual, _ball(0.08), eye, Vector3(0, 1.17, -0.27))
	_part(visual, _ball(0.27), skin, Vector3(0, 1.55, 0))
	_part(visual, _ball(0.29), hair, Vector3(0, 1.62, 0.06))
	_part(visual, _box(0.42, 0.1, 0.12), hair, Vector3(0, 1.74, -0.21))
	if hero == 0:
		_part(visual, _box(0.16, 0.55, 0.14), hair, Vector3(0, 1.38, 0.36))
	elif hero == 1:
		_part(visual, _box(0.5, 0.65, 0.12), hair, Vector3(0, 1.32, 0.27))
	else:
		for side in [-1.0, 1.0]:
			var s: float = side
			_part(visual, _ball(0.14), hair, Vector3(s * 0.31, 1.75, 0.08))
	glider = _part(visual, _box(2.2, 0.05, 0.7), data["power"], Vector3(0, 1.75, 0.45))
	glider.visible = false
	name_tag.text = data["name"]

func _build_character() -> void:
	name_tag = Label3D.new()
	name_tag.position.y = 2.2
	name_tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	name_tag.font_size = 40
	add_child(name_tag)
	_build_model()
	var collision := CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = 0.42
	shape.height = 1.8
	collision.shape = shape
	collision.position.y = 0.9
	add_child(collision)
	if local_control:
		camera_pivot = Node3D.new()
		camera_pivot.position = Vector3(0, 1.45, 0)
		add_child(camera_pivot)
		camera = Camera3D.new()
		camera.position = Vector3(0, 1.4, 5.0)
		camera.current = true
		camera.fov = 74.0
		camera_pivot.add_child(camera)
		camera_pivot.rotation.x = pitch

func _unhandled_input(event: InputEvent) -> void:
	if not local_control:
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		rotate_y(-event.relative.x * 0.003)
		pitch = clamp(pitch - event.relative.y * 0.003, -1.05, 0.55)
		camera_pivot.rotation.x = pitch
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		elif event.keycode >= KEY_1 and event.keycode <= KEY_3:
			set_hero(event.keycode - KEY_1)
			if _online():
				rpc("set_hero", hero)
		elif event.keycode == KEY_E and skill_wait <= 0.0:
			skill_wait = 2.0
			use_skill()
			if _online():
				rpc("use_skill")
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_LEFT:
			_place_block()
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			_remove_block()
		elif event.button_index == MOUSE_BUTTON_MIDDLE:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _online() -> bool:
	return multiplayer.multiplayer_peer != null and multiplayer.multiplayer_peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED

@rpc("authority", "reliable")
func set_hero(index: int) -> void:
	hero = clampi(index, 0, HEROES.size() - 1)
	_build_model()

@rpc("authority", "reliable")
func use_skill() -> void:
	var data: Dictionary = HEROES[hero]
	var wave := _part(self, _ball(1.0), data["power"], Vector3(0, 0.9, 0))
	var mat: StandardMaterial3D = wave.material_override
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.emission_enabled = true
	mat.emission = data["power"]
	var tween := create_tween()
	tween.tween_property(wave, "scale", Vector3.ONE * 5.0, 0.5)
	tween.parallel().tween_property(mat, "albedo_color:a", 0.0, 0.5)
	tween.tween_callback(wave.queue_free)

func _physics_process(delta: float) -> void:
	skill_wait -= delta
	if not local_control:
		var moved := global_position.distance_to(remote_target)
		global_position = global_position.lerp(remote_target, min(1.0, delta * 12.0))
		rotation.y = lerp_angle(rotation.y, remote_yaw, min(1.0, delta * 12.0))
		_animate(delta, moved > 0.05)
		return
	var gliding := false
	if not is_on_floor():
		velocity.y -= gravity * delta
		if Input.is_key_pressed(KEY_SPACE) and velocity.y < -2.0:
			velocity.y = -2.0
			gliding = true
	elif Input.is_key_pressed(KEY_SPACE):
		velocity.y = jump_velocity
	glider.visible = gliding
	var run := speed * (1.7 if Input.is_key_pressed(KEY_SHIFT) else 1.0)
	var input_dir := Vector2(
		float(Input.is_key_pressed(KEY_D)) - float(Input.is_key_pressed(KEY_A)),
		float(Input.is_key_pressed(KEY_S)) - float(Input.is_key_pressed(KEY_W))
	).normalized()
	var direction := (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
	if direction.length() > 0.01:
		velocity.x = move_toward(velocity.x, direction.x * run, speed * 9.0 * delta)
		velocity.z = move_toward(velocity.z, direction.z * run, speed * 9.0 * delta)
	else:
		velocity.x = move_toward(velocity.x, 0.0, speed * 8.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, speed * 8.0 * delta)
	move_and_slide()
	_animate(delta, direction.length() > 0.01 and is_on_floor())
	sync_timer += delta
	if sync_timer >= 0.05 and _online():
		sync_timer = 0.0
		rpc("sync_pose", global_position, rotation.y)

func _animate(delta: float, walking: bool) -> void:
	walk_time += delta * 10.0
	var swing := sin(walk_time) * 0.6 if walking else 0.0
	for i in range(legs.size()):
		var dir := 1.0 if i == 0 else -1.0
		legs[i].rotation.x = swing * dir
		arms[i].rotation.x = -swing * dir

@rpc("any_peer", "unreliable")
func sync_pose(pos: Vector3, yaw: float) -> void:
	if not local_control:
		remote_target = pos
		remote_yaw = yaw

func _place_block() -> void:
	var from := camera.global_position
	var to := from + -camera.global_transform.basis.z * 12.0
	var query := PhysicsRayQueryParameters3D.create(from, to)
	query.exclude = [self]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	var place_pos := Vector3(round(to.x), round(to.y), round(to.z))
	if not hit.is_empty():
		place_pos = (hit.position + hit.normal * 0.51).snapped(Vector3.ONE)
	var scene := get_tree().current_scene
	if scene.has_method("request_place_block"):
		scene.request_place_block(place_pos)

func _remove_block() -> void:
	var from := camera.global_position
	var to := from + -camera.global_transform.basis.z * 12.0
	var query := PhysicsRayQueryParameters3D.create(from, to)
	query.exclude = [self]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return
	var collider = hit.collider
	if collider is StaticBody3D and collider.is_in_group("player_blocks"):
		var scene := get_tree().current_scene
		if scene.has_method("request_remove_block"):
			scene.request_remove_block(collider.global_position)
