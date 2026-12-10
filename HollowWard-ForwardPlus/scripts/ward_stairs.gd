extends RefCounted
var world
var landings: Array=[]
var materials: Array=[]
func _init(w) -> void:world=w
func prepare() -> void:
	if not materials.is_empty():return
	for i in range(4):
		var m=world.make_surface(Vector2((i%2)*.5,(i/2)*.5),Color.WHITE,3)
		m.set_shader_parameter("atlas",load("res://assets/stair_materials_v014.png"));m.set_shader_parameter("has_atlas",true);materials.append(m)
func clear() -> void:landings=[]
func beam(root: Node3D,a: Vector3,b: Vector3,width: float,material: Material) -> void:
	var node=world.local_box(root,(a+b)*.5,Vector3(width,a.distance_to(b),width),material)
	node.quaternion=Quaternion(Vector3.UP,(b-a).normalized())
func build(c: Vector3i,up: bool) -> void:
	prepare();var root=Node3D.new();root.name="Stairwell_%d_%d_%d"%[c.x,c.y,c.z];world.add_child(root);root.position=world.map.world(c)
	var exit_direction: Vector3=world.map.landing_exit(c);root.rotation.y=atan2(exit_direction.x,exit_direction.z)
	landings.append({"root":root,"floor":c.y,"cell":c,"up":up})
	# Eight shallow steps fit the reserved landing and lead into the floor transition.
	for i in range(8):
		var height=(i+1)*.14;var z=1.4-i*.4
		world.local_box(root,Vector3(0,height*.5,z),Vector3(2.25,height,.4),materials[1])
		var top=MeshInstance3D.new();var plane=PlaneMesh.new();plane.size=Vector2(2.25,.4);top.mesh=plane;top.material_override=materials[0];top.position=Vector3(0,height+.002,z);root.add_child(top)
		# Dark tread nosing and a worn yellow edge remain legible in low light.
		world.local_box(root,Vector3(0,height-.015,z+.194),Vector3(2.27,.035,.035),materials[0])
	for side in [-1,1]:
		for i in [0,2,4,7]:
			var z=1.4-i*.4;var h=(i+1)*.14
			world.local_box(root,Vector3(side*1.19,h+.46,z),Vector3(.055,.92,.055),materials[2])
		beam(root,Vector3(side*1.19,1.0,1.65),Vector3(side*1.19,2.105,-1.65),.075,materials[2])
		beam(root,Vector3(side*1.19,.56,1.55),Vector3(side*1.19,1.665,-1.55),.038,materials[2])
		for i in range(8):world.local_box(root,Vector3(side*1.27,(i+1)*.14+.07,1.4-i*.4),Vector3(.10,.14,.4),materials[1])
	# The walkable collider is a continuous wedge under the visible treads.
	var body=StaticBody3D.new();body.name="StairRamp";body.set_meta("stair_ramp",true);root.add_child(body)
	var shape=CollisionShape3D.new();var wedge=ConvexPolygonShape3D.new();var points=PackedVector3Array()
	for x in [-1.13,1.13]:
		points.append(Vector3(x,0,1.6));points.append(Vector3(x,0,-1.6));points.append(Vector3(x,1.12,-1.6))
	wedge.points=points;shape.shape=wedge;body.add_child(shape)
	var sign=world.label(("UP" if up else "DOWN")+"  /  F%d"%(c.y+2 if up else c.y),root.to_global(Vector3(0,2.45,-1.44)),Color("b2c7ba"),.009,true);sign.name="StairDirection"
	world.local_box(root,Vector3(0,2.45,-1.5),Vector3(1.35,.5,.055),materials[2])
	for x in [-.48,.48]:world.local_box(root,Vector3(x,3.08,-1.5),Vector3(.025,.78,.025),materials[2])
	# Chevron follows the flight rather than assuming every landing points north.
	for side in [-1,1]:beam(root,Vector3(0,.012,2.05),Vector3(side*.25,.012,2.35),.04,materials[0])
func elevation(p: Vector3,f: int) -> float:
	for landing in landings:
		if landing.floor!=f or not is_instance_valid(landing.root):continue
		var local: Vector3=landing.root.transform.affine_inverse()*p
		if absf(local.x)<1.14 and local.z>=-1.6 and local.z<=1.6:return (1.6-local.z)*.35
	return 0
func set_light(value: float,alarm: float) -> void:
	for m in materials:m.set_shader_parameter("brightness",value);m.set_shader_parameter("alarm_amount",alarm)
