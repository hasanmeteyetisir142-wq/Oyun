extends CharacterBody3D
var target: CharacterBody3D
var hp := 100.0
var home := Vector3.ZERO
var wait := 1.0
var windup := 0.0
var stun := 0.0
var body: MeshInstance3D
var mat: StandardMaterial3D

func _ready() -> void:
	add_to_group("enemies")
	home = position
	var shape := CapsuleShape3D.new()
	shape.radius = 0.6
	shape.height = 2.2
	var col := CollisionShape3D.new()
	col.shape = shape
	col.position.y = 1.1
	add_child(col)
	mat = StandardMaterial3D.new()
	mat.albedo_color = Color(0.28, 0.12, 0.38)
	mat.roughness = 0.4
	mat.metallic = 0.5
	var mesh := CapsuleMesh.new()
	mesh.radius = 0.6
	mesh.height = 2.2
	mesh.material = mat
	body = MeshInstance3D.new()
	body.mesh = mesh
	body.position.y = 1.1
	add_child(body)
	var orb := SphereMesh.new()
	orb.radius = 0.16
	orb.height = 0.32
	var glow := StandardMaterial3D.new()
	glow.emission_enabled = true
	glow.emission = Color(1.0, 0.2, 0.1)
	orb.material = glow
	var eye := MeshInstance3D.new()
	eye.mesh = orb
	eye.position = Vector3(0, 0.5, -0.55)
	body.add_child(eye)

func take_hit(damage: float, from: Vector3) -> void:
	hp -= damage
	stun = 0.25
	windup = 0.0
	var push := global_position - from
	push.y = 0.0
	velocity = push.normalized() * 5.0
	if hp <= 0.0:
		visible = false
		collision_layer = 0
		await get_tree().create_timer(4.0).timeout
		hp = 100.0
		position = home
		velocity = Vector3.ZERO
		collision_layer = 1
		visible = true

func _physics_process(delta: float) -> void:
	if not visible:
		return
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
	body.scale = Vector3.ONE * (1.2 if windup > 0.0 else 1.0)
	mat.albedo_color = Color(0.9, 0.2, 0.15) if windup > 0.0 else Color(0.28, 0.12, 0.38)
	if not is_on_floor():
		velocity.y -= 22.0 * delta
	move_and_slide()
