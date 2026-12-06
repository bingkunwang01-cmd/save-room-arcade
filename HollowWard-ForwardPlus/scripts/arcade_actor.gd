extends Node3D
var game
var data: Dictionary={}
var dead=false
var throw_cd=10.0
var attack_cd=0.0
var age=0.0
var gait: ShaderMaterial
var gait_phase := 0.0
var bomber_motion
var voice: AudioStreamPlayer3D
func _init(g,kind: String,f: int,p: Vector3,id_value: int) -> void:
	game=g;data={"kind":kind,"floor":f,"pos":p,"role":id_value,"route":PackedInt64Array(),"index":1,"repath":0.0,"wait":0.0,"flee":0.0,"heading":Vector3.FORWARD,"sprint_left":0.0}
func _ready() -> void:
	var sprite=Sprite3D.new();sprite.texture=load("res://assets/arcade_creatures.png");sprite.hframes=3;sprite.vframes=2;sprite.frame={"bear":1,"bomber":2,"demon":3,"moth":4,"tentacle":5}[data.kind];sprite.pixel_size={"bear":1.65,"bomber":3.4,"demon":2.8,"moth":1.5,"tentacle":1.8}[data.kind]/(sprite.texture.get_height()/2.0);sprite.billboard=BaseMaterial3D.BILLBOARD_ENABLED;sprite.texture_filter=BaseMaterial3D.TEXTURE_FILTER_NEAREST;sprite.shaded=false;sprite.alpha_cut=SpriteBase3D.ALPHA_CUT_DISCARD;add_child(sprite);data.sprite=sprite
	if data.kind in ["bear","demon","moth"]:
		gait=ShaderMaterial.new()
		gait.shader=preload("res://scripts/arcade_gait.gdshader")
		gait.set_shader_parameter("atlas",sprite.texture)
		gait.set_shader_parameter("tile",Vector2(sprite.frame%3,int(sprite.frame/3)))
		gait.set_shader_parameter("species",["bear","demon","moth"].find(data.kind))
		sprite.material_override=gait
	game.enemy_motion.attach(data)
	if data.kind=="bomber":bomber_motion=preload("res://scripts/bomber_motion.gd").new(self)
	if data.kind in ["moth","tentacle","demon"]:data.body.set_crawling(true)
	voice=AudioStreamPlayer3D.new();voice.max_distance=24;voice.unit_size=4;voice.volume_db=-18;add_child(voice)
	if game.audio_enabled:
		var path="res://assets/bear_musicbox.wav" if data.kind=="bear" else ("res://assets/moth_swarm.wav" if data.kind=="moth" else "res://assets/monster.wav")
		var stream=load(path);stream.loop_mode=AudioStreamWAV.LOOP_FORWARD;stream.loop_end=int(stream.get_length()*stream.mix_rate);voice.stream=stream;voice.pitch_scale=.65 if data.kind=="demon" else 1.0;voice.play()
	sync()
func sync() -> void:
	if data.is_empty() or not data.has("sprite"):return
	var active=data.floor==game.floor_index and game.state in ["play","pause","arcade_machine","arcade_map","settings"] and not dead
	visible=active;game.enemy_motion.sync(data);data.sprite.position=data.pos+Vector3.UP*(.8 if data.kind in ["bear","tentacle"] else (1.58 if data.kind=="bomber" else (1.35 if data.kind=="demon" else 1.0)))
	if bomber_motion:bomber_motion.sync()
	if data.kind=="moth":data.sprite.position.y+=sin(gait_phase)*.13
	data.sprite.position.y+=game.world.stair_elevation(data.pos,data.floor)
	if data.kind=="tentacle":data.sprite.rotation.z=sin(age*2.5)*.055
	data.sprite.modulate=Color("81c0dc") if game.frozen>0 and data.kind!="demon" else Color.WHITE
	if gait:
		gait.set_shader_parameter("phase",gait_phase)
		gait.set_shader_parameter("tint",data.sprite.modulate)
	if data.kind=="demon":
		var cell: Vector3i=game.map.cell_at(data.pos,data.floor);data.sprite.scale.y=.4 if game.map.vent_cells[data.floor].has(Vector2i(cell.x,cell.z)) else 1.0
	voice.position=data.pos+Vector3.UP*.6;voice.stream_paused=not (active and game.state=="play")
	if not active:data.body.collision_layer=0;data.body.collision_mask=0
