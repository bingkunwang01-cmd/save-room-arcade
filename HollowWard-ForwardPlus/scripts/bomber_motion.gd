extends RefCounted
var actor
var game
var cooldown=20.0
var phase="walk"
var remaining=0.0
var direction=Vector3.FORWARD
var walk_time=0.0
var blocked=false
func _init(a) -> void:actor=weakref(a);game=a.game
func update(dt: float) -> bool:
	var a=actor.get_ref()
	if a==null:return false
	var m: Dictionary=a.data
	var before_cd=cooldown;var action_dt=dt
	cooldown=maxf(0,cooldown-dt)
	if m.floor!=game.floor_index:
		if phase!="walk":phase="walk";remaining=0
		return false
	if phase=="walk" and cooldown<=0:
		phase="windup";remaining=3;cooldown=20;blocked=false
		action_dt=maxf(0,dt-before_cd);cooldown=maxf(0,20-action_dt)
		direction=game.player.position-m.pos;direction.y=0
		direction=direction.normalized() if direction.length()>.01 else m.heading
		m.heading=direction;m.route=PackedInt64Array();m.repath=0
	if phase=="walk":walk_time+=dt;return false
	var step=minf(action_dt,remaining)
	if phase=="dash" and not blocked:
		var before: Vector3=m.pos;var distance=game.arcade.chase_speed()*3*game.arcade.enemy_multiplier(m)*step
		game.enemy_motion.sync(m)
		# A sweep keeps the charge straight and cannot slide around corners or cross walls.
		var motion=direction*distance;var destination: Vector3=m.pos+motion
		motion.y=game.world.stair_elevation(destination,m.floor)-game.world.stair_elevation(m.pos,m.floor)
		var hit=m.body.move_and_collide(motion,false,.01)
		m.pos=Vector3(m.body.position.x,0,m.body.position.z)
		if hit!=null:blocked=true
		# Test the entire travelled segment so a fast dash cannot tunnel through the player.
		var segment: Vector3=m.pos-before;var nearest: Vector3=before
		if segment.length_squared()>.00001:nearest+=segment*clampf((game.player.position-before).dot(segment)/segment.length_squared(),0,1)
		if nearest.distance_to(Vector3(game.player.position.x,0,game.player.position.z))<1.45 and not game.survival.is_hidden() and game.immunity<=0:
			if not game.sword.intercept(m):game.caught(m)
	remaining=maxf(0,remaining-step)
	if remaining<=0:
		if phase=="windup":phase="dash";remaining=4
		else:phase="walk";remaining=0;m.route=PackedInt64Array();m.repath=0
	return true
func sync() -> void:
	var a=actor.get_ref()
	if a==null:return
	var s: Sprite3D=a.data.sprite
	var texture: Texture2D=load("res://assets/bomber_walk_v015.png" if phase=="walk" else "res://assets/bomber_charge_v015.png")
	if s.texture!=texture:s.frame=0;s.texture=texture;s.hframes=2 if phase=="walk" else 3;s.vframes=2
	s.pixel_size=3.4/(texture.get_height()/2.0)
	if phase=="walk":s.frame=int(walk_time*6)%4
	elif phase=="windup":s.frame=clampi(int(3-remaining),0,2)
	else:s.frame=5 if blocked or remaining<.25 else (3+int((4-remaining)*7)%2)
	s.flip_h=phase=="dash" and direction.cross(game.player.position-a.data.pos).y<0
func serialize() -> Dictionary:return {"cooldown":cooldown,"phase":phase,"remaining":remaining,"direction":[direction.x,0,direction.z],"walk_time":walk_time,"blocked":blocked}
func restore(d: Dictionary) -> void:
	cooldown=clampf(float(d.get("cooldown",20)),0,20);phase=str(d.get("phase","walk"));phase=phase if phase in ["walk","windup","dash"] else "walk";remaining=clampf(float(d.get("remaining",0)),0,3 if phase=="windup" else 4);walk_time=maxf(0,float(d.get("walk_time",0)));blocked=bool(d.get("blocked",false))
	var p=d.get("direction",[])
	if p.size()==3:direction=Vector3(float(p[0]),0,float(p[2])).normalized()
	if direction.length()<.1:direction=Vector3.FORWARD
	sync()
