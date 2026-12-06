extends Node3D
var game
var rng := RandomNumberGenerator.new()
var body: CharacterBody3D
var sprite: Sprite3D
var audio: AudioStreamPlayer3D
var attached=false
var cooldown=0.0
var pressing=false
var push_progress=0.0
var push_time=0.0
var route=PackedInt64Array()
var index=0
var goal=-1
var repath=0.0
var heading=Vector3.FORWARD
var wander_time=0.0
var lured=false
var pose_time=0.0
var release_left=0.0
var eye_charge=0.0
var eye_seen=false
func _init(target) -> void:game=target;rng.randomize()
func _ready() -> void:
	body=CharacterBody3D.new();body.collision_layer=0;body.collision_mask=1;body.safe_margin=.01;add_child(body);body.add_collision_exception_with(game.player)
	var collision := CollisionShape3D.new();var capsule := CapsuleShape3D.new();capsule.radius=.38;capsule.height=.9;collision.shape=capsule;collision.position.y=.45;body.add_child(collision)
	sprite=Sprite3D.new();sprite.texture=load("res://assets/hound.png");sprite.hframes=2;sprite.vframes=2;sprite.pixel_size=1.35/(sprite.texture.get_height()/2.0);sprite.billboard=BaseMaterial3D.BILLBOARD_ENABLED;sprite.shaded=false;sprite.alpha_cut=SpriteBase3D.ALPHA_CUT_DISCARD;sprite.texture_filter=BaseMaterial3D.TEXTURE_FILTER_NEAREST;add_child(sprite)
	audio=AudioStreamPlayer3D.new();audio.max_distance=18;audio.unit_size=3;audio.volume_db=-16
	if game.audio_enabled and ResourceLoader.exists("res://assets/hound_breath.wav"):
		var stream=load("res://assets/hound_breath.wav");stream.loop_mode=AudioStreamWAV.LOOP_FORWARD;stream.loop_end=int(stream.get_length()*stream.mix_rate);audio.stream=stream
	add_child(audio);audio.play();reset()
func reset() -> void:
	eye_charge=0;eye_seen=false
	attached=false;cooldown=0;pressing=false;push_progress=0;push_time=0;route=PackedInt64Array();index=0;goal=-1;repath=0;wander_time=0;lured=false
	position=game.map.world(game.map.nearest(game.map.world(Vector3i(25,1,21)),1));game.player.restraint_multiplier=1;sync()
	pose_time=0;release_left=0
func sync() -> void:
	if not is_instance_valid(body):return
	visible=game.floor_index==1 and game.state not in ["menu","select","intro","won","lost"]
	var height=game.world.stair_elevation(position,1)
	body.position=Vector3(0,.025+height+(.05 if height>0 else 0.0),0);body.collision_mask=1 if game.floor_index==1 and not attached else 0
	# Contact is handled explicitly: the dog never blocks the corridor before grabbing.
	body.collision_layer=0;sprite.position=Vector3.UP*(.57+height);audio.position=sprite.position
	sprite.visible=not ((attached or release_left>0) and game.ui and game.ui.grip_sheets.has(game.selected_character))
	game.player.restraint_multiplier=.14 if attached else 1
func set_pushing(value: bool) -> void:
	pressing=value and attached and game.state=="play"
	if pressing and game.survival.action in ["idle","hound_grab"]:game.survival.start_action("push",6)
	if not pressing and game.survival.action=="push":game.survival.action="idle"
func bite() -> bool:
	if attached or cooldown>0 or game.floor_index!=1 or game.survival.is_hidden() or game.vault_system.active:return false
	if game.sword.is_stunned(30):return false
	if game.sword.intercept({"kind":"hound","role":30,"floor":1,"pos":position,"sprite":sprite}):return false
	if game.skills.fallen or game.skills.block_left>0 or (game.party and game.party.tripped):return false
	if game.arcade.absorbs():cooldown=1.2;return false
	game.skills.cancel_sprint();attached=true;push_progress=0;push_time=0;pose_time=0;release_left=0;pressing=false;route=PackedInt64Array();game.survival.start_action("hound_grab",.42);game.survival.equipped=game.selected_character!="hai"
	game.player.restraint_multiplier=.14;game.sound("hound_grab",-9);game.notify(game.text("HOUND GRIP · HOLD PUSH FOR 6s OR SHOOT · NO DAMAGE","猎犬咬住 · 按住推开6秒或开枪 · 不会扣血"));game.save_run();return true
