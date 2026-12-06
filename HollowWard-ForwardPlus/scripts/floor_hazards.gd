extends RefCounted
var game
var slow_left=0.0
var wet=false
var material: ShaderMaterial
var slip_state: String = "none"
var slip_vel := Vector3.ZERO
var slip_friction: float = 9.0
var slip_time: float = 0.0
var rise_time: float = 0.0
var slip_side: float = 1.0
var slip_start_eye: float = 1.6
var slip_bounce_played: bool = false
var slip_cooldown: float = 0.0
func _init(target) -> void:game=target
func reset() -> void:
	slow_left=0;wet=false;slip_cooldown=0.0;cancel_slip(false);game.player.surface_multiplier=1.0
func is_slipping() -> bool:
	return slip_state != "none"
func can_stand_up() -> bool:
	return slip_state == "down" or (slip_state == "sliding" and slip_time >= 0.62)
func cancel_slip(restore_pose: bool = true) -> void:
	var was := slip_state != "none"
	slip_state = "none";slip_vel = Vector3.ZERO;slip_time = 0.0;rise_time = 0.0;slip_bounce_played = false
	if game.survival and game.survival.action == "slip": game.survival.action = "idle"
	if was and restore_pose and game.player:
		game.player.set_crouched(not game.player.can_stand(), true)
		game.player.camera.rotation = Vector3(game.player.pitch, 0, 0)
		game.player.camera.position.y = 0.68 if game.player.crouched else game.player.standing_eye
func build_floor(f: int) -> void:
	if f!=1:reset();material=null;return
	material=ShaderMaterial.new();var shader := Shader.new()
	shader.code="""shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never;
uniform float brightness=1.0;
uniform float alarm_amount=0.0;
varying float seed_value;
void vertex(){seed_value=INSTANCE_CUSTOM.x;}
void fragment(){
 vec2 p=floor((UV*2.0-1.0)*36.0)/36.0;
 float a=atan(p.y,p.x);float r=length(p);
 float edge=.83+.08*sin(a*3.0+seed_value*6.0)+.05*cos(a*5.0-seed_value*4.0);
 if(r>edge)discard;
 float ring=pow(max(0.0,sin(r*31.0-TIME*2.0+seed_value*8.0)),14.0)*.10;
 float reflection=max(0.0,1.0-abs(p.y+.18+p.x*.16)*10.0)*.12;
 vec3 c=vec3(.035,.105,.135)+vec3(.21,.29,.30)*(reflection+ring);
 float rim=step(edge-.035,r);c+=vec3(.07,.13,.14)*rim;
 c=mix(c,c*vec3(1.6,.17,.12)+vec3(.025,0,0),alarm_amount);
 float light=clamp(1.05-length(VERTEX)*.04,.055,1.0);
 ALBEDO=c*light*brightness;ALPHA=.72;
}"""
	material.shader=shader;material.set_shader_parameter("brightness",game.scene_brightness());material.set_shader_parameter("alarm_amount",game.world.alarm_amount)
	var plane := PlaneMesh.new();plane.size=Vector2(2,2)
	var multimesh := MultiMesh.new();multimesh.transform_format=MultiMesh.TRANSFORM_3D;multimesh.use_custom_data=true;multimesh.mesh=plane;multimesh.instance_count=game.map.puddles.size()
	for i in range(game.map.puddles.size()):
		var item=game.map.puddles[i]
		multimesh.set_instance_transform(i,Transform3D(Basis(Vector3.UP,item.yaw)*Basis.from_scale(Vector3(item.radii.x,1,item.radii.y)),item.pos+Vector3.UP*.018))
		multimesh.set_instance_custom_data(i,Color(item.seed,0,0,1))
	var node := MultiMeshInstance3D.new();node.name="SurgicalPuddles";node.multimesh=multimesh;node.material_override=material;game.world.add_child(node)
func contains(p: Vector3,item: Dictionary) -> bool:
	var delta=p-item.pos;var c=cos(item.yaw);var s=sin(item.yaw)
	var q=Vector2((c*delta.x-s*delta.z)/item.radii.x,(s*delta.x+c*delta.z)/item.radii.y)
	var a=atan2(q.y,q.x);var edge=.83+.08*sin(a*3+item.seed*6)+.05*cos(a*5-item.seed*4)
	return q.length()<=edge
func update(dt: float) -> void:
	if material:material.set_shader_parameter("brightness",game.scene_brightness());material.set_shader_parameter("alarm_amount",game.world.alarm_amount)
	if game.state!="play":return
	slow_left=maxf(0,slow_left-dt)
	slip_cooldown=maxf(0.0,slip_cooldown-dt)
	var touching=false
	if game.floor_index==1 and game.survival.hidden_kind!="cabinet":
		for item in game.map.puddles:
			if contains(game.player.position,item):touching=true;break
	if touching and slip_state=="none" and slip_cooldown<=0.0 and not game.skills.fallen and not game.party.tripped and not game.vault_system.active:
		trigger_slip()
	wet=touching;game.player.surface_multiplier=1.0
