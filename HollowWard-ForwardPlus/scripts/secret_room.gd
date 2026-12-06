extends RefCounted
var game
var opened=false
var taken=false
var gate: StaticBody3D
var leaf: Node3D
var book: Node3D
var slide=0.0
func _init(g) -> void:game=g
func reset() -> void:opened=false;taken=false;slide=0;game.map.secret_lock(true)
func build() -> void:
	gate=null;leaf=null;book=null
	game.map.secret_lock(not opened)
	if game.floor_index!=0:return
	var w=game.world;var s=game.map.secret
	var slab=StaticBody3D.new();w.add_child(slab)
	var collision=CollisionShape3D.new();var shape=BoxShape3D.new();shape.size=Vector3(game.map.TILE*3,.5,game.map.TILE*4);collision.shape=shape;collision.position=game.map.world(s.center)+Vector3(0,-.25,0);slab.add_child(collision)
	leaf=Node3D.new();leaf.position=s.door;w.add_child(leaf)
	w.local_box(leaf,Vector3(0,1.7,0),Vector3(3.58,3.4,.2),w.locker_material)
	for y in [.4,1.1,1.8,2.5,3.1]:w.local_box(leaf,Vector3(0,y,.13),Vector3(3.3,.06,.06),w.prop_materials[2])
	gate=StaticBody3D.new();gate.set_meta("feature_id","secret_keypad");leaf.add_child(gate)
	var door_shape=CollisionShape3D.new();var box_shape=BoxShape3D.new();box_shape.size=Vector3(3.58,3.4,.24);door_shape.shape=box_shape;door_shape.position.y=1.7;gate.add_child(door_shape)
	var pad=Node3D.new();pad.position=s.door+Vector3(1.42,1.35,.18);w.add_child(pad)
	w.local_box(pad,Vector3.ZERO,Vector3(.38,.59,.09),w.prop_materials[2])
	for row in range(4):
		for col in range(3):w.local_box(pad,Vector3((col-1)*.095,.12-row*.095,.065),Vector3(.055,.055,.02),w.prop_materials[1])
	w.label("ARCHIVE / ACCESS",s.door+Vector3(0,3.05,.18),Color("9cafa6"),.0045)
	if not opened:w.interactables.append({"kind":"keypad","id":"secret_keypad","pos":s.door+Vector3(1.25,1.35,.2)})
	var p: Vector3=s.book
	w.box(p+Vector3(0,.48,0),Vector3(1.3,.96,.8),w.prop_materials[2])
	if not taken:
		book=w.pickups.make("gold");book.position=p+Vector3.UP*1.05;w.add_child(book);w.pickups.set_light(w.brightness_value,w.alarm_amount)
	w.label("VITA",p+Vector3(0,2.1,0),Color("c8bd89"),.007,true)
	slide=1 if opened else 0;apply_gate()
func apply_gate() -> void:
	if not is_instance_valid(gate):return
	gate.collision_layer=0 if opened else 1
	leaf.position.y=slide*3.5
func enter_code(code: String) -> bool:
	if opened:return true
	if code!="666999":game.sound("empty",-9);return false
	opened=true;game.map.secret_lock(false);game.sound("room_door",-8)
	game.world.interactables=game.world.interactables.filter(func(i):return i.kind!="keypad")
	game.save_run();return true
func update(dt: float) -> void:
	if game.state!="play":return
	if game.floor_index!=0:return
	slide=move_toward(slide,1 if opened else 0,dt*.8);apply_gate()
	if is_instance_valid(book):book.rotation.y=game.elapsed*.55;book.position.y=1.1+sin(game.elapsed*2)*.055
	if opened and not taken and game.player.position.distance_to(game.map.secret.book)<game.pickup_radius() and game.pickup_visible(game.map.secret.book):
		taken=true;game.lives+=1
		if is_instance_valid(book):book.queue_free()
		game.sound("reveal",-8);game.notify(game.text("VITALITY BOOK · ONE EXTRA LIFE","生命之书 · 额外获得一条命"));game.save_run()
func serialize() -> Dictionary:return {"opened":opened,"taken":taken}
func restore(d: Dictionary) -> void:opened=bool(d.get("opened",false));taken=bool(d.get("taken",false));opened=opened or taken;game.map.secret_lock(not opened)
