extends CharacterBody3D
var camera: Camera3D
var headlamp: SpotLight3D
var move_stick := Vector2.ZERO
var walk_speed := 4.4
var standing_eye=1.6
var standing_height=1.7
var surface_multiplier=1.0
var restraint_multiplier=1.0
var ability_multiplier=1.0
var arcade_multiplier=1.0
var party_multiplier=1.0
var foot_distance=0.0
var pitch := 0.0
var walking := false
var bob := 0.0
var crouched=false
var can_crouch=true
var movement_locked=false
const JUMP_VELOCITY := 6.2
var jump_requested := false
var collision: CollisionShape3D
var capsule: CapsuleShape3D

func _ready() -> void:
	collision_mask=7
	floor_snap_length=0.3
	safe_margin=0.01
	collision=CollisionShape3D.new();capsule=CapsuleShape3D.new();capsule.radius=0.3;capsule.height=1.7;collision.shape=capsule;collision.position.y=0.85;add_child(collision)
	camera=Camera3D.new();camera.position.y=1.6;camera.fov=78;camera.near=0.06;camera.far=70;add_child(camera);camera.current=true
	headlamp=SpotLight3D.new()
	headlamp.position=Vector3(0.0,0.22,-0.05)
	headlamp.rotation_degrees=Vector3(-5.0,0.0,0.0)
	headlamp.light_color=Color("f2f7ec")
	headlamp.light_energy=2.6
	headlamp.spot_range=20.0 if OS.has_feature("mobile") else 24.0
	headlamp.spot_attenuation=0.85
	headlamp.spot_angle=48.0
	headlamp.spot_angle_attenuation=0.65
	headlamp.shadow_enabled=true
	headlamp.shadow_bias=0.03
	headlamp.shadow_normal_bias=1.2
	headlamp.shadow_blur=1.0 if OS.has_feature("mobile") else 1.4
	camera.add_child(headlamp)

func look(delta: Vector2,sensitivity: float) -> void:
	rotation.y-=delta.x*sensitivity
	pitch=clampf(pitch-delta.y*sensitivity,-0.65,0.65)
	camera.rotation.x=pitch

func step(dt: float) -> void:
	var keyboard := Vector2(float(Input.is_physical_key_pressed(KEY_D))-float(Input.is_physical_key_pressed(KEY_A)),float(Input.is_physical_key_pressed(KEY_S))-float(Input.is_physical_key_pressed(KEY_W)))
	var v: Vector2 = move_stick if move_stick.length()>0.1 else keyboard.limit_length()
	if movement_locked:v=Vector2.ZERO
	var dir: Vector3 = transform.basis * Vector3(v.x,0,v.y)
	var speed: float=walk_speed*(0.52 if crouched else 1.0)*surface_multiplier*restraint_multiplier*ability_multiplier*arcade_multiplier*party_multiplier
	velocity.x=dir.x*speed
	velocity.z=dir.z*speed
	if jump_requested and is_on_floor() and not crouched and not movement_locked:
		velocity.y=JUMP_VELOCITY;jump_requested=false
	else:
		jump_requested=false
		velocity.y=-0.5 if is_on_floor() else maxf(velocity.y-18.0*dt,-16.0)
	var before := position
	move_and_slide()
	walking=Vector2(position.x-before.x,position.z-before.z).length()>dt*0.1
	if walking:
		var distance=Vector2(position.x-before.x,position.z-before.z).length();bob+=distance*3.4/maxf(1,ability_multiplier)
		if is_on_floor():foot_distance+=distance
	camera.position.y=move_toward(camera.position.y,0.68 if crouched else standing_eye,dt*4.0)+sin(bob)*0.015*(1.0 if walking else 0.2)

func jump() -> bool:
	if movement_locked or crouched or not is_on_floor():return false
	jump_requested=true;return true

func set_crouched(value: bool,forced: bool=false) -> void:
	crouched=value and (can_crouch or forced)
	if capsule:
		capsule.height=0.84 if crouched else standing_height;collision.position.y=capsule.height*0.5

func can_stand() -> bool:
	var shape := CapsuleShape3D.new();shape.radius=0.3;shape.height=standing_height
	# Ignore the supporting floor's numerical contact margin when checking headroom.
	var query := PhysicsShapeQueryParameters3D.new();query.shape=shape;query.transform=Transform3D(Basis.IDENTITY,global_position+Vector3(0,standing_height*.5+.015,0));query.collision_mask=7;query.exclude=[get_rid()];query.margin=0.002
	return get_world_3d().direct_space_state.intersect_shape(query,1).is_empty()