func trigger_slip() -> void:
	var horiz := Vector3(game.player.velocity.x, 0.0, game.player.velocity.z)
	var dir: Vector3 = horiz.normalized() if horiz.length() > 0.5 else -game.player.global_basis.z
	dir.y = 0.0
	if dir.length() < 0.01: dir = Vector3.FORWARD
	dir = dir.normalized()
	var speed := 8.8
	slip_friction = 9.2
	if game.selected_character == "teio" and game.skills.sprint_left > 0.0:
		speed = 15.5
		slip_friction = 7.0
	elif game.selected_character == "teio":
		speed = 10.2
		slip_friction = 8.5
	game.skills.cancel_sprint()
	game.vault_system.cancel()
	game.survival.action = "slip"
	game.player.set_crouched(true, true)
	game.player.move_stick = Vector2.ZERO
	slip_vel = dir * speed
	slip_time = 0.0
	rise_time = 0.0
	slip_side = 1.0 if randf() > 0.5 else -1.0
	slip_start_eye = game.player.camera.position.y
	slip_bounce_played = false
	slip_state = "sliding"
	slow_left = 0.0
	game.sound("water_splash", -5)
	game.sound("hai_fall", -9)
	game.notify(game.text("SLIPPED! PRESS SPACE TO GET UP", "踩水滑倒！按空格起身"))
func begin_stand_up() -> bool:
	if not can_stand_up(): return false
	slip_state = "rising"
	rise_time = 0.0
	slip_vel = Vector3.ZERO
	game.sound_new("cloth_rustle", -13, 0.04)
	return true
func physics_step(dt: float) -> void:
	if slip_state == "sliding":
		slip_time += dt
		slip_vel = slip_vel.move_toward(Vector3.ZERO, slip_friction * dt)
		var vy: float = -0.5 if game.player.is_on_floor() else maxf(-14.0, game.player.velocity.y - 18.0 * dt)
		game.player.velocity = Vector3(slip_vel.x, vy, slip_vel.z)
		game.player.move_and_slide()
		game.player.walking = false
		if slip_time < 0.34:
			var t := clampf(slip_time / 0.34, 0.0, 1.0)
			var drop := t * t
			game.player.camera.position.y = lerpf(slip_start_eye, 0.22, drop)
			game.player.camera.rotation.z = lerpf(0.0, slip_side * deg_to_rad(88.0), smoothstep(0.0, 1.0, t))
			game.player.camera.rotation.x = lerpf(game.player.pitch, 0.16, t)
		elif slip_time < 0.58:
			if not slip_bounce_played:
				slip_bounce_played = true
				game.sound_new("step", -6)
			var bt := (slip_time - 0.34) / 0.24
			game.player.camera.position.y = 0.22 + sin(bt * PI) * 0.19
			game.player.camera.rotation.z = slip_side * deg_to_rad(88.0 + sin(bt * PI) * 5.0)
			game.player.camera.rotation.x = 0.16
		elif slip_time < 0.72:
			var st := (slip_time - 0.58) / 0.14
			game.player.camera.position.y = 0.22 + sin(st * PI) * 0.03
			game.player.camera.rotation.z = slip_side * deg_to_rad(88.0)
			game.player.camera.rotation.x = 0.16
		else:
			game.player.camera.position.y = 0.22
			game.player.camera.rotation.z = slip_side * deg_to_rad(88.0)
			game.player.camera.rotation.x = 0.16
			if slip_vel.length() < 0.35:
				slip_state = "down"
				slip_vel = Vector3.ZERO
	elif slip_state == "down":
		slip_vel = slip_vel.move_toward(Vector3.ZERO, 14.0 * dt)
		var vy: float = -0.5 if game.player.is_on_floor() else maxf(-14.0, game.player.velocity.y - 18.0 * dt)
		game.player.velocity = Vector3(slip_vel.x, vy, slip_vel.z)
		game.player.move_and_slide()
		game.player.walking = false
		game.player.camera.position.y = 0.22
		game.player.camera.rotation.z = slip_side * deg_to_rad(88.0)
		game.player.camera.rotation.x = 0.16
	elif slip_state == "rising":
		rise_time += dt
		var vy: float = -0.5 if game.player.is_on_floor() else maxf(-14.0, game.player.velocity.y - 18.0 * dt)
		game.player.velocity = Vector3(0.0, vy, 0.0)
		game.player.move_and_slide()
		game.player.walking = false
		var k1 := smoothstep(0.0, 0.40, rise_time)
		var k2 := smoothstep(0.30, 0.68, rise_time)
		var k3 := smoothstep(0.68, 1.05, rise_time)
		var target_eye: float = game.player.standing_eye if game.player.can_stand() else 0.68
		var y_pose: float = lerpf(0.22, 0.32, k1)
		y_pose = lerpf(y_pose, 0.68, k2)
		y_pose = lerpf(y_pose, target_eye, k3)
		game.player.camera.position.y = y_pose
		var roll_z: float = lerpf(slip_side * deg_to_rad(88.0), 0.0, k1)
		if rise_time >= 0.30 and rise_time < 0.68:
			roll_z += sin(k2 * PI) * 0.035 * slip_side
		game.player.camera.rotation.z = roll_z
		game.player.camera.rotation.x = lerpf(0.16, game.player.pitch, k1)
		if rise_time >= 1.05:
			var must_crouch: bool = not game.player.can_stand()
			game.player.set_crouched(must_crouch)
			game.player.camera.rotation = Vector3(game.player.pitch, 0.0, 0.0)
			game.player.camera.position.y = 0.68 if must_crouch else game.player.standing_eye
			slip_state = "none"
			slip_cooldown = 2.5
			if game.survival.action == "slip": game.survival.action = "idle"
func serialize() -> Dictionary:return {"slow_left":slow_left,"wet":wet}
func restore(data: Dictionary) -> void:
	slow_left=clampf(float(data.get("slow_left",0)),0,1.5);wet=bool(data.get("wet",false));cancel_slip(false);game.player.surface_multiplier=1.0
