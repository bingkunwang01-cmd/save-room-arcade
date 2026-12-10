extends RefCounted
var game
var root: Node3D
var bodies: Array=[]
func _init(target) -> void:game=target
func clear() -> void:
	for body in bodies:
		if is_instance_valid(body):body.collision_layer=0
	bodies.clear()
	if is_instance_valid(root):root.queue_free()
	root=null
func solid_color(color: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new();mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED;mat.cull_mode=BaseMaterial3D.CULL_DISABLED;mat.albedo_color=color;return mat
func box(parent: Node3D,p: Vector3,s: Vector3,mat: Material) -> MeshInstance3D:
	var mesh := MeshInstance3D.new();var shape := BoxMesh.new();shape.size=s;mesh.mesh=shape;mesh.position=p;mesh.material_override=mat;parent.add_child(mesh);return mesh
func build(events) -> void:
	clear();root=Node3D.new();root.name="FloorIncidents";game.world.add_child(root)
	if game.floor_index==0 and events.gas_left>0:build_gas(events.gas_cells)
	if game.floor_index==2 and events.quake_left>0:
		for edge in events.closed_edges:build_blockage(edge)
func build_gas(cells: Dictionary) -> void:
	var shader := Shader.new();shader.code="""shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never;
varying float seed_value;
void vertex(){seed_value=INSTANCE_CUSTOM.x;}
void fragment(){vec2 p=floor(UV*32.0)/32.0;float drift=sin(p.x*17.0+p.y*9.0+TIME*.7+seed_value*7.0)*.5+.5;float fade=sin(p.x*3.14159)*sin(p.y*3.14159);ALBEDO=vec3(.28,.43,.055);ALPHA=fade*(.12+.24*drift);}
"""
	var material := ShaderMaterial.new();material.shader=shader
	for plane_index in range(3):
		var mesh := QuadMesh.new();mesh.size=Vector2(game.map.TILE,2.7 if plane_index<2 else game.map.TILE)
		var multi := MultiMesh.new();multi.transform_format=MultiMesh.TRANSFORM_3D;multi.use_custom_data=true;multi.mesh=mesh;multi.instance_count=cells.size()
		var index=0
		for id_value in cells:
			var p: Vector3=game.map.world(game.map.key(id_value))+Vector3.UP*(1.2 if plane_index<2 else .04)
			var basis=Basis(Vector3.UP,PI*.5*plane_index) if plane_index<2 else Basis(Vector3.RIGHT,-PI*.5)
			multi.set_instance_transform(index,Transform3D(basis,p));multi.set_instance_custom_data(index,Color(float(id_value%29)/29,0,0,1));index+=1
		var node := MultiMeshInstance3D.new();node.name="ToxicMist_%d"%plane_index;node.multimesh=multi;node.material_override=material;root.add_child(node)
func build_blockage(edge: Dictionary) -> void:
	var a: Vector3=game.map.world(game.map.key(edge.a));var b: Vector3=game.map.world(game.map.key(edge.b));var axis=(b-a).normalized()
	var pivot := Node3D.new();pivot.name="Quake_"+edge.kind;pivot.position=(a+b)*.5;pivot.rotation.y=PI*.5 if absf(axis.x)>.5 else 0;root.add_child(pivot)
	var dark=solid_color(Color("070504"));var rubble=game.world.wood_material
	if edge.kind=="crack":
		var fissure := SurfaceTool.new();fissure.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in range(9):
			var x=-game.map.TILE*.5+float(i)*game.map.TILE/9;var nx=x+game.map.TILE/9;var zig=.16 if i%2==0 else -.14
			for p in [Vector3(x,.032,-.35+zig),Vector3(nx,.032,-.35-zig),Vector3(nx,.032,.35-zig),Vector3(x,.032,-.35+zig),Vector3(nx,.032,.35-zig),Vector3(x,.032,.35+zig)]:fissure.add_vertex(p)
		var mesh := MeshInstance3D.new();mesh.mesh=fissure.commit();mesh.material_override=dark;pivot.add_child(mesh)
		for side in [-1,1]:
			for i in range(6):box(pivot,Vector3(-1.5+i*.6,.08,side*(.45+.06*(i%2))),Vector3(.5,.16,.16),rubble)
	else:
		for i in range(9):
			var block=box(pivot,Vector3(-1.5+float(i%5)*.74,.28+floorf(float(i)/5)*.53,.15 if i%2==0 else -.15),Vector3(.83,.62,.65),rubble);block.rotation.z=(float(i%3)-1)*.21
		box(pivot,Vector3(0,1.12,0),Vector3(3.3,.14,.38),game.world.prop_materials[2]).rotation.z=.11
	var body := StaticBody3D.new();body.name="QuakeCollision";body.collision_layer=1;body.collision_mask=0;pivot.add_child(body);bodies.append(body)
	var collision := CollisionShape3D.new();var shape := BoxShape3D.new();shape.size=Vector3(game.map.TILE,.3 if edge.kind=="crack" else 1.35,.75);collision.shape=shape;collision.position.y=.15 if edge.kind=="crack" else .675;body.add_child(collision)
func update_shake(left: float,floor_index: int) -> void:
	if not game.player:return
	var camera: Camera3D=game.player.camera
	if left<=0 or floor_index!=2:camera.h_offset=0;camera.v_offset=0;camera.rotation.z=0;return
	var phase=30-left;var strength=.04*(.3+.7*(1-smoothstep(0,5,phase)))
	camera.h_offset=(sin(phase*43)+sin(phase*61)*.3)*strength;camera.v_offset=cos(phase*53)*strength*.55;camera.rotation.z=sin(phase*37)*strength*.2
