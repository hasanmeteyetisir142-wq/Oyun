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
var left_arm: Node3D
var right_arm: Node3D
var left_leg: Node3D
var right_leg: Node3D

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
	if mesh is SphereMesh:
		var sphere_mesh := mesh as SphereMesh
		sphere_mesh.radial_segments = 24
		sphere_mesh.rings = 16
	elif mesh is CapsuleMesh:
		var capsule_mesh := mesh as CapsuleMesh
		capsule_mesh.radial_segments = 16
		capsule_mesh.rings = 8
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

func _organic_body(profile: Array, color: Color) -> MeshInstance3D:
	# Ring profilleri tek yuzeyde birlestirilir; govde tek parca ve yumusak siluetlidir.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sides := 20
	for ring in range(profile.size()):
		var p: Array = profile[ring]
		for side in range(sides):
			var a := TAU * float(side) / float(sides)
			st.add_vertex(Vector3(cos(a) * float(p[1]), float(p[0]), sin(a) * float(p[2])))
	for ring in range(profile.size() - 1):
		for side in range(sides):
			var a := ring * sides + side
			var b := ring * sides + (side + 1) % sides
			var d := (ring + 1) * sides + side
			var e := (ring + 1) * sides + (side + 1) % sides
			st.add_index(a)
			st.add_index(d)
			st.add_index(b)
			st.add_index(b)
			st.add_index(d)
			st.add_index(e)
	st.generate_normals()
	var mesh := st.commit()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.72
	mat.rim_enabled = true
	mat.rim = 0.22
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = mat
	model.add_child(node)
	return node

func _tapered_limb(top_radius: float, bottom_radius: float, height_value: float) -> CylinderMesh:
	var mesh := CylinderMesh.new()
	mesh.top_radius = top_radius
	mesh.bottom_radius = bottom_radius
	mesh.height = height_value
	mesh.radial_segments = 12
	return mesh

