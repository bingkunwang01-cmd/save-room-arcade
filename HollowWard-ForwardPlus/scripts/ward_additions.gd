extends RefCounted
var game
var lamps: Array=[]
func _init(g) -> void:game=g
func build() -> void:
	lamps=[]
	if game.floor_index!=1:return
	var count=0
	for c in game.map.grids[1]:
		if posmod(c.x*17+c.y*31,23)!=0:continue
		var pivot=Node3D.new();pivot.position=Vector3(c.x*game.map.TILE,3.65,c.y*game.map.TILE);game.world.add_child(pivot)
		game.world.local_box(pivot,Vector3(0,-.35,0),Vector3(.035,.7,.035),game.world.prop_materials[0])
		game.world.local_box(pivot,Vector3(0,-.77,0),Vector3(.85,.16,.5),game.world.prop_materials[2])
		var glow=StandardMaterial3D.new();glow.albedo_color=Color("b5c7bd");glow.emission_enabled=true;glow.emission=Color("567d70");glow.emission_energy_multiplier=.8
		game.world.local_box(pivot,Vector3(0,-.86,0),Vector3(.72,.045,.38),glow)
		lamps.append({"node":pivot,"phase":float(c.x+c.y)*.47});count+=1
		if count>=30:break
func update() -> void:
	if game.state!="play":return
	for lamp in lamps:
		if is_instance_valid(lamp.node):lamp.node.rotation=Vector3(sin(game.elapsed*.95+lamp.phase)*.12,0,sin(game.elapsed*.73+lamp.phase)*.18)
