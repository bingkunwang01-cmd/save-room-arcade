extends RefCounted
var game
var point_cache: Dictionary={}
func _init(target) -> void:game=target
func attach(m: Dictionary) -> void:
	var body=preload("res://scripts/enemy_body.gd").new(m.kind);body.name="PursuerBody_%d"%m.role;game.add_child(body);m.body=body;sync(m)
func sync(m: Dictionary) -> void:
	if not m.has("body") or not is_instance_valid(m.body):return
	var active: bool=m.floor==game.floor_index
	m.body.collision_layer=2 if active else 0;m.body.collision_mask=1 if active else 0
	var stair_height=game.world.stair_elevation(m.pos,m.floor)
	var p=Vector3(m.pos.x,.025+stair_height+(.05 if stair_height>0 else 0.0),m.pos.z)
	if m.body.position.distance_squared_to(p)>.0001:m.body.position=p;m.body.force_update_transform()
	if m.kind=="clown" and game.director.in_duct(m):m.body.set_crawling(true)
func sync_all() -> void:
	for m in game.monsters:sync(m)
func disable_all() -> void:
	for m in game.monsters:
		if m.has("body") and is_instance_valid(m.body):m.body.collision_layer=0;m.body.collision_mask=0
func start_index(route: PackedInt64Array,p: Vector3,m=null) -> int:
	if route.size()<2:return 0
	var first: Vector3i=game.map.key(route[0]);var next: Vector3i=game.map.key(route[1]);var start: Vector3=waypoint(m,first) if m!=null else game.map.world(first);var end: Vector3=waypoint(m,next) if m!=null else game.map.world(next);var offset=p-start;offset.y=0
	if offset.length()<.18:return 1
	if first.y!=next.y:return 0
	var forward: Vector3=(end-start).normalized()
	return 1 if absf(offset.cross(forward).y)<(1.2 if m!=null else .15) and offset.dot(forward)>=-.05 else 0
func advance(m: Dictionary,dest: Vector3,dt: float,next: Vector3i) -> void:
	if m.floor==game.floor_index and m.get("detour_target",dest).distance_to(dest)>1:m.detour=[]
	var goal=dest
	if m.floor==game.floor_index and not m.get("detour",[]).is_empty():
		if m.pos.distance_to(m.detour[0])<.18:m.detour.pop_front()
		if not m.detour.is_empty():dest=m.detour[0]
	var delta=dest-m.pos;delta.y=0
	if delta.length_squared()<.00001:return
	m.heading=delta.normalized()
	var proposed: Vector3=m.pos.move_toward(dest,game.director.enemy_speed(m)*dt)
	if m.floor!=game.floor_index:m.pos=proposed;return
	sync(m)
	if m.kind=="clown":
		var desired: bool=game.director.in_duct(m) or game.map.vent_cells[next.y].has(Vector2i(next.x,next.z))
		if desired:m.body.set_crawling(true)
		elif m.body.crawling and m.body.can_raise_head([m.body.get_rid(),game.player.get_rid()]):m.body.set_crawling(false)
	var motion=proposed-m.pos;motion.y=game.world.stair_elevation(proposed,m.floor)-game.world.stair_elevation(m.pos,m.floor);m.body.sweep(motion)
	var before: Vector3=m.pos
	m.pos=Vector3(m.body.position.x,0,m.body.position.z)
	m.stuck_time=float(m.get("stuck_time",0))+dt if m.pos.distance_to(before)<motion.length()*.3 else 0.0
	if m.stuck_time>.35:
		m.detour=local_detour(m,goal);m.detour_target=goal;m.stuck_time=0

func clear_point(m: Dictionary,p: Vector3) -> bool:
	var stair_height=game.world.stair_elevation(p,m.floor)
	var q=PhysicsShapeQueryParameters3D.new();q.shape=m.body.capsule;q.transform=Transform3D(Basis.IDENTITY,p+Vector3.UP*(m.body.capsule.height*.5+.025+stair_height+(.05 if stair_height>0 else 0.0)));q.collision_mask=1;q.exclude=[m.body.get_rid(),game.player.get_rid()];q.margin=.002
	return game.player.get_world_3d().direct_space_state.intersect_shape(q,1).is_empty()

func waypoint(m: Dictionary,c: Vector3i) -> Vector3:
	var p: Vector3=game.map.world(c)
	if m.floor!=game.floor_index or (m.kind=="clown" and game.map.vent_cells[c.y].has(Vector2i(c.x,c.z))):return p
	var key="%s:%d"%[m.kind,game.map.id(c)]
	if point_cache.has(key) and clear_point(m,point_cache[key]):return point_cache[key]
	var offsets=[Vector3.ZERO,Vector3(.6,0,0),Vector3(-.6,0,0),Vector3(0,0,.6),Vector3(0,0,-.6),Vector3(1.2,0,0),Vector3(-1.2,0,0),Vector3(0,0,1.2),Vector3(0,0,-1.2),Vector3(.9,0,.9),Vector3(-.9,0,.9),Vector3(.9,0,-.9),Vector3(-.9,0,-.9)]
	for offset in offsets:
		if clear_point(m,p+offset):point_cache[key]=p+offset;return p+offset
	return p

func local_detour(m: Dictionary,target: Vector3) -> Array:
	var nav=AStar2D.new();var points: Dictionary={};var origin: Vector3=m.pos;var spacing=.55;var best=-1;var distance=INF
	for x in range(-8,9):
		for z in range(-8,9):
			var cell=Vector2i(x,z);var p=origin+Vector3(x*spacing,0,z*spacing)
			if cell!=Vector2i.ZERO and not clear_point(m,p):continue
			var id_value=(x+8)*17+z+8;points[cell]=id_value;nav.add_point(id_value,Vector2(p.x,p.z))
			var d=p.distance_to(target)
			if d<distance:distance=d;best=id_value
	for cell in points:
		for offset in [Vector2i.RIGHT,Vector2i.DOWN,Vector2i(1,1),Vector2i(-1,1)]:
			if not points.has(cell+offset):continue
			if offset.x!=0 and offset.y!=0 and (not points.has(cell+Vector2i(offset.x,0)) or not points.has(cell+Vector2i(0,offset.y))):continue
			nav.connect_points(points[cell],points[cell+offset],true)
	var result: Array=[]
	if best<0:return result
	var path=nav.get_point_path(points[Vector2i.ZERO],best)
	for i in range(1,path.size()):result.append(Vector3(path[i].x,0,path[i].y))
	return result
func body_radius(m: Dictionary) -> float:
	return m.body.capsule.radius if m.has("body") and is_instance_valid(m.body) else .78
func attack_reach(m: Dictionary) -> float:
	return 1.68 if m.kind=="orb" else (1.6 if m.kind=="clown" else 1.55)
