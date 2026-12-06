extends RefCounted
const Projectile=preload("res://scripts/clock_projectile.gd")
var game
var cooldown=0.0
var phase="idle"
var floor_index=0
var ringing_left=0.0
var phase_time=0.0
var released=false
var motion_paused=false
var paused_velocity=Vector3.ZERO
var paused_spin=Vector3.ZERO
var body: RigidBody3D
var sprite: Sprite3D
var audio: AudioStreamPlayer3D

func _init(target) -> void:game=target
func reset() -> void:
	remove_body();cooldown=0;phase="idle";ringing_left=0;phase_time=0;released=false;motion_paused=false
func remove_body() -> void:
	if is_instance_valid(audio):audio.stop();audio.stream=null
	if is_instance_valid(body):body.freeze=true;body.collision_mask=0;body.queue_free()
	body=null;sprite=null;audio=null
func throw_clock() -> bool:
	if game.state!="play" or game.selected_character!="boundary" or cooldown>0 or game.survival.is_hidden() or game.survival.action!="idle":return false
	remove_body();phase="preparing";released=false;cooldown=game.arcade.skill_cd(60);phase_time=0;floor_index=game.floor_index
	game.survival.start_action("clock",1.55);game.sound("clock_draw",-12);game.save_run();return true
func is_active() -> bool:return phase=="ringing" and ringing_left>0
func target_cell(m: Dictionary) -> Vector3i:
	return game.map.clown_cell(body.position,floor_index) if m.kind=="clown" else game.map.nearest(body.position,floor_index)
func update(dt: float) -> void:
	if is_instance_valid(body):
		if phase=="airborne":
			if game.state!="play" and not motion_paused:
				paused_velocity=body.linear_velocity;paused_spin=body.angular_velocity;body.freeze=true;motion_paused=true
			elif game.state=="play":
				body.freeze=false
				if motion_paused:body.linear_velocity=paused_velocity;body.angular_velocity=paused_spin;motion_paused=false
		else:body.freeze=true;motion_paused=false
	if is_instance_valid(audio):audio.stream_paused=game.state!="play"
	if game.state!="play":return
	cooldown=maxf(0,cooldown-dt)
	if phase=="preparing" and game.survival.action!="clock":phase="idle"
	if phase=="preparing" and game.survival.action=="clock" and game.survival.action_time>=.75 and not released:launch()
	if phase in ["airborne","landing","ringing","spent"]:phase_time+=dt
	if phase=="airborne" and phase_time>3.5:force_land()
	if phase=="landing":
		if is_instance_valid(sprite):sprite.position.y=.1+sin(clampf(phase_time/.35,0,1)*PI)*.14;sprite.frame=1
		if phase_time>=.35:start_ringing()
	elif phase=="ringing":
		ringing_left=maxf(0,ringing_left-dt)
		if is_instance_valid(sprite):sprite.frame=2+int(phase_time*12)%2;sprite.rotation.z=sin(phase_time*28)*.025
		if ringing_left<=0:
			phase="spent";phase_time=0
			if is_instance_valid(audio):audio.stop()
			for m in game.monsters:m.repath=0
	elif phase=="spent":
		if is_instance_valid(sprite):sprite.modulate.a=maxf(0,1-phase_time/.3)
		if phase_time>=.3:remove_body();phase="idle"
	if is_instance_valid(body):sync_floor()
func create_body(p: Vector3,velocity: Vector3) -> void:
	body=Projectile.new();body.position=p;game.add_child(body);body.add_collision_exception_with(game.player);body.linear_velocity=velocity;body.angular_velocity=Vector3(.3,2,.4)
	sprite=Sprite3D.new();sprite.texture=load("res://assets/clock_prop.png");sprite.hframes=2;sprite.vframes=2;sprite.pixel_size=.56/(sprite.texture.get_height()/2.0);sprite.position.y=.1;sprite.billboard=BaseMaterial3D.BILLBOARD_ENABLED;sprite.texture_filter=BaseMaterial3D.TEXTURE_FILTER_NEAREST;sprite.shaded=false;sprite.alpha_cut=SpriteBase3D.ALPHA_CUT_DISCARD;body.add_child(sprite)
	audio=AudioStreamPlayer3D.new();audio.max_distance=28;audio.unit_size=5;audio.volume_db=-8
	if game.audio_enabled and ResourceLoader.exists("res://assets/clock_ring.wav"):
		var stream=load("res://assets/clock_ring.wav");stream.loop_mode=AudioStreamWAV.LOOP_FORWARD;stream.loop_end=int(stream.get_length()*stream.mix_rate);audio.stream=stream
	body.add_child(audio);body.connect("landed",on_landed.bind(body))
