extends RefCounted
var glows: Array=[]
var game
var root: Node3D
var bulb_count=0
var strings=0
func _init(m) -> void:glows=m.hall_glows;game=m.game
func build() -> void:
	root=Node3D.new();root.name="CarnivalFestoonLights";game.world.add_child(root);bulb_count=0;strings=0
	var points: Array=[[],[],[],[],[]];var wires: Array=[];var cells: Array=[]
	for z in [31,33,35]:cells.append(Vector2i(game.map.entry.x,z))
	for c in game.map.grids[0]:
		if posmod(c.x*17+c.y*31,29)==0 and not cells.has(c):cells.append(c)
	for cell in cells:
		if strings>=30:break
		var c=Vector3i(cell.x,0,cell.y)
		if game.map.stair_at(c)!=null:continue
		var axis=Vector3.RIGHT if game.map.grids[0].has(cell+Vector2i.UP) or game.map.grids[0].has(cell+Vector2i.DOWN) else Vector3.BACK
		var center=game.map.world(c);var last=center-axis*1.62+Vector3.UP*3.27
		for i in range(1,13):
			var t=i/12.0;var p=center+axis*lerpf(-1.62,1.62,t)+Vector3.UP*(3.27-sin(t*PI)*.27)
			wires.append([last,p]);last=p
			if i%2==1:points[(i/2+strings)%5].append(p-Vector3.UP*.085);bulb_count+=1
		strings+=1
	var wire_mesh=MultiMesh.new();wire_mesh.transform_format=MultiMesh.TRANSFORM_3D;wire_mesh.mesh=BoxMesh.new();wire_mesh.instance_count=wires.size()
	for i in range(wires.size()):
		var a: Vector3=wires[i][0];var b: Vector3=wires[i][1];var basis=Basis(Quaternion(Vector3.UP,(b-a).normalized())).scaled(Vector3(.014,a.distance_to(b),.014));wire_mesh.set_instance_transform(i,Transform3D(basis,(a+b)*.5))
	var wire_node=MultiMeshInstance3D.new();wire_node.multimesh=wire_mesh;wire_node.material_override=game.world.prop_materials[2];root.add_child(wire_node)
	for color_index in range(5):
		var mm=MultiMesh.new();mm.transform_format=MultiMesh.TRANSFORM_3D;var sphere=SphereMesh.new();sphere.radius=.06;sphere.height=.135;sphere.radial_segments=8;sphere.rings=4;mm.mesh=sphere;mm.instance_count=points[color_index].size()
		for i in range(points[color_index].size()):mm.set_instance_transform(i,Transform3D(Basis.IDENTITY,points[color_index][i]))
		var bulbs=MultiMeshInstance3D.new();bulbs.multimesh=mm;bulbs.material_override=glows[color_index];root.add_child(bulbs)