func update(dt: float) -> void:
	if dead:return
	age+=dt;sync()
	if game.state!="play":return
	attack_cd=maxf(0,attack_cd-dt);data.wait=maxf(0,data.wait-dt)
	game.arcade.update_charge(data,dt)
	if data.wait>0 or game.sword.is_stunned(data.role) or (game.frozen>0 and data.kind!="demon"):return
	var charging: bool=bomber_motion.update(dt) if bomber_motion else false
	var last_pos: Vector3=data.pos
	if data.kind!="tentacle" and not charging:pursue(dt)
	if gait:
		var distance_moved=minf(last_pos.distance_to(data.pos),dt*12)
		gait_phase=fmod(gait_phase+(dt*22 if data.kind=="moth" else distance_moved*(5.3 if data.kind=="bear" else 3.6)),TAU*2)

	if data.kind=="bomber":
		throw_cd-=dt
		if throw_cd<=0 and data.floor==game.floor_index and not charging:throw_cd=10;game.arcade.projectiles.throw_bomb(data.pos+Vector3.UP*2,game.player.position,data.floor)
	if data.floor!=game.floor_index or attack_cd>0:return
	var distance: float=data.pos.distance_to(game.player.position)
	var reach=3.0 if data.kind=="demon" and game.survival.hidden_kind=="cabinet" else (1.45 if data.kind!="moth" else 1.2)
	if distance>reach:return
	if data.kind=="demon":
		if not demon_clear():return
		if game.survival.is_hidden():game.survival.exit_hiding(true)
		game.caught(data);attack_cd=1;return
	if game.survival.is_hidden() or not game.director.can_attack(data):return
	if game.sword.intercept(data):attack_cd=1.2;return
	attack_cd=1.2
	match data.kind:
		"moth":game.arcade.status_hit("moth",data);game.arcade.moth_clock=60;dead=true
		"tentacle":game.arcade.status_hit("root",data)
		"bear":game.arcade.status_hit("bleed",data)
		"bomber":
			if game.immunity<=0:game.caught(data)
func demon_clear() -> bool:
	var exclude: Array=[game.player.get_rid()]
	if game.survival.hidden_kind=="cabinet" and game.world.feature_nodes.has(game.survival.hidden_id):
		for child in game.world.feature_nodes[game.survival.hidden_id].get_children():
			if child is StaticBody3D:exclude.append(child.get_rid())
	var ray=PhysicsRayQueryParameters3D.create(data.pos+Vector3.UP*.5,game.player.position+Vector3.UP*.5,1,exclude)
	return game.player.get_world_3d().direct_space_state.intersect_ray(ray).is_empty()
func pursue(dt: float) -> void:
	data.repath-=dt
	if data.repath<=0:
		var nav: AStar3D=game.map.clown_graph if data.kind=="demon" else game.map.graph
		var from: Vector3i=game.map.clown_cell(data.pos,data.floor) if data.kind=="demon" else game.map.nearest(data.pos,data.floor)
		var to: Vector3i=game.map.clown_cell(game.player.position,game.floor_index) if data.kind=="demon" else game.map.nearest(game.player.position,game.floor_index)
		if data.kind!="demon" and game.clock_skill.is_active():to=game.map.nearest(game.clock_skill.body.position,game.clock_skill.floor_index)
		data.route=nav.get_id_path(game.map.id(from),game.map.id(to));data.index=game.enemy_motion.start_index(data.route,data.pos,data);data.repath=.45 if data.kind=="demon" else 1.0
	if data.index>=data.route.size():return
	var next: Vector3i=game.map.key(data.route[data.index])
	if next.y!=data.floor:data.floor=next.y;data.pos=game.map.world(next);data.index+=1;data.wait=.3;sync();return
	var door=game.map.door_between(game.map.nearest(data.pos,data.floor),next)
	if door!=null and not game.director.door_open(door.id):
		if data.kind=="demon":game.director.open_door(door.id)
		else:return
	var target: Vector3=game.enemy_motion.waypoint(data,next)
	if data.pos.distance_to(target)<.2:data.index+=1
	else:game.enemy_motion.advance(data,target,dt,next)
func shot_distance(origin: Vector3,direction: Vector3,limit: float) -> float:
	if data.kind!="bear":return INF
	var center: Vector3=data.pos+Vector3.UP*.8;var along=(center-origin).dot(direction)
	return along if along>0 and along<limit and center.distance_to(origin+direction*along)<.85 else INF
func shot() -> void:
	if data.kind=="bear":dead=true;game.sound("wood",-15);game.notify(game.text("KNIFE BEAR DESTROYED","刀子玩具熊已击毁"));game.save_run()
func serialize() -> Dictionary:
	var result={"kind":data.kind,"floor":data.floor,"pos":[data.pos.x,0,data.pos.z],"id":data.role,"wait":data.wait,"throw_cd":throw_cd,"attack_cd":attack_cd,"eye_charge":data.get("eye_charge",0),"eye_seen":data.get("eye_seen",false)}
	if bomber_motion:result.bomber_motion=bomber_motion.serialize()
	return result
func dispose() -> void:
	dead=true;visible=false
	if is_instance_valid(voice):voice.stop();voice.stream=null
	if data.has("body") and is_instance_valid(data.body):data.body.collision_layer=0;data.body.collision_mask=0;data.body.queue_free()
	queue_free()
