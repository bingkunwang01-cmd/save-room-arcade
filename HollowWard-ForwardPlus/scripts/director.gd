extends RefCounted
## Random alarm timing, persistent doors and the vent-capable fifth pursuer.
var game
var rng := RandomNumberGenerator.new()
var alarm_left: float=0.0
var next_alarm: float=150.0
var alarm_count: int=0
var opened_doors: Array=[]
var clown_vent_trail: float=0.0
var warning_music: AudioStreamPlayer

func _init(target) -> void:
	game=target;rng.randomize()
	warning_music=AudioStreamPlayer.new();game.add_child(warning_music);warning_music.volume_db=-19
	if game.audio_enabled and ResourceLoader.exists("res://assets/warning_music.wav"):
		var stream=load("res://assets/warning_music.wav");stream.loop_mode=AudioStreamWAV.LOOP_FORWARD;stream.loop_end=int(stream.get_length()*stream.mix_rate);warning_music.stream=stream

func reset() -> void:
	alarm_left=0;alarm_count=0;next_alarm=rng.randf_range(120,210);opened_doors=[];clown_vent_trail=0
	warning_music.stop();game.world.set_alarm(0)

func activate_alarm() -> void:
	alarm_left=60.0;alarm_count+=1
	for m in game.monsters:m.repath=0
	game.world.set_alarm(1)
	game.notify(game.text("RED ALERT · PURSUERS MATCH YOUR SPEED · 60s","红色警报 · 怪物与你同速 · 持续 60 秒"));game.sound("alarm_start",-12)
	if game.audio_enabled:warning_music.play()

func update(dt: float) -> void:
	if game.state!="play":
		warning_music.stream_paused=true;return
	warning_music.stream_paused=false
	game.world.animate_room_doors(dt)
	if game.arcade.cursed:warning_music.stop();return
	clown_vent_trail=maxf(0,clown_vent_trail-dt)
	if game.survival.hidden_kind=="vent":clown_vent_trail=10.0
	if game.survival.hidden_kind=="cabinet":clown_vent_trail=0
	if alarm_left>0:
		alarm_left=maxf(0,alarm_left-dt)
		if alarm_left<=0:
			next_alarm=rng.randf_range(180,300);warning_music.stop();game.world.set_alarm(0)
			game.notify(game.text("ALERT CLEARED · NORMAL SPEED RESTORED","警报解除 · 怪物恢复正常速度"))
	else:
		next_alarm=maxf(0,next_alarm-dt)
		if next_alarm<=0 and game.immunity<=0:activate_alarm()
	if alarm_left>0 and game.audio_enabled and not warning_music.playing:warning_music.play()

func apply_floor() -> void:
	game.world.set_alarm(1 if alarm_left>0 else 0)
	for door in game.map.room_doors:game.world.set_room_door(door.id,opened_doors.has(door.id),true)

func door_open(id_value: String) -> bool:
	return opened_doors.has(id_value)

func open_door(id_value: String) -> void:
	if opened_doors.has(id_value):return
	opened_doors.append(id_value);game.world.set_room_door(id_value,true);game.sound("room_door",-12)
	for m in game.monsters:m.repath=0
	game.save_run()

func toggle_door(id_value: String) -> bool:
	if not opened_doors.has(id_value):open_door(id_value);return true
	var door=null
	for item in game.map.room_doors:
		if item.id==id_value:door=item;break
	if door==null:return false
	if game.player.position.distance_to(door.pos)<1.25:
		game.notify(game.text("STEP CLEAR OF THE DOORWAY","请先离开门口再关门"));return false
	for m in game.monsters:
		if m.floor==door.a.y and m.pos.distance_to(door.pos)<1.15:
			game.notify(game.text("THE DOORWAY IS BLOCKED","门口被挡住了"));return false
	opened_doors.erase(id_value);game.world.set_room_door(id_value,false);game.sound("room_door",-12);game.save_run();return true

func enemy_cell(m: Dictionary) -> Vector3i:
	return game.map.clown_cell(m.pos,m.floor) if m.kind=="clown" else game.map.nearest(m.pos,m.floor)

func in_duct(m: Dictionary) -> bool:
	var c: Vector3i=game.map.cell_at(m.pos,m.floor)
	return game.map.vent_cells[m.floor].has(Vector2i(c.x,c.z))