func release(reason: String="push") -> void:
	if not attached:return
	attached=false;pressing=false;cooldown=30;push_progress=0;push_time=0;goal=-1;repath=0;route=PackedInt64Array();game.player.restraint_multiplier=1
	if game.survival.action=="push":game.survival.action="idle"
	var cell=game.map.cell_at(position,1)
	if not game.map.grids[1].has(Vector2i(cell.x,cell.z)):position=game.map.world(game.map.nearest(position,1))
	sync()
	if reason in ["push","shot"]:game.sound("hound_release",-10);game.notify(game.text("FREE · HOUND RETREATS FOR 30s","已挣脱 · 猎犬退避30秒"))
	release_left=.65 if reason=="push" else 0
	if release_left>0 and game.survival.action!="fire":game.survival.start_action("hound_release",.65)
	sync()
	game.save_run()
func update(dt: float) -> void:
	if game.arcade.cursed:
		visible=false;audio.volume_db=-80;body.collision_mask=0;return
	sync();audio.volume_db=-13 if visible and game.state=="play" else -70
	if game.state!="play":pressing=false;return
	var eye_data={"floor":1,"pos":position,"eye_charge":eye_charge,"eye_seen":eye_seen};game.arcade.update_charge(eye_data,dt);eye_charge=eye_data.eye_charge;eye_seen=eye_data.eye_seen
	wander_time+=dt;cooldown=maxf(0,cooldown-dt)
	release_left=maxf(0,release_left-dt)
	if attached:
		pose_time+=dt
		if game.floor_index!=1:release("floor");return
		var forward: Vector3=-game.player.global_basis.z
		position=game.player.position+forward*.9-game.player.global_basis.x*.18;position.y=0;sprite.position.y=maxf(.4,game.player.camera.position.y-.65);sprite.scale=Vector3.ONE*1.05;sprite.frame=2;sprite.flip_h=false
		var pushing=pressing or Input.is_physical_key_pressed(KEY_P)
		game.player.camera.h_offset=sin(pose_time*12)*.012;game.player.camera.v_offset=cos(pose_time*9)*.007
		if pushing and game.survival.action in ["idle","push","hound_grab"]:
			if game.survival.action!="push":game.survival.start_action("push",6)
			push_progress=minf(6,push_progress+dt);push_time+=dt;game.survival.action_time=push_progress
			if push_progress>=6:release();return
		elif game.survival.action=="push":game.survival.action="idle"
		return
	sprite.scale=Vector3.ONE;sprite.frame=3 if cooldown>0 else (int(wander_time*3)%2);sprite.flip_h=heading.x>0
	if game.frozen>0 or game.sword.is_stunned(30):return
	var ringing=game.clock_skill.is_active() and game.clock_skill.floor_index==1
	if ringing!=lured:lured=ringing;repath=0
	repath-=dt
	if repath<=0 or index>=route.size():choose_wander_goal();repath=3 if cooldown>0 else 8
	if index<route.size():
		var cell: Vector3i=game.map.key(route[index]);var dest: Vector3=game.map.world(cell);var delta=dest-position;delta.y=0
		if index>0:
			var door=game.map.door_between(game.map.key(route[index-1]),cell)
			if door!=null and not game.director.door_open(door.id):repath=0;return
		if delta.length()<.14:index+=1
		else:
			heading=delta.normalized();var proposed=position.move_toward(dest,(6.4 if cooldown>0 else 1.8)*game.arcade.enemy_multiplier({"eye_charge":eye_charge})*dt)
			if game.floor_index==1:
				var motion=proposed-position;motion.y=game.world.stair_elevation(proposed,1)-game.world.stair_elevation(position,1);var hit=body.move_and_collide(motion,false,.01)
				if hit:body.move_and_collide(hit.get_remainder().slide(hit.get_normal()),false,.01)
				position+=Vector3(body.position.x,0,body.position.z);body.position=Vector3(0,.025,0)
			else:position=proposed
	if game.floor_index==1 and cooldown<=0 and not game.survival.is_hidden() and position.distance_to(game.player.position)<1.18:
		var q := PhysicsRayQueryParameters3D.create(position+Vector3.UP*.5,game.player.position+Vector3.UP*.5,5,[game.player.get_rid()])
		if game.player.get_world_3d().direct_space_state.intersect_ray(q).is_empty():bite()
