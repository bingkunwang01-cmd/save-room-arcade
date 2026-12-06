extends RefCounted
var game
var awakened=false
var darkness=0.0
func _init(target) -> void:game=target
func reset() -> void:awakened=false;darkness=0;apply_lighting()
func update(dt: float) -> void:
	if game.state!="play":return
	check_threshold()
	if awakened and darkness<1:
		darkness=minf(1,darkness+dt/2.2);apply_lighting()
func check_threshold() -> void:
	if not awakened and game.collected.size()>=75:
		awakened=true;spawn_shadows();game.sound("shadow_awaken",-12)
		game.notify(game.text("75 BOOKS · THREE SHADOWS AWAKEN · KEEP THEM IN SIGHT","收集达到75本 · 三只影子苏醒 · 注视它们可令其停止"))
func apply_lighting() -> void:
	if not game.world:return
	game.world.set_brightness(game.brightness*lerpf(1.0,.76,darkness))
	for node in game.world.get_children():
		if node is WorldEnvironment:node.environment.fog_density=lerpf(.033,.047,darkness)
	if game.ui and is_instance_valid(game.ui.vignette):
		game.ui.vignette.material.set_shader_parameter("amount",lerpf(.8,1.03,darkness));game.ui.vignette.material.set_shader_parameter("center_darkness",darkness*.06)
func point_observed(point: Vector3) -> bool:
	var camera: Camera3D=game.player.camera
	if camera.is_position_behind(point) or camera.global_position.distance_to(point)>camera.far:return false
	var pixel=camera.unproject_position(point);var view=camera.get_viewport().get_visible_rect()
	if not view.grow(-3).has_point(pixel):return false
	var query := PhysicsRayQueryParameters3D.create(camera.global_position,point,5,[game.player.get_rid()])
	return game.player.get_world_3d().direct_space_state.intersect_ray(query).is_empty()
func is_observed(m: Dictionary) -> bool:
	if m.floor!=game.floor_index or game.survival.hidden_kind=="cabinet":return false
	var elevation: float=game.vault_system.enemy_elevation(m.pos,m.floor)
	for offset in [Vector3(0,1.9,0),Vector3(0,1.2,0),Vector3(.3,1.3,0),Vector3(-.3,1.3,0)]:
		if point_observed(m.pos+offset+Vector3.UP*elevation):return true
	return false
func red_sees_player(m: Dictionary) -> bool:
	if m.floor!=game.floor_index or game.survival.is_hidden() or game.clock_skill.is_active():return false
	var delta: Vector3=game.player.position-m.pos
	if delta.length()>26 or delta.length()<.01:return false
	if m.heading.dot(delta.normalized())<0:return false
	var origin: Vector3=m.pos+Vector3.UP*(1.3+game.vault_system.enemy_elevation(m.pos,m.floor))
	var target: Vector3=game.player.position+Vector3.UP*(.6 if game.player.crouched else 1.3)
	var query := PhysicsRayQueryParameters3D.create(origin,target,5,[game.player.get_rid()])
	return game.player.get_world_3d().direct_space_state.intersect_ray(query).is_empty()
func update_charge(m: Dictionary,dt: float) -> void:
	if m.kind!="orb" or m.form!=1:return
	if game.frozen<=0:m.sprint_left=maxf(0,m.sprint_left-dt)
	if not m.sprint_used and m.flee<=0 and game.frozen<=0 and red_sees_player(m):
		m.sprint_used=true;m.sprint_left=3.0;m.repath=0
		game.sound("red_charge",-8);game.notify(game.text("RED MAW · FIRST-SIGHT CHARGE · 3s","红色巨口 · 首次目击冲刺 · 3秒"))
