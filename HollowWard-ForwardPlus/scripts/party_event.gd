extends Node3D
var game
var rng=RandomNumberGenerator.new()
var until_event=180.0
var active_left=0.0
var box_clock=5.0
var event_count=0
var boxes: Array=[]
var clown_throw=0.0
var tripped=false
var recovery=0.0
var trip_time=0.0
var recovering=false
var previous_crouch=false
var slow_left=0.0
func _init(g) -> void:game=g;rng.randomize()
func enabled() -> bool:return game.arcade.enabled and not game.arcade.cursed
func active() -> bool:return enabled() and active_left>0
func clown():
	for m in game.monsters:
		if m.kind=="clown":return m
	return null
func clear_boxes() -> void:
	for box in boxes:
		if is_instance_valid(box):box.queue_free()
	boxes=[]
func reset() -> void:
	until_event=180;active_left=0;box_clock=5;event_count=0;clown_throw=0;clear_boxes();cancel_trip();slow_left=0;game.player.party_multiplier=1;rng.randomize()
func start_event() -> void:
	if not enabled():return
	active_left=30;box_clock=5;event_count+=1;apply_clown()
func apply_clown() -> void:
	var m=clown()
	if m==null:return
	var path="res://assets/revel_clown_v015.png" if active() else "res://assets/clown.png"
	var texture=load(path)
	if m.sprite.texture!=texture:
		m.sprite.frame=0;m.sprite.texture=texture;m.sprite.hframes=3 if active() else 2;m.sprite.vframes=2;m.sprite.pixel_size=2.7/(texture.get_height()/2.0)
func pose_clown(m: Dictionary,normal_pose: int,crawling: bool) -> void:
	if not active():return
	apply_clown()
	m.sprite.frame=3 if clown_throw>0 else (2 if box_clock<.35 and not crawling else (4 if crawling else (5 if normal_pose==3 else int(game.elapsed*5)%2)))
	if not crawling:m.sprite.position.y+=.12
func create_box(f: int,a: Vector3,b: Vector3):
	var box=preload("res://scripts/party_box.gd").new(game,f,a,b);add_child(box);boxes.append(box);return box
func throw_box() -> void:
	var m=clown()
	if m==null or boxes.size()>=96:return
	var cell: Vector3i=game.map.nearest(m.pos,m.floor)
	# A short random walk chooses a landing; there is no player-position lookup.
	for i in range(rng.randi_range(1,3)):
		var candidates: Array=[]
		for id_value in game.map.graph.get_point_connections(game.map.id(cell)):
			var next: Vector3i=game.map.key(id_value)
			if next.y==m.floor and not game.map.graph.is_point_disabled(id_value):candidates.append(next)
		if not candidates.is_empty():cell=candidates[rng.randi_range(0,candidates.size()-1)]
	var end: Vector3=game.map.world(cell)+Vector3.UP*.3;var start: Vector3=m.pos+Vector3.UP*(.6 if game.director.in_duct(m) else 1.4)
	if m.floor==game.floor_index:
		var q=PhysicsRayQueryParameters3D.create(start,end,1,[game.player.get_rid()]);var hit=game.player.get_world_3d().direct_space_state.intersect_ray(q)
		if not hit.is_empty():end=game.map.world(game.map.nearest(m.pos,m.floor))+Vector3.UP*.3
	create_box(m.floor,start,end);clown_throw=.28
func update(dt: float) -> void:
	if not enabled():
		if active_left>0:active_left=0;apply_clown()
		if game.arcade.cursed and (not boxes.is_empty() or tripped):clear_boxes();cancel_trip()
		return
	if game.state!="play":recovering=false;for_box_sync();return
	clown_throw=maxf(0,clown_throw-dt);slow_left=maxf(0,slow_left-dt)
	var before=until_event;until_event-=dt;var event_dt=dt
	if until_event<=0:
		until_event=180+fmod(until_event,180);start_event();event_dt=maxf(0,dt-before)
	if active_left>0:
		var spent=minf(active_left,event_dt);active_left=maxf(0,active_left-spent)
		if game.frozen<=0 and not game.sword.is_stunned(4):
			box_clock-=spent
			while box_clock<=0:box_clock+=5;throw_box()
		if active_left<=0:apply_clown();clown_throw=0
	for box in boxes.duplicate():
		if not is_instance_valid(box):boxes.erase(box);continue
		box.update(dt)
		if not box.flying and box.floor_index==game.floor_index and not game.survival.is_hidden() and Vector2(box.pos.x-game.player.position.x,box.pos.z-game.player.position.z).length()<.8:
			boxes.erase(box);box.queue_free()
			if not tripped and not game.skills.fallen and not game.arcade.absorbs():trip()
	if tripped:
		trip_time+=dt
		if recovering or Input.is_physical_key_pressed(KEY_P):
			recovery=minf(3,recovery+dt)
			if recovery>=3:stand_up()
	game.player.party_multiplier=0 if tripped else (.5 if slow_left>0 else 1.0)
