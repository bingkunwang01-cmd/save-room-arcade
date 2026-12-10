extends Node
var game
var actors: Array=[]
var serial=100
func _init(g) -> void:game=g
func clear() -> void:
	for actor in actors:
		if is_instance_valid(actor):actor.dispose()
	actors=[];serial=100
func count_kind(kind: String) -> int:return actors.filter(func(a):return is_instance_valid(a) and not a.dead and a.data.kind==kind).size()
func spawn_point(f: int) -> Vector3:
	var candidates: Array=[]
	for c in game.map.grids[f]:
		var cell=Vector3i(c.x,f,c.y)
		if game.map.graph.is_point_disabled(game.map.id(cell)):continue
		var p: Vector3=game.map.world(cell)
		if f==game.floor_index and p.distance_to(game.player.position)<9:continue
		if f==0 and c.y<=0:continue
		candidates.append(p)
	if candidates.is_empty():return game.map.world(game.map.nearest(game.player.position,f))
	return candidates[game.arcade.rng.randi_range(0,candidates.size()-1)]
func spawn(kind: String,f: int,p=Vector3(INF,0,0),id_value: int=-1):
	if id_value<0:id_value=serial;serial+=1
	else:serial=maxi(serial,id_value+1)
	var actor=preload("res://scripts/arcade_actor.gd").new(game,kind,f,spawn_point(f) if is_inf(p.x) else p,id_value);add_child(actor);actors.append(actor);return actor
func update(dt: float) -> void:
	for actor in actors.duplicate():
		if not is_instance_valid(actor):actors.erase(actor);continue
		actor.update(dt)
		if actor.dead:actors.erase(actor);actor.dispose()
func sync_all() -> void:
	for actor in actors:
		if is_instance_valid(actor):actor.sync()
func suppress(id_value: int,seconds: float) -> void:
	for actor in actors:
		if actor.data.role==id_value:actor.data.wait=maxf(actor.data.wait,seconds)
func shot_target(origin: Vector3,direction: Vector3,limit: float) -> Dictionary:
	var best=limit;var target=null
	for actor in actors:
		if actor.dead or actor.data.floor!=game.floor_index:continue
		var distance=actor.shot_distance(origin,direction,best)
		if distance<best:best=distance;target=actor
	return {"distance":best,"target":target}
func serialize() -> Array:
	var result: Array=[]
	for actor in actors:
		if is_instance_valid(actor) and not actor.dead:result.append(actor.serialize())
	return result
func restore(records: Array) -> void:
	clear()
	for record in records.slice(0,40):
		var kind=str(record.get("kind",""));var p=record.get("pos",[])
		if kind not in ["bear","bomber","demon","moth","tentacle"] or p.size()!=3:continue
		var actor=spawn(kind,clampi(int(record.get("floor",0)),0,2),Vector3(float(p[0]),0,float(p[2])),int(record.get("id",serial)))
		actor.data.wait=clampf(float(record.get("wait",0)),0,8);actor.throw_cd=clampf(float(record.get("throw_cd",10)),0,10);actor.attack_cd=clampf(float(record.get("attack_cd",0)),0,2);actor.data.eye_charge=clampf(float(record.get("eye_charge",0)),0,2);actor.data.eye_seen=bool(record.get("eye_seen",false))
		if actor.bomber_motion:actor.bomber_motion.restore(record.get("bomber_motion",{}))
