extends Node3D
var game
var home_floor=2
var active=true
var data: Dictionary={}
var parts: Array=[]
var trail: Array=[]
var cooldown=0.0
var hops: Array=[]
var hop_time=0.0
var hop_start=Vector3.ZERO
var route=PackedInt64Array()
var route_index=0
var repath=0.0
var completed_hops=0
var nav=AStar3D.new()
var closed_edges: Array=[]
var voice: AudioStreamPlayer3D
func _init(g,f: int=2) -> void:game=g;home_floor=f;active=f==2
func _ready() -> void:
	build_nav()
	var texture=load("res://assets/worm_atlas.png") if ResourceLoader.exists("res://assets/worm_atlas.png") else load("res://assets/monster.png")
	for i in range(9):
		var sprite=Sprite3D.new();sprite.texture=texture;sprite.hframes=2;sprite.vframes=2;sprite.frame=0 if i==0 else (3 if i==8 else 2);sprite.pixel_size=(1.8 if i==0 else 1.35)/(texture.get_height()/2.0);sprite.billboard=BaseMaterial3D.BILLBOARD_ENABLED;sprite.texture_filter=BaseMaterial3D.TEXTURE_FILTER_NEAREST;sprite.shaded=false;sprite.alpha_cut=SpriteBase3D.ALPHA_CUT_DISCARD;add_child(sprite);parts.append(sprite)
	var body=preload("res://scripts/enemy_body.gd").new("worm");body.set_crawling(true);game.add_child(body)
	data={"kind":"worm","floor":home_floor,"role":20 if home_floor==2 else 21,"pos":Vector3.ZERO,"sprite":parts[0],"body":body,"flee":0.0,"wait":0.0,"sprint_left":0.0,"route":PackedInt64Array(),"repath":0.0}
	voice=AudioStreamPlayer3D.new();voice.max_distance=24;voice.unit_size=4;voice.pitch_scale=.48;voice.volume_db=-13;add_child(voice)
	if game.audio_enabled:
		var stream=load("res://assets/monster.wav");stream.loop_mode=AudioStreamWAV.LOOP_FORWARD;stream.loop_end=int(stream.get_length()*stream.mix_rate);voice.stream=stream;voice.play()
	reset()
func build_nav() -> void:
	nav=AStar3D.new();closed_edges=[]
	for n in game.map.graph.get_point_ids():
		if game.map.key(n).y==home_floor:nav.add_point(n,game.map.graph.get_point_position(n))
	for n in nav.get_point_ids():
		for other in game.map.graph.get_point_connections(n):
			if nav.has_point(other):nav.connect_points(n,other,true)

func reset() -> void:
	if data.is_empty():return
	data.pos=game.map.world(game.map.nearest(Vector3(22*game.map.TILE,0,18*game.map.TILE),home_floor));data.flee=0;data.wait=0;cooldown=0;hops=[];trail=[];route=PackedInt64Array();repath=0;hop_time=0;completed_hops=0;draw_parts()
func draw_parts() -> void:
	visible=active and not (game.arcade and game.arcade.cursed) and game.floor_index==home_floor and game.state in ["play","intro","pause","keypad"]
	voice.position=data.pos;voice.stream_paused=not (visible and game.state=="play" and game.frozen<=0)
	data.body.collision_layer=2 if visible and hops.is_empty() else 0;data.body.collision_mask=1 if visible and hops.is_empty() else 0
	data.body.position=Vector3(data.pos.x,.025+game.world.stair_elevation(data.pos,home_floor),data.pos.z)
	if trail.is_empty():
		for i in range(65):trail.append(data.pos+Vector3.BACK*float(i)*.12)
	if trail[0].distance_to(data.pos)>.1:trail.push_front(data.pos)
	while trail.size()>180:trail.pop_back()
	for i in range(parts.size()):
		var distance=float(i)*.65;var p: Vector3=trail[0]
		for j in range(1,trail.size()):
			var length=trail[j-1].distance_to(trail[j])
			if length>=distance:
				p=trail[j-1].lerp(trail[j],distance/maxf(.001,length));break
			distance-=length;p=trail[j]
		parts[i].position=p+Vector3.UP*((.59 if i==0 else .42)+game.world.stair_elevation(p,home_floor))+Vector3(0,sin(game.elapsed*3.2-float(i)*.8)*.045,0)
		parts[i].modulate=Color("83b9c3") if game.frozen>0 else Color.WHITE
