extends RefCounted
var game
var active=false
var elapsed=0.0
var duration=1.12
var obstacle_id=""
var start=Vector3.ZERO
var finish=Vector3.ZERO
var height=1.1
var pitch=0.0
var was_crouched=false
var ignored_body
func _init(target) -> void:game=target
func obstacle(id_value: String):
	for item in game.map.vaults:
		if item.id==id_value:return item
	return null
func clear_landing(p: Vector3,exclude: Array) -> bool:
	var shape := CapsuleShape3D.new();shape.radius=.3;shape.height=game.player.standing_height
	var query := PhysicsShapeQueryParameters3D.new();query.shape=shape;query.transform=Transform3D(Basis.IDENTITY,p+Vector3.UP*shape.height*.5);query.collision_mask=7;query.exclude=exclude;query.margin=.005
	return game.player.get_world_3d().direct_space_state.intersect_shape(query,1).is_empty()
func begin(id_value: String) -> bool:
	if game.state!="play" or active or game.survival.is_hidden() or game.survival.action!="idle":return false
	var item=obstacle(id_value)
	if item==null or item.floor!=game.floor_index or not game.world.vault_nodes.has(id_value):return false
	var side=signf((game.player.position-item.pos).dot(item.axis))
	if side==0:side=-1
	var target: Vector3=item.pos-item.axis*side*2.45+Vector3.UP*.08
	var body=game.world.vault_nodes[id_value]
	if not clear_landing(target,[game.player.get_rid(),body.get_rid()]):game.notify(game.text("LANDING BLOCKED","落脚处被挡住了"));return false
	active=true;elapsed=0;obstacle_id=id_value;start=game.player.position;finish=target;height=item.height+.16;pitch=game.player.pitch;was_crouched=game.player.crouched
	game.player.set_crouched(false);game.player.camera.position.y=game.player.standing_eye;game.player.velocity=Vector3.ZERO;game.player.walking=false;ignored_body=body;game.player.add_collision_exception_with(body)
	game.survival.start_action("vault",duration);game.sound_new("cloth_rustle",-10,0.04);game.save_run();return true
func physics_step(dt: float) -> void:
	if not active:return
	elapsed=minf(duration,elapsed+dt);var t=elapsed/duration
	var desired: Vector3=start.lerp(finish,smoothstep(.15,.92,t))
	desired.y=lerpf(start.y,finish.y,t)+height*smoothstep(0,.32,t)*(1-smoothstep(.7,1,t))
	game.player.move_and_collide(desired-game.player.position,false,.01)
	game.player.velocity=Vector3.ZERO;game.player.walking=false;game.survival.action_time=elapsed;game.player.camera.rotation.x=pitch-.17*sin(t*PI)
	if elapsed>=duration:
		if game.player.position.distance_to(finish)>.45 and clear_landing(start,[game.player.get_rid(),ignored_body.get_rid()]):game.player.position=start
		end_vault();game.sound("vault_land",-11);game.save_run()
func end_vault() -> void:
	if is_instance_valid(ignored_body):game.player.remove_collision_exception_with(ignored_body)
	ignored_body=null;active=false;game.survival.action="idle";game.survival.action_time=0;game.player.set_crouched(was_crouched);game.player.camera.position.y=.68 if game.player.crouched else game.player.standing_eye;game.player.camera.rotation.x=game.player.pitch;game.player.velocity=Vector3.ZERO
func cancel() -> void:
	if not active:return
	game.player.position=start;end_vault()
func enemy_elevation(p: Vector3,f: int) -> float:
	var result=0.0
	for item in game.map.vaults:
		if item.floor!=f:continue
		var delta=p-item.pos;var along=absf(delta.dot(item.axis));var side=absf(delta.dot(Vector3(-item.axis.z,0,item.axis.x)))
		if side>game.map.TILE*.5 or along>item.depth*.5+1:continue
		result=maxf(result,item.height*(1-smoothstep(item.depth*.5,item.depth*.5+1,along)))
	return result
func safe_resume(p: Vector3) -> Vector3:
	for item in game.map.vaults:
		if item.floor!=game.floor_index:continue
		var delta=p-item.pos
		if absf(delta.dot(item.axis))<item.depth*.5+.36 and absf(delta.dot(Vector3(-item.axis.z,0,item.axis.x)))<game.map.TILE*.5:
			var side=signf(delta.dot(item.axis));return item.pos+item.axis*(1 if side>=0 else -1)*2.45+Vector3.UP*.08
	return p
func serialize() -> Dictionary:
	return {"active":active,"elapsed":elapsed,"id":obstacle_id,"start":[start.x,start.y,start.z],"finish":[finish.x,finish.y,finish.z],"height":height,"pitch":pitch,"crouched":was_crouched}
func restore(data: Dictionary) -> void:
	active=false;ignored_body=null
	if not bool(data.get("active",false)):return
	var item=obstacle(str(data.get("id","")));var a=data.get("start",[]);var b=data.get("finish",[])
	if item==null or item.floor!=game.floor_index or a.size()!=3 or b.size()!=3 or not game.world.vault_nodes.has(item.id):return
	start=Vector3(float(a[0]),.08,float(a[2]));finish=Vector3(float(b[0]),.08,float(b[2]));height=clampf(float(data.get("height",item.height+.16)),1,1.4);pitch=clampf(float(data.get("pitch",0)),-.65,.65);was_crouched=bool(data.get("crouched",false));elapsed=clampf(float(data.get("elapsed",0)),0,duration);obstacle_id=item.id;active=true
	ignored_body=game.world.vault_nodes[item.id];game.player.add_collision_exception_with(ignored_body);game.player.set_crouched(false);game.player.camera.position.y=game.player.standing_eye;game.survival.start_action("vault",duration);game.survival.action_time=elapsed
	var t=elapsed/duration;game.player.position=start.lerp(finish,smoothstep(.15,.92,t));game.player.position.y+=height*smoothstep(0,.32,t)*(1-smoothstep(.7,1,t))
