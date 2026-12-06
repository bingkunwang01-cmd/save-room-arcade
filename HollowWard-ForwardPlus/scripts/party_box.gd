extends Node3D
var game
var floor_index=0
var pos=Vector3.ZERO
var start=Vector3.ZERO
var landing=Vector3.ZERO
var flight=0.0
var flying=true
var goal=Vector3.ZERO
var wander_left=0.0
var sprite: Sprite3D
var body: CharacterBody3D
func _init(g,f: int,a: Vector3,b: Vector3) -> void:game=g;floor_index=f;pos=a;start=a;landing=b;goal=b
func _ready() -> void:
	sprite=Sprite3D.new();sprite.texture=load("res://assets/arcade_ornaments_v014.png");sprite.hframes=2;sprite.vframes=2;sprite.frame=0;sprite.pixel_size=.72/(sprite.texture.get_width()/2.0);sprite.billboard=BaseMaterial3D.BILLBOARD_ENABLED;sprite.texture_filter=BaseMaterial3D.TEXTURE_FILTER_NEAREST;sprite.shaded=false;sprite.alpha_cut=SpriteBase3D.ALPHA_CUT_DISCARD;add_child(sprite)
	body=CharacterBody3D.new();body.collision_layer=0;body.collision_mask=0;body.safe_margin=.01;add_child(body)
	var collision=CollisionShape3D.new();var shape=CapsuleShape3D.new();shape.radius=.23;shape.height=.5;collision.shape=shape;collision.position.y=.25;body.add_child(collision);sync()
func sync() -> void:
	visible=floor_index==game.floor_index and game.state in ["play","pause","arcade_machine","arcade_map","settings"]
	sprite.position=pos;sprite.rotation.z=sin(flight*8)*.13 if flying else sin(game.elapsed*2.5+pos.x)*.045
	body.position=Vector3(pos.x,.03+game.world.stair_elevation(pos,floor_index),pos.z);body.collision_mask=1 if visible and not flying else 0
func choose_goal() -> void:
	# Only map connectivity and the event RNG are used: boxes never look up a player target.
	var cell: Vector3i=game.map.nearest(pos,floor_index);var candidates: Array=[]
	for id_value in game.map.graph.get_point_connections(game.map.id(cell)):
		var next: Vector3i=game.map.key(id_value)
		if next.y==floor_index and not game.map.graph.is_point_disabled(id_value):candidates.append(next)
	goal=game.map.world(candidates[game.party.rng.randi_range(0,candidates.size()-1)]) if not candidates.is_empty() else game.map.world(cell)
	wander_left=game.party.rng.randf_range(2.0,5.0)
func update(dt: float) -> void:
	if game.state!="play":sync();return
	if flying:
		flight=minf(.8,flight+dt);var t=flight/.8;pos=start.lerp(landing,t)+Vector3.UP*sin(t*PI)*.7
		if flight>=.8:flying=false;pos=landing;choose_goal()
	else:
		wander_left-=dt
		if wander_left<=0 or Vector2(pos.x-goal.x,pos.z-goal.z).length()<.12:choose_goal()
		var next: Vector3=pos.move_toward(Vector3(goal.x,pos.y,goal.z),.6*dt)
		if floor_index==game.floor_index:
			sync();var motion=next-pos;motion.y=game.world.stair_elevation(next,floor_index)-game.world.stair_elevation(pos,floor_index)
			var hit=body.move_and_collide(motion,false,.01);pos.x=body.position.x;pos.z=body.position.z
			if hit!=null:wander_left=0
		else:pos=next
		pos.y=.30+game.world.stair_elevation(pos,floor_index)
	sync()
func serialize() -> Dictionary:
	return {"floor":floor_index,"pos":[pos.x,pos.y,pos.z],"start":[start.x,start.y,start.z],"landing":[landing.x,landing.y,landing.z],"flight":flight,"flying":flying,"goal":[goal.x,goal.y,goal.z],"wander_left":wander_left}
func restore(d: Dictionary) -> void:
	for key in ["pos","start","landing","goal"]:
		var p=d.get(key,[])
		if p.size()==3:set(key,Vector3(float(p[0]),float(p[1]),float(p[2])))
	flight=clampf(float(d.get("flight",0)),0,.8);flying=bool(d.get("flying",false));wander_left=clampf(float(d.get("wander_left",0)),0,5);sync()