func candidate_hops(c: Vector3i) -> Array:
	var result: Array=[]
	for d in game.map.DIRS:
		var middle=Vector2i(c.x+d.x,c.z+d.y);var end=Vector3i(c.x+d.x*2,home_floor,c.z+d.y*2)
		if game.map.grids[home_floor].has(middle) or game.map.vent_cells[home_floor].has(middle):continue
		if not game.map.grids[home_floor].has(Vector2i(end.x,end.z)):continue
		if game.map.graph.is_point_disabled(game.map.id(end)):continue
		if not landing_clear(game.map.world(end)):continue
		result.append(end)
	return result
func landing_clear(p: Vector3) -> bool:
	var shape=SphereShape3D.new();shape.radius=.4
	var q=PhysicsShapeQueryParameters3D.new();q.shape=shape;q.transform=Transform3D(Basis.IDENTITY,p+Vector3.UP*.48);q.collision_mask=1;q.exclude=[data.body.get_rid(),game.player.get_rid()]
	return get_world_3d().direct_space_state.intersect_shape(q,1).is_empty()
func begin_hops() -> bool:
	if cooldown>0 or not hops.is_empty() or game.survival.is_hidden() or data.flee>0:return false
	var cell: Vector3i=game.map.nearest(data.pos,home_floor)
	if data.pos.distance_to(game.map.world(cell))>.35:return false
	var best=INF;var chain: Array=[]
	for first in candidate_hops(cell):
		for second in candidate_hops(first):
			if second==cell:continue
			var score=game.map.world(second).distance_to(game.player.position)
			if score<best:best=score;chain=[game.map.world(first),game.map.world(second)]
	if chain.is_empty():return false
	hops=chain;hop_start=data.pos;hop_time=0;game.sound("wood",-20);return true
func update(dt: float) -> void:
	if not active or (game.arcade and game.arcade.cursed) or game.state!="play":draw_parts();return
	game.arcade.update_charge(data,dt)
	cooldown=maxf(0,cooldown-dt);data.flee=maxf(0,data.flee-dt);data.wait=maxf(0,data.wait-dt)
	if game.floor_index!=home_floor or not active:draw_parts();return
	if game.frozen>0 or data.wait>0 or game.sword.is_stunned(data.role):draw_parts();return
	if not hops.is_empty():
		hop_time+=dt;var t=clampf(hop_time/1.25,0,1);data.pos=hop_start.lerp(hops[0],smoothstep(0,1,t))+Vector3.UP*sin(t*PI)*4.15
		if t>=1:
			data.pos=hops.pop_front();completed_hops+=1;hop_start=data.pos;hop_time=0
			if hops.is_empty():cooldown=15;route=PackedInt64Array();repath=0
	else:
		begin_hops()
		if hops.is_empty():crawl(dt)
	draw_parts()
	if hops.is_empty() and data.flee<=0 and game.immunity<=0 and not game.survival.is_hidden() and data.pos.distance_to(game.player.position)<1.35:game.caught(data)