func for_box_sync() -> void:
	for box in boxes:
		if is_instance_valid(box):box.sync()
func trip() -> void:
	if tripped or not enabled():return
	game.sword.cancel_action();game.vault_system.cancel();game.hound.release("trip");game.skills.cancel_sprint();game.skills.block_left=0
	tripped=true;recovery=0;recovering=false;trip_time=0;previous_crouch=game.player.crouched;game.player.set_crouched(true,true);game.player.move_stick=Vector2.ZERO;game.player.velocity=Vector3.ZERO;game.survival.action="party_trip";game.player.party_multiplier=0;game.save_run()
	game.player.camera.h_offset=0;game.player.camera.v_offset=0
func set_recovering(value: bool) -> void:recovering=value and tripped and game.state=="play"
func physics_down(dt: float) -> void:
	game.player.velocity=Vector3(0,-.5 if game.player.is_on_floor() else maxf(-10,game.player.velocity.y-18*dt),0);game.player.move_and_slide();game.player.walking=false
	var fall=smoothstep(0,.28,trip_time);var rise=smoothstep(2.2,3,recovery)
	game.player.camera.position.y=lerpf(game.player.standing_eye,.4,fall*(1-rise));game.player.camera.rotation.x=lerpf(game.player.pitch,.22,fall*(1-rise));game.player.camera.rotation.z=-.20*fall*(1-rise)
func stand_up() -> void:
	cancel_trip();slow_left=2;game.player.party_multiplier=.5;game.save_run()
func cancel_trip(restore_pose: bool=true) -> void:
	if tripped and restore_pose:
		game.player.set_crouched(previous_crouch or not game.player.can_stand(),true);game.player.camera.position.y=.68 if game.player.crouched else game.player.standing_eye;game.player.camera.rotation=Vector3(game.player.pitch,0,0)
	tripped=false;recovering=false;recovery=0;trip_time=0;game.player.party_multiplier=1
	if game.survival.action=="party_trip":game.survival.action="idle"
func serialize() -> Dictionary:
	var records: Array=[]
	for box in boxes:
		if is_instance_valid(box):records.append(box.serialize())
	return {"until_event":until_event,"active_left":active_left,"box_clock":box_clock,"event_count":event_count,"clown_throw":clown_throw,"rng":str(rng.state),"boxes":records,"tripped":tripped,"recovery":recovery,"trip_time":trip_time,"previous_crouch":previous_crouch,"slow_left":slow_left}
func restore(d: Dictionary) -> void:
	reset()
	if not enabled():return
	until_event=clampf(float(d.get("until_event",180)),.001,180);active_left=clampf(float(d.get("active_left",0)),0,30);box_clock=clampf(float(d.get("box_clock",5)),.001,5);event_count=maxi(0,int(d.get("event_count",0)));clown_throw=clampf(float(d.get("clown_throw",0)),0,.55)
	if d.has("rng"):rng.state=int(str(d.rng))
	for record in d.get("boxes",[]).slice(0,96):
		var f=clampi(int(record.get("floor",0)),0,2);var box=create_box(f,Vector3.ZERO,Vector3.ZERO);box.restore(record)
	slow_left=clampf(float(d.get("slow_left",0)),0,2);previous_crouch=bool(d.get("previous_crouch",false));tripped=bool(d.get("tripped",false)) and not game.skills.fallen
	if tripped:
		recovery=clampf(float(d.get("recovery",0)),0,2.999);trip_time=maxf(0,float(d.get("trip_time",0)));game.player.set_crouched(true,true);game.survival.action="party_trip";physics_down(0)
	game.player.party_multiplier=0 if tripped else (.5 if slow_left>0 else 1.0);apply_clown();for_box_sync()