func choose_spawns() -> Array:
	var candidates: Array=[]
	for cell in game.map.grids[game.floor_index]:
		var c=Vector3i(cell.x,game.floor_index,cell.y)
		if game.map.graph.is_point_disabled(game.map.id(c)) or game.map.stair_at(c)!=null:continue
		if game.map.side_rooms.any(func(r):return r.floor==c.y and r.cells.has(Vector2i(c.x,c.z))):continue
		if game.map.vaults.any(func(v):return v.cell==c):continue
		var p: Vector3=game.map.world(c);var distance=p.distance_to(game.player.position)
		if distance<13:continue
		var occupied=false
		for m in game.monsters:
			if m.floor==c.y and p.distance_to(m.pos)<4:occupied=true
		if occupied:continue
		candidates.append({"cell":c,"score":distance+(1000 if point_observed(p+Vector3.UP*1.5) else 0)})
	candidates.sort_custom(func(a,b):return a.score<b.score)
	var chosen: Array=[]
	for item in candidates:
		var near=false
		for c in chosen:
			if game.map.world(c).distance_to(game.map.world(item.cell))<7:near=true
		if not near:chosen.append(item.cell)
		if chosen.size()==3:break
	return chosen
func spawn_shadows(saved: Array=[]) -> void:
	if game.monsters.any(func(m):return m.kind=="shadow"):return
	var spawns=choose_spawns()
	for i in range(3):
		var c: Vector3i=spawns[i] if i<spawns.size() else game.map.nearest(game.map.world(Vector3i(3+i*8,game.floor_index,10)),game.floor_index)
		var sprite := Sprite3D.new();var has_art=ResourceLoader.exists("res://assets/shadows.png")
		sprite.texture=load("res://assets/shadows.png") if has_art else load("res://assets/monster.png");sprite.hframes=3 if has_art else 2;sprite.vframes=1 if has_art else 2;sprite.frame=i;sprite.pixel_size=2.65/(sprite.texture.get_height()/float(sprite.vframes));sprite.billboard=BaseMaterial3D.BILLBOARD_ENABLED;sprite.shaded=false;sprite.alpha_cut=SpriteBase3D.ALPHA_CUT_DISCARD;sprite.texture_filter=BaseMaterial3D.TEXTURE_FILTER_NEAREST;game.world.add_child(sprite)
		var audio := AudioStreamPlayer3D.new();audio.max_distance=22;audio.unit_size=4;audio.volume_db=-15;audio.pitch_scale=.9+i*.08
		if game.audio_enabled and ResourceLoader.exists("res://assets/shadow_breath.wav"):
			var stream=load("res://assets/shadow_breath.wav");stream.loop_mode=AudioStreamWAV.LOOP_FORWARD;stream.loop_end=int(stream.get_length()*stream.mix_rate);audio.stream=stream
		game.world.add_child(audio)
		var m={"kind":"shadow","form":5+i,"floor":c.y,"pos":game.map.world(c),"route":PackedInt64Array(),"index":0,"repath":0.0,"wait":0.0,"sprite":sprite,"audio":audio,"heading":Vector3.FORWARD,"role":5+i,"patrol":0,"flee":0.0,"state":"hunt","observed":false,"sprint_left":0.0,"sprint_used":true}
		if i<saved.size():
			var data=saved[i];m.floor=clampi(int(data.get("floor",c.y)),0,2);m.flee=clampf(float(data.get("flee",0)),0,20)
			var p=data.get("pos",[])
			if p.size()==3:
				m.pos=Vector3(float(p[0]),0,float(p[2]))
				var valid=game.map.cell_at(m.pos,m.floor)
				if not game.map.grids[m.floor].has(Vector2i(valid.x,valid.z)):m.pos=game.map.world(game.map.nearest(m.pos,m.floor))
		game.monsters.append(m);game.enemy_motion.attach(m);sprite.position=m.pos+Vector3.UP*1.3;sprite.visible=m.floor==game.floor_index;audio.play()
func serialize() -> Dictionary:return {"awakened":awakened,"darkness":darkness}
func restore(data: Dictionary,saved_monsters: Array) -> void:
	awakened=bool(data.get("awakened",false)) or game.collected.size()>=75;darkness=clampf(float(data.get("darkness",0)),0,1) if awakened else 0
	if awakened:spawn_shadows(saved_monsters.slice(5))
	apply_lighting()