func crawl(dt: float) -> void:
	repath-=dt
	if repath<=0:
		var from: Vector3i=game.map.nearest(data.pos,home_floor);var to: Vector3i=game.map.nearest(game.player.position,home_floor)
		if game.clock_skill.is_active():to=game.map.nearest(game.clock_skill.body.position,home_floor)
		if data.flee>0 or game.survival.is_hidden():
			var far=-1.0
			for n in game.map.graph.get_point_connections(game.map.id(from)):
				var cell: Vector3i=game.map.key(n)
				if cell.y!=home_floor:continue
				var distance=game.map.world(cell).distance_to(game.player.position)
				if distance>far:far=distance;to=cell
		for edge in closed_edges:
			if not nav.are_points_connected(edge.a,edge.b):nav.connect_points(edge.a,edge.b,true)
		closed_edges=game.incidents.closed_edges.filter(func(edge):return nav.has_point(edge.a) and nav.has_point(edge.b)).duplicate(true)
		for edge in closed_edges:
			if nav.are_points_connected(edge.a,edge.b):nav.disconnect_points(edge.a,edge.b,true)
		for n in nav.get_point_ids():nav.set_point_disabled(n,game.map.graph.is_point_disabled(n))
		route=nav.get_id_path(game.map.id(from),game.map.id(to));route_index=game.enemy_motion.start_index(route,data.pos,data);repath=.85
	if route_index>=route.size():return
	var next: Vector3i=game.map.key(route[route_index])
	if next.y!=home_floor:route=PackedInt64Array();return
	var dest: Vector3=game.enemy_motion.waypoint(data,next)
	if dest.distance_to(data.pos)<.18:route_index+=1;return
	game.enemy_motion.advance(data,dest,dt,next)
func shot_distance(origin: Vector3,direction: Vector3,limit: float) -> float:
	if game.arcade.cursed:return INF
	if game.floor_index!=home_floor or not active:return INF
	var nearest=limit
	for part in parts:
		var along=(part.global_position-origin).dot(direction)
		if along>0 and along<nearest and part.global_position.distance_to(origin+direction*along)<.78:nearest=along
	return nearest if nearest<limit else INF
func shot() -> void:
	if not hops.is_empty():data.pos=hops.back();hops=[];cooldown=15
	data.flee=20;route=PackedInt64Array();repath=0;game.notify(game.text("WORM HIT · RETREATS FOR 20s","命中蠕虫 · 退避20秒"))
func serialize() -> Dictionary:
	var points: Array=[]
	for p in hops:points.append([p.x,p.y,p.z])
	return {"pos":[data.pos.x,data.pos.y,data.pos.z],"flee":data.flee,"wait":data.wait,"cooldown":cooldown,"hops":points,"hop_start":[hop_start.x,hop_start.y,hop_start.z],"hop_time":hop_time,"eye_charge":data.get("eye_charge",0),"eye_seen":data.get("eye_seen",false)}
func restore(d: Dictionary) -> void:
	reset();var p=d.get("pos",[])
	if p.size()==3:data.pos=Vector3(float(p[0]),clampf(float(p[1]),0,4.2),float(p[2]))
	cooldown=clampf(float(d.get("cooldown",0)),0,15);data.flee=clampf(float(d.get("flee",0)),0,20);data.wait=clampf(float(d.get("wait",0)),0,6.5)
	data.eye_charge=clampf(float(d.get("eye_charge",0)),0,2);data.eye_seen=bool(d.get("eye_seen",false))
	for point in d.get("hops",[]):
		if point is Array and point.size()==3 and hops.size()<2:
			var end=Vector3(float(point[0]),0,float(point[2]));var c: Vector3i=game.map.cell_at(end,home_floor)
			if game.map.grids[home_floor].has(Vector2i(c.x,c.z)):hops.append(end)
	p=d.get("hop_start",[])
	if not hops.is_empty() and p.size()==3:hop_start=Vector3(float(p[0]),0,float(p[2]));hop_time=clampf(float(d.get("hop_time",0)),0,1.25)
	else:hops=[];data.pos=game.map.world(game.map.nearest(data.pos,home_floor))
	trail=[];draw_parts()
func _exit_tree() -> void:
	if is_instance_valid(voice):voice.stop();voice.stream=null
	if data.has("body") and is_instance_valid(data.body):data.body.queue_free()
