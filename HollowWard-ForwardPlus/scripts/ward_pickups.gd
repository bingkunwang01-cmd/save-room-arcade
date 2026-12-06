extends RefCounted
# Shared material instances keep the fifty books on a floor inexpensive.
var world
var skins: Dictionary={}
func _init(w) -> void:world=w
func skin(kind: String) -> Array:
	if skins.has(kind):return skins[kind]
	var row={"normal":0,"blue":1,"red":2,"gold":3}.get(kind,0)
	var result: Array=[]
	for column in range(4):
		var material=world.make_surface(Vector2(column*.25,row*.25),Color.WHITE,3)
		material.set_shader_parameter("atlas",load("res://assets/book_materials_v014.png"));material.set_shader_parameter("has_atlas",true);material.set_shader_parameter("tile_extent",Vector2(.25,.25))
		result.append(material)
	skins[kind]=result
	return result
func face(root: Node3D,p: Vector3,size_value: Vector2,rotation_value: Vector3,material: Material) -> void:
	var node=MeshInstance3D.new();var mesh=QuadMesh.new();mesh.size=size_value;node.mesh=mesh;node.position=p;node.rotation=rotation_value;node.material_override=material;root.add_child(node)
func make(kind: String="normal") -> Node3D:
	var root=Node3D.new();root.name="BoundVolume_"+kind;root.set_meta("book_kind",kind);var materials=skin(kind)
	# Separate covers, recessed page block, spine and binding bands give a real silhouette.
	world.local_box(root,Vector3.ZERO,Vector3(.47,.17,.62),materials[3])
	for y in [-.108,.108]:world.local_box(root,Vector3(0,y,0),Vector3(.55,.045,.72),materials[1])
	face(root,Vector3(0,.133,0),Vector2(.55,.72),Vector3(-PI*.5,0,0),materials[0])
	face(root,Vector3(0,-.133,0),Vector2(.55,.72),Vector3(PI*.5,0,0),materials[1])
	world.local_box(root,Vector3(-.262,0,0),Vector3(.05,.23,.7),materials[2])
	for z in [-.23,-.12,.17,.27]:world.local_box(root,Vector3(-.29,0,z),Vector3(.012,.235,.025),materials[2])
	# A narrow cloth bookmark protrudes from the fore-edge, without adding a collider.
	world.local_box(root,Vector3(.12,-.025,.36),Vector3(.045,.012,.12),materials[2])
	root.rotation.x=.24;root.rotation.z=-.10
	return root
func set_light(value: float,alarm: float) -> void:
	for materials in skins.values():
		for material in materials:material.set_shader_parameter("brightness",value);material.set_shader_parameter("alarm_amount",alarm)