func clown_tracking() -> bool:
	if game.survival.hidden_kind=="cabinet":return false
	return game.survival.hidden_kind=="vent" or clown_vent_trail>0 or game.survival.search_suppression<=0

func clown_target(m: Dictionary,mc: Vector3i) -> Vector3i:
	if m.flee<=0 and clown_tracking():return game.map.clown_cell(game.player.position,game.floor_index)
	var origin: Vector3=game.player.position if m.flee>0 else game.map.world(game.survival.lost_origin)
	var best=-INF;var result=mc
	for n in game.map.clown_graph.get_point_connections(game.map.id(mc)):
		if game.map.clown_graph.is_point_disabled(n):continue
		var c: Vector3i=game.map.key(n);var distance=game.map.world(c).distance_squared_to(origin)
		if c.y!=m.floor:distance+=100
		if distance>best:best=distance;result=c
	return result

func enemy_speed(m: Dictionary) -> float:
	return base_enemy_speed(m)*game.arcade.enemy_multiplier(m)*(1.4 if m.kind=="clown" and game.party and game.party.active() else 1.0)

func base_enemy_speed(m: Dictionary) -> float:
	if m.kind=="demon":return game.arcade.chase_speed()+.8
	if m.kind=="moth":return game.arcade.chase_speed()+.1
	if m.kind=="bear":return game.player.walk_speed*.94
	if m.kind=="bomber":return 2.7
	if game.arcade.black and m.kind=="orb":return game.arcade.chase_speed()
	if m.kind=="worm":return 3.0 if m.flee>0 else (game.player.walk_speed if alarm_left>0 else 1.8)
	if m.flee>0:return 5.0*(.52 if m.kind=="clown" and in_duct(m) else 1.0)
	if m.get("sprint_left",0)>0:return 6.6
	var speed=game.player.walk_speed if alarm_left>0 else (3.45 if m.kind=="shadow" else (4.0 if m.kind=="clown" else 4.13))
	if m.kind=="clown" and in_duct(m):speed*=.52
	return speed

func clown_laugh_gain(distance: float) -> float:
	return -2.0-22.0*clampf((distance-2.0)/28.0,0,1)

func passage_ready(m: Dictionary,next: Vector3i) -> bool:
	if m.index<=0:return true
	var previous: Vector3i=game.map.key(m.route[m.index-1])
	var door=game.map.door_between(previous,next)
	if door==null:return true
	if not door_open(door.id):
		if m.kind=="clown":open_door(door.id);m.wait=.72
		return false
	return game.world.room_door_ready(door.id)

func can_attack(m: Dictionary) -> bool:
	if game.sword and game.sword.is_stunned(m.role):return false
	if m.kind=="shadow" and game.threats.is_observed(m):return false
	if game.survival.hidden_kind=="cabinet":return false
	if game.survival.hidden_kind=="vent" and m.kind!="clown":return false
	var height=.43 if m.kind=="clown" and in_duct(m) else 1.25
	var origin: Vector3=m.pos+Vector3.UP*(height+game.vault_system.enemy_elevation(m.pos,m.floor))
	var target: Vector3=game.player.position+Vector3.UP*(.55 if game.player.crouched else 1.3)
	var ray := PhysicsRayQueryParameters3D.create(origin,target,5,[game.player.get_rid()])
	return game.player.get_world_3d().direct_space_state.intersect_ray(ray).is_empty()

func serialize() -> Dictionary:
	return {"alarm_left":alarm_left,"next_alarm":next_alarm,"alarm_count":alarm_count,"opened_doors":opened_doors,"clown_vent_trail":clown_vent_trail}

func restore(data: Dictionary) -> void:
	reset();alarm_left=clampf(float(data.get("alarm_left",0)),0,60);next_alarm=clampf(float(data.get("next_alarm",next_alarm)),0,300);alarm_count=maxi(0,int(data.get("alarm_count",0)));clown_vent_trail=clampf(float(data.get("clown_vent_trail",0)),0,10)
	for id_value in data.get("opened_doors",[]):
		if game.map.room_doors.any(func(d):return d.id==str(id_value)) and not opened_doors.has(str(id_value)):opened_doors.append(str(id_value))
