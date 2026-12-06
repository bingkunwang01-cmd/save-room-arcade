extends RefCounted
var game
var cooldown=0.0
var flash=0.0
func _init(g) -> void:game=g
func reset() -> void:cooldown=0;flash=0
func update(dt: float) -> void:
	if game.state!="play":return
	cooldown=maxf(0,cooldown-dt);flash=maxf(0,flash-dt)
func clear_at(p: Vector3) -> bool:
	var c: Vector3i=game.map.cell_at(p,game.floor_index)
	if not game.map.grids[game.floor_index].has(Vector2i(c.x,c.z)):return false
	if game.floor_index==0 and not game.secret_room.opened and game.map.secret.cells.has(Vector2i(c.x,c.z)):return false
	if game.map.graph.is_point_disabled(game.map.id(c)):return false
	var shape=CapsuleShape3D.new();shape.radius=.31;shape.height=.84 if game.player.crouched else game.player.standing_height
	var q=PhysicsShapeQueryParameters3D.new();q.shape=shape;q.transform=Transform3D(Basis.IDENTITY,p+Vector3.UP*(shape.height*.5+.025));q.collision_mask=7;q.exclude=[game.player.get_rid()];q.margin=.003
	return game.player.get_world_3d().direct_space_state.intersect_shape(q,1).is_empty()
func blink() -> bool:
	if game.selected_character!="sorcerer" or cooldown>0 or game.arcade.rooted or not game.skills.available():return false
	var start: Vector3=game.player.position;var forward: Vector3=-game.player.global_basis.z;forward.y=0;forward=forward.normalized()
	var found=start;var max_distance=game.map.TILE*3
	# A blink may cross walls, but never the locked archive gate.
	if game.floor_index==0 and not game.secret_room.opened:
		var door: Vector3=game.map.secret.door
		if start.z>door.z and (start+forward*max_distance).z<door.z and absf(forward.z)>.001:
			var crossing=start+forward*((door.z-start.z)/forward.z)
			if absf(crossing.x-door.x)<game.map.TILE*.6:max_distance=maxf(0,start.distance_to(crossing)-.7)
	for distance in range(floori(max_distance*5),2,-1):
		var p=start+forward*(float(distance)/5);p.y=.08
		if clear_at(p):found=p;break
	if start.distance_to(found)<.8:game.notify(game.text("NO SAFE BLINK LANDING","前方没有安全的瞬移落点"));return false
	game.player.position=found;game.player.velocity=Vector3.ZERO;game.player.walking=false;cooldown=game.arcade.skill_cd(10);flash=.45;game.survival.start_action("blink",.45);game.sound("hai_rewind",-13);game.notify(game.text("BLINK · SHIFTED FORWARD","瞬移发动 · 向前跃迁"));game.save_run();return true
func serialize() -> Dictionary:return {"cooldown":cooldown}
func restore(d: Dictionary) -> void:reset();cooldown=clampf(float(d.get("cooldown",0)),0,10)