func _build_model() -> void:
	if model:
		model.queue_free()
	model = Node3D.new()
	add_child(model)
	body = model
	anim = null
	var theme: Dictionary = HEROES[hero]
	var hair: Color = theme["hair"]
	var cloth: Color = theme["cloth"]
	var power: Color = theme["power"]
	var skin := Color(1.0, 0.78, 0.66)
	var profile: Array
	if hero == 0:
		# Alev: genis omuz, guclu govde ve yuksek at kuyruğu silueti
		profile = [[0.48, 0.24, 0.18], [0.62, 0.37, 0.24], [0.82, 0.32, 0.21], [1.04, 0.28, 0.19], [1.26, 0.39, 0.23], [1.45, 0.43, 0.23], [1.57, 0.28, 0.18], [1.68, 0.18, 0.15]]
	elif hero == 1:
		# Deniz: daha ince bel, yumusak omuz hatti ve uzun ceket
		profile = [[0.52, 0.21, 0.17], [0.66, 0.30, 0.20], [0.86, 0.25, 0.17], [1.06, 0.22, 0.15], [1.27, 0.31, 0.18], [1.46, 0.35, 0.19], [1.60, 0.24, 0.16], [1.72, 0.16, 0.13]]
	else:
		# Hikari: atletik govde, belirgin bel ve asimetrik tunik
		profile = [[0.55, 0.25, 0.18], [0.70, 0.34, 0.22], [0.90, 0.29, 0.19], [1.10, 0.25, 0.17], [1.30, 0.34, 0.20], [1.48, 0.38, 0.21], [1.62, 0.25, 0.17], [1.74, 0.17, 0.14]]
	_organic_body(profile, cloth)
	_part(model, _capsule(0.12, 0.26), skin, Vector3(0, 1.70, 0))
	var face := _part(model, SphereMesh.new(), skin, Vector3(0, 2.12, 0))
	var skull := _part(model, SphereMesh.new(), hair, Vector3(0, 2.39, -0.015))
	if hero == 0:
		face.scale = Vector3(0.40, 0.46, 0.37)
		skull.scale = Vector3(0.43, 0.30, 0.39)
	elif hero == 1:
		face.scale = Vector3(0.43, 0.50, 0.38)
		skull.scale = Vector3(0.46, 0.34, 0.41)
	else:
		face.scale = Vector3(0.39, 0.44, 0.36)
		skull.scale = Vector3(0.42, 0.29, 0.38)
	if hero == 0:
		# Alev'in yuksek at kuyrugu ve sivri on tutamlari
		var pony := _part(model, _capsule(0.16, 0.72), hair.darkened(0.12), Vector3(0.0, 2.57, 0.32))
		pony.rotation.x = -0.75
		var tie := _part(model, SphereMesh.new(), power, Vector3(0.0, 2.45, 0.25))
		tie.scale = Vector3(0.13, 0.10, 0.12)
	elif hero == 1:
		# Deniz'in uzun, dalgali saclari
		for side in [-1.0, 1.0]:
			var long_lock := _part(model, _capsule(0.11, 0.95), hair, Vector3(side * 0.34, 1.91, 0.02))
			long_lock.rotation.z = side * -0.10
	else:
		# Hikari'nin kisa katli saci ve iki yukari tutami
		for side in [-1.0, 1.0]:
			var tuft := _part(model, _capsule(0.10, 0.46), hair.lightened(0.10), Vector3(side * 0.22, 2.60, -0.02))
			tuft.rotation.z = side * 0.55
	if hero == 0:
		# Alev: alna dogru uzanan sivri percemler ve kisa, daginik sac
		for i in range(5):
			var flame_lock := _part(model, _capsule(0.075, 0.42), hair.lightened(0.12), Vector3(-0.30 + i * 0.15, 2.48, -0.28))
			flame_lock.rotation.z = -0.75 + i * 0.32
		for side in [-1.0, 1.0]:
			var side_lock := _part(model, _capsule(0.12, 0.38), hair.darkened(0.15), Vector3(side * 0.36, 2.18, 0.0))
			side_lock.rotation.z = side * 0.42
	elif hero == 1:
		# Deniz: yuzun iki yanindan omuzlara inen uzun sac tutamlari
		for i in range(5):
			var fringe := _part(model, _capsule(0.075, 0.44), hair.lightened(0.08), Vector3(-0.30 + i * 0.15, 2.43, -0.30))
			fringe.rotation.z = -0.38 + i * 0.16
	else:
		# Hikari: capraz percem, kulak ustu kisa kesim ve arkada sac topuzu
		for i in range(4):
			var fringe := _part(model, _capsule(0.08, 0.50), hair.lightened(0.16), Vector3(-0.26 + i * 0.15, 2.43, -0.31))
			fringe.rotation.z = -0.85 + i * 0.24
		var bun := _part(model, SphereMesh.new(), hair.darkened(0.10), Vector3(0.0, 2.55, 0.28))
		bun.scale = Vector3(0.20, 0.19, 0.20)
	for side in [-1.0, 1.0]:
		var eye := _part(model, SphereMesh.new(), Color(0.10, 0.18, 0.30), Vector3(side * 0.17, 2.16, -0.326))
		eye.scale = Vector3(0.105, 0.14, 0.055)
		var iris := _part(model, SphereMesh.new(), power, Vector3(side * 0.17, 2.15, -0.374))
		iris.scale = Vector3(0.055, 0.085, 0.025)
		var shine := _part(model, SphereMesh.new(), Color.WHITE, Vector3(side * 0.19 - 0.018, 2.20, -0.397))
		shine.scale = Vector3(0.025, 0.035, 0.012)
		var brow := _part(model, _capsule(0.025, 0.19), hair, Vector3(side * 0.17, 2.34, -0.32))
		brow.rotation.z = side * -0.12
	_part(model, _capsule(0.13, 0.12), power, Vector3(0, 1.52, 0))
	for side in [-1.0, 1.0]:
		var coat_tail := _part(model, _capsule(0.105, 0.78), cloth.darkened(0.18), Vector3(side * 0.19, 0.66, -0.18))
		coat_tail.rotation.z = side * -0.10
		var ornament := _part(model, SphereMesh.new(), power.lightened(0.18), Vector3(side * 0.40, 1.48, -0.02))
		ornament.scale = Vector3(0.10, 0.20, 0.10)
	var sash := _part(model, _capsule(0.045, 0.72), power, Vector3(0.22, 1.10, 0.22))
	sash.rotation.z = -0.55
	# Her kahramanin ayirt edici silueti: ates pelerini, su mantosu, ruzgar kanatlari.
	if hero == 0:
		var mantle := _part(model, _capsule(0.20, 0.92), Color(0.48, 0.07, 0.045), Vector3(0, 1.05, 0.25))
		mantle.rotation.x = -0.18
		for side in [-1.0, 1.0]:
			var flare := _part(model, _capsule(0.07, 0.62), power, Vector3(side * 0.30, 0.83, 0.30))
			flare.rotation.z = side * 0.45
	elif hero == 1:
		for side in [-1.0, 1.0]:
			var coat := _part(model, _capsule(0.13, 1.02), Color(0.10, 0.28, 0.58), Vector3(side * 0.27, 0.94, 0.23))
			coat.rotation.z = side * 0.12
			var silver_trim := _part(model, _capsule(0.025, 0.82), Color(0.72, 0.88, 1.0), Vector3(side * 0.28, 0.96, 0.08))
			silver_trim.rotation.z = side * 0.12
	else:
		for side in [-1.0, 1.0]:
			var wing := _part(model, _capsule(0.075, 0.92), Color(0.34, 0.72, 0.48), Vector3(side * 0.48, 1.30, 0.22))
			wing.rotation.z = side * 0.82
			var ribbon := _part(model, _capsule(0.035, 0.70), Color(0.98, 0.84, 0.40), Vector3(side * 0.26, 0.77, 0.32))
			ribbon.rotation.z = side * -0.38
	_part(model, _capsule(0.31, 0.10), Color(0.12, 0.14, 0.20), Vector3(0, 0.76, 0))
	# Daha ayrintili anime-fantastik kiyafet ve yuz detaylari
	var face_shadow := _part(model, SphereMesh.new(), skin.darkened(0.08), Vector3(0, 2.00, -0.31))
	face_shadow.scale = Vector3(0.23, 0.13, 0.07)
	var nose := _part(model, SphereMesh.new(), skin.darkened(0.12), Vector3(0, 2.10, -0.39))
	nose.scale = Vector3(0.035, 0.055, 0.035)
	var mouth := _part(model, _capsule(0.012, 0.07), Color(0.38, 0.12, 0.15), Vector3(0, 2.00, -0.385))
	mouth.rotation.z = PI / 2.0
	for side in [-1.0, 1.0]:
		var ear := _part(model, SphereMesh.new(), skin, Vector3(side * 0.42, 2.13, 0))
		ear.scale = Vector3(0.09, 0.14, 0.07)
		var cuff := _part(model, SphereMesh.new(), power, Vector3(side * 0.43, 2.08, -0.015))
		cuff.scale = Vector3(0.055, 0.07, 0.055)
		var glove := _part(model, _capsule(0.12, 0.24), Color(0.10, 0.12, 0.18), Vector3(side * 0.40, 0.91, 0.02))
		glove.rotation.z = side * 0.12
		var knee := _part(model, SphereMesh.new(), power.darkened(0.25), Vector3(side * 0.16, 0.40, -0.12))
		knee.scale = Vector3(0.15, 0.13, 0.10)
	# Bel kemeri, tokasi ve omuz zirhi
	_part(model, _capsule(0.32, 0.10), Color(0.10, 0.075, 0.055), Vector3(0, 0.91, 0))
	var buckle := _part(model, SphereMesh.new(), Color(0.95, 0.72, 0.30), Vector3(0, 0.91, -0.245))
	buckle.scale = Vector3(0.10, 0.10, 0.045)
	for side in [-1.0, 1.0]:
		var pauldron := _part(model, SphereMesh.new(), cloth.lightened(0.22), Vector3(side * 0.39, 1.48, 0))
		pauldron.scale = Vector3(0.23, 0.16, 0.24)
		var trim := _part(model, _capsule(0.025, 0.30), Color(0.92, 0.72, 0.36), Vector3(side * 0.40, 1.48, -0.17))
		trim.rotation.z = side * 0.35
	# Katmanli etek/ceket panelleri
	for i in range(5):
		var angle := TAU * float(i) / 5.0
		var panel := _part(model, _capsule(0.10, 0.48), cloth.darkened(0.12), Vector3(sin(angle) * 0.25, 0.61, cos(angle) * 0.22))
		panel.rotation.z = sin(angle) * 0.22
		var hem := _part(model, SphereMesh.new(), power.darkened(0.15), Vector3(sin(angle) * 0.25, 0.39, cos(angle) * 0.22))
		hem.scale = Vector3(0.07, 0.06, 0.07)

	for side in [-1.0, 1.0]:
		var shoulder := _part(model, SphereMesh.new(), power, Vector3(side * 0.34, 1.42, 0))
		shoulder.scale = Vector3(0.19, 0.16, 0.20)
	# Insan anatomisine daha yakin, eklemli kol ve bacaklar.
	var arm_base: Color = cloth.lightened(0.04) if hero == 1 else cloth
	var leg_base: Color = Color(0.20, 0.08, 0.10) if hero == 0 else (Color(0.12, 0.22, 0.34) if hero == 1 else Color(0.22, 0.20, 0.12))
	for side in [-1.0, 1.0]:
		var shoulder_cap := _part(model, SphereMesh.new(), cloth.lightened(0.16), Vector3(side * 0.40, 1.43, 0))
		shoulder_cap.scale = Vector3(0.22, 0.20, 0.23)
		var upper_trim := _part(model, _capsule(0.15, 0.12), power.darkened(0.12), Vector3(side * 0.43, 1.30, 0))
		upper_trim.rotation.z = PI / 2.0
	left_arm = Node3D.new()
	left_arm.position = Vector3(-0.39, 1.38, 0)
	model.add_child(left_arm)
	_part(left_arm, _capsule(0.135, 0.42), arm_base, Vector3(0, -0.19, 0))
	_part(left_arm, SphereMesh.new(), skin, Vector3(0, -0.40, 0))
	_part(left_arm, _capsule(0.105, 0.38), skin, Vector3(0, -0.57, 0))
	_part(left_arm, _capsule(0.09, 0.22), skin, Vector3(0, -0.78, -0.015))
	for finger in range(4):
		var digit := _part(left_arm, _capsule(0.022, 0.13), skin, Vector3(-0.055 + finger * 0.036, -0.88, -0.025))
		digit.rotation.z = (finger - 1.5) * 0.12
	right_arm = Node3D.new()
	right_arm.position = Vector3(0.39, 1.38, 0)
	model.add_child(right_arm)
	_part(right_arm, _capsule(0.135, 0.42), arm_base, Vector3(0, -0.19, 0))
	_part(right_arm, SphereMesh.new(), skin, Vector3(0, -0.40, 0))
	_part(right_arm, _capsule(0.105, 0.38), skin, Vector3(0, -0.57, 0))
	_part(right_arm, _capsule(0.09, 0.22), skin, Vector3(0, -0.78, -0.015))
	for finger in range(4):
		var digit := _part(right_arm, _capsule(0.022, 0.13), skin, Vector3(-0.055 + finger * 0.036, -0.88, -0.025))
		digit.rotation.z = (finger - 1.5) * 0.12
	left_leg = Node3D.new()
	left_leg.position = Vector3(-0.16, 0.68, 0)
	model.add_child(left_leg)
	_part(left_leg, _capsule(0.16, 0.43), leg_base, Vector3(0, -0.17, 0))
	_part(left_leg, SphereMesh.new(), cloth.darkened(0.12), Vector3(0, -0.39, 0))
	_part(left_leg, _capsule(0.115, 0.43), leg_base.lightened(0.08), Vector3(0, -0.59, 0))
	_part(left_leg, _capsule(0.15, 0.30), Color(0.10, 0.12, 0.18), Vector3(0, -0.84, 0.07))
	right_leg = Node3D.new()
	right_leg.position = Vector3(0.16, 0.68, 0)
	model.add_child(right_leg)
	_part(right_leg, _capsule(0.16, 0.43), leg_base, Vector3(0, -0.17, 0))
	_part(right_leg, SphereMesh.new(), cloth.darkened(0.12), Vector3(0, -0.39, 0))
	_part(right_leg, _capsule(0.115, 0.43), leg_base.lightened(0.08), Vector3(0, -0.59, 0))
	_part(right_leg, _capsule(0.15, 0.30), Color(0.10, 0.12, 0.18), Vector3(0, -0.84, 0.07))
	# Karaktere gore degisen bot ve bileklik renkleri.
	for side in [-1.0, 1.0]:
		var boot_band := _part(model, _capsule(0.16, 0.08), power, Vector3(side * 0.16, 0.17, -0.01))
		boot_band.rotation.z = PI / 2.0
		var wrist_band := _part(model, _capsule(0.11, 0.09), power, Vector3(side * 0.39, 0.63, 0))
		wrist_band.rotation.z = PI / 2.0
	var blade := _part(right_arm, _capsule(0.035, 0.82), power, Vector3(0, -0.48, 0.16))
	blade.rotation.x = PI / 2.0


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
	var stride := sin(walk) * minf(moving / 4.0, 1.0)
	if left_arm and right_arm and left_leg and right_leg:
		left_arm.rotation.x = -stride * 0.65
		right_arm.rotation.x = stride * 0.65
		left_leg.rotation.x = stride * 0.70
		right_leg.rotation.x = -stride * 0.70
		model.position.y = 0.035 * absf(stride)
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
