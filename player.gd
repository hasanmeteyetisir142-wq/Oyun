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

func _ready() -> void:
	_build_character()
	if local_control:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _build_character() -> void:
	var capsule := CapsuleMesh.new()
	capsule.radius = 0.42
	capsule.height = 1.8
	var visual := MeshInstance3D.new()
	visual.mesh = capsule
	visual.position.y = 0.9
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.30, 0.68, 0.92) if local_control else Color(0.95, 0.62, 0.25)
	visual.material_override = material
	add_child(visual)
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
		camera.position = Vector3(0, 2.0, 6.0)
		camera.current = true
		camera.fov = 75.0
		camera_pivot.add_child(camera)

func _unhandled_input(event: InputEvent) -> void:
	if not local_control:
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		rotate_y(-event.relative.x * 0.003)
		pitch = clamp(pitch - event.relative.y * 0.003, -1.05, 0.55)
		camera_pivot.rotation.x = pitch
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_LEFT:
			_place_block()
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			_remove_block()
		elif event.button_index == MOUSE_BUTTON_MIDDLE:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _physics_process(delta: float) -> void:
	if not local_control:
		global_position = global_position.lerp(remote_target, min(1.0, delta * 12.0))
		rotation.y = lerp_angle(rotation.y, remote_yaw, min(1.0, delta * 12.0))
		return
	if not is_on_floor():
		velocity.y -= gravity * delta
	else:
		if Input.is_action_just_pressed("ui_accept"):
			velocity.y = jump_velocity
	var input_dir := Vector2(
		float(Input.is_key_pressed(KEY_D)) - float(Input.is_key_pressed(KEY_A)),
		float(Input.is_key_pressed(KEY_S)) - float(Input.is_key_pressed(KEY_W))
	).normalized()
	var direction := (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
	if direction:
		velocity.x = direction.x * speed
		velocity.z = direction.z * speed
	else:
		velocity.x = move_toward(velocity.x, 0, speed * 8 * delta)
		velocity.z = move_toward(velocity.z, 0, speed * 8 * delta)
	move_and_slide()
	sync_timer += delta
	if sync_timer >= 0.05 and multiplayer.multiplayer_peer != null and multiplayer.multiplayer_peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED:
		sync_timer = 0.0
		rpc_unreliable("sync_pose", global_position, rotation.y)

@rpc("any_peer", "unreliable")
func sync_pose(pos: Vector3, yaw: float) -> void:
	if not local_control:
		remote_target = pos
		remote_yaw = yaw

func _place_block() -> void:
	var from := camera.global_position
	var to := from + -camera.global_transform.basis.z * 8.0
	var query := PhysicsRayQueryParameters3D.create(from, to)
	query.exclude = [self]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	var place_pos := Vector3(round(to.x), round(to.y), round(to.z))
	if not hit.is_empty():
		place_pos = (hit.position + hit.normal * 0.51).snapped(Vector3.ONE)
	_create_block(place_pos)

func _remove_block() -> void:
	var from := camera.global_position
	var to := from + -camera.global_transform.basis.z * 8.0
	var query := PhysicsRayQueryParameters3D.create(from, to)
	query.exclude = [self]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return
	var collider = hit.collider
	if collider is StaticBody3D and collider.is_in_group("player_blocks"):
		collider.queue_free()

func _create_block(pos: Vector3) -> void:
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
	get_tree().current_scene.add_child(block)