func launch() -> void:
	released=true;phase="airborne";phase_time=0;floor_index=game.floor_index
	var camera: Camera3D=game.player.camera;var direction: Vector3=-camera.global_basis.z
	var desired: Vector3=camera.global_position+direction*.6+camera.global_basis.x*.42-Vector3.UP*.25
	var query := PhysicsRayQueryParameters3D.create(camera.global_position,desired,5,[game.player.get_rid()])
	var hit: Dictionary=game.player.get_world_3d().direct_space_state.intersect_ray(query)
	if not hit.is_empty():desired=hit.position+hit.normal*.19
	create_body(desired,direction*7.2+Vector3.UP*2.2);game.sound("clock_throw",-10);game.save_run()
func on_landed(source) -> void:
	if source!=body or phase!="airborne":return
	body.freeze=true;body.collision_mask=0;body.linear_velocity=Vector3.ZERO;phase="landing";phase_time=0
	game.sound("clock_impact",-8);game.save_run()
func force_land() -> void:
	if not is_instance_valid(body):return
	var cell: Vector3i=game.map.nearest(body.position,floor_index)
	body.position=game.map.world(cell)+Vector3.UP*.17;on_landed(body)
func start_ringing() -> void:
	phase="ringing";phase_time=0;ringing_left=20
	if is_instance_valid(sprite):sprite.position.y=.1;sprite.frame=2
	if game.audio_enabled and floor_index==game.floor_index:audio.play()
	for m in game.monsters:m.repath=0;m.route=PackedInt64Array()
	game.notify(game.text("ALARM CLOCK · ALL PURSUERS DISTRACTED FOR 20s","闹钟响起 · 吸引全场怪物 20 秒"));game.save_run()
func before_floor_change() -> void:
	if phase=="airborne":force_land()
func sync_floor() -> void:
	body.visible=floor_index==game.floor_index
	if phase=="airborne":body.collision_mask=5 if floor_index==game.floor_index else 0
	if is_instance_valid(audio):
		audio.volume_db=-8 if floor_index==game.floor_index else -70
		if is_active() and game.audio_enabled and not audio.playing:audio.play()
func sync_floor_if_present() -> void:
	if is_instance_valid(body):sync_floor()
func serialize() -> Dictionary:
	var data={"cooldown":cooldown,"phase":phase,"floor":floor_index,"ringing_left":ringing_left,"phase_time":phase_time,"released":released,"animation_time":game.survival.action_time if game.survival.action=="clock" else -1.0}
	if is_instance_valid(body):
		var velocity: Vector3=paused_velocity if motion_paused else body.linear_velocity
		data.pos=[body.position.x,body.position.y,body.position.z];data.velocity=[velocity.x,velocity.y,velocity.z]
	return data
func restore(data: Dictionary) -> void:
	reset();cooldown=clampf(float(data.get("cooldown",0)),0,60);phase=str(data.get("phase","idle"));floor_index=clampi(int(data.get("floor",game.floor_index)),0,2);ringing_left=clampf(float(data.get("ringing_left",0)),0,20);phase_time=clampf(float(data.get("phase_time",0)),0,4);released=bool(data.get("released",false))
	if phase not in ["idle","preparing","airborne","landing","ringing","spent"]:phase="idle"
	var animation_time=float(data.get("animation_time",-1))
	if game.selected_character=="boundary" and animation_time>=0 and animation_time<1.55:
		game.survival.start_action("clock",1.55);game.survival.action_time=animation_time
	if phase=="preparing" and game.survival.action!="clock":phase="idle"
	if phase in ["airborne","landing","ringing","spent"]:
		var p=data.get("pos",[]);var v=data.get("velocity",[0,0,0])
		if p.size()!=3:phase="idle";return
		var position=Vector3(float(p[0]),clampf(float(p[1]),.16,3.5),float(p[2]))
		var velocity=Vector3(float(v[0]),float(v[1]),float(v[2])) if v.size()==3 else Vector3.ZERO
		create_body(position,velocity);body.freeze=phase!="airborne";body.collision_mask=5 if phase=="airborne" else 0
		if phase=="airborne" and floor_index!=game.floor_index:force_land()
		sync_floor()