func choose_wander_goal() -> void:
	var start: Vector3i=game.map.nearest(position,1);var candidates: Array=[]
	var distances={game.map.id(start):0};var parents={game.map.id(start):game.map.id(start)};var queue: Array=[game.map.id(start)];var cursor=0
	while cursor<queue.size():
		var n: int=queue[cursor];cursor+=1
		if distances[n]>=3 and distances[n]<=9:candidates.append(n)
		if distances[n]>=9 and not ((lured or game.arcade.eyes) and cooldown<=0):continue
		for other in game.map.graph.get_point_connections(n):
			if game.map.key(other).y!=1 or game.map.graph.is_point_disabled(other) or distances.has(other):continue
			var door=game.map.door_between(game.map.key(n),game.map.key(other))
			if door!=null and not game.director.door_open(door.id):continue
			distances[other]=distances[n]+1;parents[other]=n;queue.append(other)
	if candidates.is_empty():route=PackedInt64Array();return
	if game.arcade.eyes and game.floor_index==1 and cooldown<=0 and not lured:
		var points: Array=parents.keys();points.sort_custom(func(a,b):return game.map.world(game.map.key(a)).distance_squared_to(game.player.position)<game.map.world(game.map.key(b)).distance_squared_to(game.player.position));goal=points[0]
	elif lured and cooldown<=0:
		var clock_pos: Vector3=game.clock_skill.body.position
		var points: Array=parents.keys();points.sort_custom(func(a,b):return game.map.world(game.map.key(a)).distance_squared_to(clock_pos)<game.map.world(game.map.key(b)).distance_squared_to(clock_pos));goal=points[0]
	elif cooldown>0:
		candidates.sort_custom(func(a,b):return game.map.world(game.map.key(a)).distance_squared_to(game.player.position)>game.map.world(game.map.key(b)).distance_squared_to(game.player.position))
		goal=candidates[0]
	else:goal=candidates[rng.randi_range(0,candidates.size()-1)]
	var reverse: Array=[goal]
	while reverse.back()!=game.map.id(start):reverse.append(parents[reverse.back()])
	reverse.reverse();route=PackedInt64Array(reverse);index=game.enemy_motion.start_index(route,position)
func shot_distance(origin: Vector3,direction: Vector3,max_distance: float) -> float:
	if game.arcade.cursed:return INF
	if game.floor_index!=1:return INF
	if attached:return .2
	var center=position+Vector3.UP*.6;var along=(center-origin).dot(direction)
	return along if along>0 and along<max_distance and center.distance_to(origin+direction*along)<.8 else INF
func shot() -> void:
	if attached:release("shot")
	else:cooldown=30;goal=-1;repath=0;route=PackedInt64Array()
func before_floor_change() -> void:
	if attached:release("floor")
func serialize() -> Dictionary:
	return {"pos":[position.x,0,position.z],"attached":attached,"cooldown":cooldown,"push_progress":push_progress,"push_time":push_time,"pose_time":pose_time,"release_left":release_left,"eye_charge":eye_charge,"eye_seen":eye_seen}
func restore(data: Dictionary) -> void:
	reset();var p=data.get("pos",[])
	if p.size()==3:
		position=Vector3(float(p[0]),0,float(p[2]));var cell=game.map.cell_at(position,1)
		if not game.map.grids[1].has(Vector2i(cell.x,cell.z)):position=game.map.world(game.map.nearest(position,1))
	attached=bool(data.get("attached",false)) and game.floor_index==1 and not game.survival.is_hidden();cooldown=clampf(float(data.get("cooldown",0)),0,30);push_progress=clampf(float(data.get("push_progress",0)),0,5.999);push_time=maxf(0,float(data.get("push_time",0)));sync()
	eye_charge=clampf(float(data.get("eye_charge",0)),0,2);eye_seen=bool(data.get("eye_seen",false))
	pose_time=maxf(0,float(data.get("pose_time",1)));release_left=clampf(float(data.get("release_left",0)),0,.65)
