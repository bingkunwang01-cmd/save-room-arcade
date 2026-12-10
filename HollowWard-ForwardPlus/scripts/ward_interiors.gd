extends RefCounted
## Static hospital fittings share three material batches, with clear navigation lanes.
var world
var layout_cells: Dictionary={}
var map
var floor_index: int
var frame := Transform3D.IDENTITY
var batches: Dictionary = {}
var mats: Dictionary = {}
var obstacles: Array = []
var placements: Array = []
var stats: Dictionary = {}
var occupied: Array = []
var protected: Array = []
var atlas: Texture2D
var collision_body: StaticBody3D
const PAINT = Color("9baca0")
const STEEL = Color("586363")
const DARK = Color("242e2e")
const LINEN = Color("b6b6a3")
const WOOD = Color("67513b")
const FACE_SHADE = [0.78,0.90,0.74,0.84,1.0,0.55]

func _init(target, f: int) -> void:
	world=target;map=world.map;floor_index=f;layout_cells=world.layout_grids[f] if not world.layout_grids.is_empty() else map.grids[f]

func build() -> void:
	atlas=load("res://assets/interiors_atlas.png")
	for key in ["solid","atlas","glow"]:
		var st := SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES);batches[key]=st
		var material := ShaderMaterial.new();var shader := Shader.new()
		shader.code="""shader_type spatial;
render_mode cull_disabled;
uniform sampler2D atlas_texture : source_color, filter_nearest_mipmap_anisotropic, repeat_disable;
uniform bool textured = false;
uniform bool emissive = false;
uniform float brightness = 1.0;
uniform float alarm_amount = 0.0;
uniform float floor_lights_on = 1.0;
uniform vec4 lamp_lights[8];
varying vec3 world_pos;
void vertex(){
 world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment(){
 vec3 c=COLOR.rgb;
 if(textured)c*=texture(atlas_texture,UV).rgb;
 c=mix(c,c*vec3(1.45,0.18,0.12)+vec3(0.04,0.0,0.0),alarm_amount);
 if(emissive){
  float self_lamp = 0.85 * floor_lights_on;
  float best_d = 2.4;
  for(int i = 0; i < 8; i++){
   vec4 lp = lamp_lights[i];
   if(lp.w > 0.01){
    float ld = length(world_pos - lp.xyz);
    if(ld < best_d){best_d = ld; self_lamp = lp.w;}
   }
  }
  ALBEDO = c * 0.25;
  EMISSION = c * (2.6 * smoothstep(0.08, 0.35, self_lamp) * max(self_lamp, 0.0));
  ROUGHNESS = 0.25;
 } else {
  ALBEDO = c;
  ROUGHNESS = 0.90;
  METALLIC = 0.0;
  SPECULAR = 0.14;
 }
}"""
		material.shader=shader;material.set_shader_parameter("atlas_texture",atlas)
		material.set_shader_parameter("textured",key=="atlas");material.set_shader_parameter("emissive",key=="glow");mats[key]=material
	for item in map.barriers:
		if item.cell.y==floor_index:protected.append({"p":map.world(item.cell),"r":3.8})
	for item in map.cabinets:
		if item.floor==floor_index:protected.append({"p":item.pos,"r":2.1});protected.append({"p":item.front,"r":2.1})
	for vent in map.vents:
		if vent.floor!=floor_index:continue
		for mouth in vent.mouths:protected.append({"p":map.world(Vector3i(mouth.outer.x,floor_index,mouth.outer.y)),"r":2.7})
	for stair in map.stairs:
		for c in [stair.a,stair.b]:
			if c.y==floor_index:protected.append({"p":map.world(c),"r":4.5})
	if floor_index==0:protected.append({"p":map.world(map.entry),"r":4.5})
	for door in map.room_doors:
		if door.a.y==floor_index:protected.append({"p":door.pos,"r":2.15})
	for obstacle in map.vaults:
		if obstacle.floor==floor_index:protected.append({"p":obstacle.pos,"r":3.1})
	collision_body=StaticBody3D.new();collision_body.name="InteriorCollision";world.add_child(collision_body)
	build_rooms()
	build_side_rooms()
	build_corridors()
	build_light_switch()
	for key in batches:
		var st: SurfaceTool=batches[key];st.generate_normals()
		var mesh=st.commit()
		if mesh==null:continue
		var instance := MeshInstance3D.new();instance.name="InteriorBatch_"+key;instance.mesh=mesh;instance.material_override=mats[key];instance.gi_mode=GeometryInstance3D.GI_MODE_STATIC;world.add_child(instance)
		stats[key+"_vertices"]=mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX].size()
	world.interior_materials=mats.values();world.interior_obstacles=obstacles;world.interior_placements=placements;world.interior_stats=stats

func stamp(kind: String) -> void:
	stats[kind]=int(stats.get(kind,0))+1

func uv_point(uv: Vector2,tile: int) -> Vector2:
	if tile<0:return uv
	return (Vector2(tile%4,floori(float(tile)/4.0))+Vector2(0.006,0.006)+uv*0.988)/4.0

func face(points: Array,tile: int=-1,color: Color=Color.WHITE,glow: bool=false) -> void:
	var key="atlas" if tile>=0 else ("glow" if glow else "solid")
	var st: SurfaceTool=batches[key]
	var uvs=[Vector2(0,1),Vector2(1,1),Vector2(1,0),Vector2(0,0)]
	st.set_smooth_group(-1)
	for i in [0,1,2,0,2,3]:
		st.set_color(color);st.set_uv(uv_point(uvs[i],tile));st.add_vertex(frame*points[i])

func box(p: Vector3,size: Vector3,color: Color,tile: int=-1,glow: bool=false) -> void:
	var h=size*0.5
	var corners=[p+Vector3(-h.x,-h.y,-h.z),p+Vector3(h.x,-h.y,-h.z),p+Vector3(h.x,h.y,-h.z),p+Vector3(-h.x,h.y,-h.z),p+Vector3(-h.x,-h.y,h.z),p+Vector3(h.x,-h.y,h.z),p+Vector3(h.x,h.y,h.z),p+Vector3(-h.x,h.y,h.z)]
	var faces=[[0,1,2,3],[5,4,7,6],[4,0,3,7],[1,5,6,2],[3,2,6,7],[4,5,1,0]]
	for i in range(6):
		var indices=faces[i]
		face([corners[indices[0]],corners[indices[1]],corners[indices[2]],corners[indices[3]]],tile,color,glow)

func panel(p: Vector3,size: Vector2,tile: int,color: Color=Color.WHITE) -> void:
	var w=size.x*0.5;var h=size.y*0.5
	face([p+Vector3(-w,-h,0),p+Vector3(w,-h,0),p+Vector3(w,h,0),p+Vector3(-w,h,0)],tile,color)

func cylinder(p: Vector3,radius: float,height: float,color: Color) -> void:
	for i in range(8):
		var a=TAU*float(i)/8.0;var b=TAU*float(i+1)/8.0
		var left=Vector3(cos(a)*radius,0,sin(a)*radius);var right=Vector3(cos(b)*radius,0,sin(b)*radius)
		face([p+left+Vector3.DOWN*height*.5,p+right+Vector3.DOWN*height*.5,p+right+Vector3.UP*height*.5,p+left+Vector3.UP*height*.5],-1,color*Color(.78+.2*cos(a),.78+.2*cos(a),.78+.2*cos(a),1))
		face([p+Vector3.UP*height*.5,p+left+Vector3.UP*height*.5,p+right+Vector3.UP*height*.5,p+Vector3.UP*height*.5],-1,color)

func local_label(text: String,p: Vector3,scale_value: float=0.0035) -> void:
	var label=world.label(text,frame*p,Color("bac6b8"),scale_value)
	label.rotation.y=frame.basis.get_euler().y+PI

func footprint(p: Vector3,size: Vector3,yaw: float) -> AABB:
	var rotated=Vector3(size.z,size.y,size.x) if absf(sin(yaw))>.5 else size
	return AABB(p+Vector3(-rotated.x*.5,0,-rotated.z*.5),rotated)

func free_space(bounds: AABB) -> bool:
	var expanded=bounds.grow(.16)
	for existing in occupied:
		if expanded.intersects(existing):return false
	for item in protected:
		var closest=Vector3(clampf(item.p.x,bounds.position.x,bounds.end.x),0,clampf(item.p.z,bounds.position.z,bounds.end.z))
		if closest.distance_to(Vector3(item.p.x,0,item.p.z))<item.r:return false
	# Keep all graph centers and every straight segment between them clear.
	for c in layout_cells:
		var p=Vector3(c.x*map.TILE,0,c.y*map.TILE)
		var clear=bounds.grow(.48)
		if p.x>clear.position.x and p.x<clear.end.x and p.z>clear.position.z and p.z<clear.end.z:return false
		for d in [Vector2i.RIGHT,Vector2i.DOWN]:
			if not layout_cells.has(c+d):continue
			var end=p+Vector3(d.x,0,d.y)*map.TILE
			if d.x!=0 and p.z>clear.position.z and p.z<clear.end.z and maxf(p.x,end.x)>clear.position.x and minf(p.x,end.x)<clear.end.x:return false
			if d.y!=0 and p.x>clear.position.x and p.x<clear.end.x and maxf(p.z,end.z)>clear.position.z and minf(p.z,end.z)<clear.end.z:return false
	return true

func place(kind: String,p: Vector3,yaw: float,size: Vector3) -> bool:
	var bounds=footprint(p,size,yaw)
	if not free_space(bounds):return false
	occupied.append(bounds);obstacles.append(bounds);placements.append({"kind":kind,"pos":p,"bounds":bounds,"yaw":yaw})
	var collision := CollisionShape3D.new();var shape := BoxShape3D.new();shape.size=bounds.size
	if kind in ["bed","surgery","isolation_bed"]:shape.size.y=1.05
	collision.shape=shape;collision.position=Vector3(bounds.get_center().x,shape.size.y*.5,bounds.get_center().z);collision_body.add_child(collision)
	frame=Transform3D(Basis(Vector3.UP,yaw),p)
	match kind:
		"bed","isolation_bed":bed(kind=="isolation_bed")
		"reception":reception()
		"bench":bench()
		"wheelchair":wheelchair()
		"surgery":surgery()
		"trolley":trolley()
		"medicine":medicine()
		"oxygen":oxygen()
		"supplies":supplies()
		"waste":waste()
		"crate_stack":crate_stack()
		"iron_rack":iron_rack()
		"shelf":shelf()
		"records":reception()
	stamp(kind);return true

func legs(width: float,depth: float,height: float,color: Color) -> void:
	for x in [-1,1]:
		for z in [-1,1]:box(Vector3(x*width*.42,height*.5,z*depth*.42),Vector3(.055,height,.055),color)

func bed(isolation: bool) -> void:
	legs(.95,2.05,.55,STEEL)
	box(Vector3(0,.55,0),Vector3(1.04,.11,2.1),STEEL,5)
	box(Vector3(0,.68,0),Vector3(.96,.18,1.97),LINEN)
	box(Vector3(0,.8,.36),Vector3(.98,.06,1.05),Color("687f78") if not isolation else Color("9d8d63"),6 if isolation else -1)
	box(Vector3(0,.83,-.68),Vector3(.7,.17,.43),Color("c1bfaa"))
	for z in [-1,1]:
		box(Vector3(0,.93,z*1.035),Vector3(1.1,.06,.06),PAINT)
		for x in [-1,1]:box(Vector3(x*.51,.69,z*1.035),Vector3(.055,.48,.055),PAINT)
		for x in [-.28,0,.28]:box(Vector3(x,.8,z*1.035),Vector3(.025,.23,.025),PAINT)
	# IV drip stand and bag are kept inside the same reserved footprint.
	cylinder(Vector3(.66,.95,-.72),.018,1.9,STEEL)
	box(Vector3(.66,.1,-.72),Vector3(.42,.055,.42),DARK)
	box(Vector3(.5,1.77,-.72),Vector3(.32,.025,.03),STEEL)
	box(Vector3(.43,1.52,-.72),Vector3(.17,.3,.09),Color("a0b7af"))
	box(Vector3(.43,1.04,-.72),Vector3(.012,.68,.012),Color("697f79"))
	if isolation:
		box(Vector3(-.65,1.82,0),Vector3(.035,1.9,2.15),Color("7c9786"),6)
		box(Vector3(-.65,2.8,0),Vector3(.05,.05,2.2),STEEL)
		var curtain := CollisionShape3D.new();var curtain_shape := BoxShape3D.new();curtain_shape.size=Vector3(.04,1.9,2.15);curtain.shape=curtain_shape;curtain.position=frame*Vector3(-.65,1.82,0);curtain.rotation.y=frame.basis.get_euler().y;collision_body.add_child(curtain)

func reception() -> void:
	box(Vector3(0,.54,0),Vector3(2.25,1.08,.7),Color("71877b") if floor_index==0 else Color("6d8b9a"),7)
	box(Vector3(0,1.12,0),Vector3(2.4,.12,.85),WOOD)
	box(Vector3(-.55,1.39,.02),Vector3(.53,.39,.32),DARK)
	var crt := MeshInstance3D.new();var crt_mesh := QuadMesh.new();crt_mesh.size=Vector2(.45,.31);crt.mesh=crt_mesh;crt.material_override=world.terminal_material();crt.position=frame*Vector3(-.55,1.4,-.149);crt.rotation.y=frame.basis.get_euler().y+PI;world.add_child(crt)
	box(Vector3(-.55,1.17,-.27),Vector3(.57,.045,.16),Color("7e8577"))
	for i in range(3):box(Vector3(.4+i*.16,1.205,-.05),Vector3(.12,.07,.3),Color("b5ad8c"))
	box(Vector3(.8,1.25,.1),Vector3(.22,.14,.18),DARK)
	box(Vector3(-1.11,.7,-.361),Vector3(.022,.65,.015),WOOD)
	box(Vector3(0,.7,-.361),Vector3(.022,.65,.015),WOOD)
	box(Vector3(1.11,.7,-.361),Vector3(.022,.65,.015),WOOD)

func bench() -> void:
	legs(2.05,.54,.43,STEEL)
	box(Vector3(0,.45,0),Vector3(2.15,.12,.56),Color("69504c"),13)
	box(Vector3(0,.8,.21),Vector3(2.15,.58,.09),Color("65504c"),13)
	for x in [-1.03,-.35,.35,1.03]:box(Vector3(x,.62,-.01),Vector3(.035,.1,.59),STEEL)

func wheelchair() -> void:
	box(Vector3(0,.52,0),Vector3(.62,.1,.6),Color("343d3b"))
	box(Vector3(0,.89,.25),Vector3(.62,.62,.08),Color("3c4643"))
	for x in [-1,1]:
		box(Vector3(x*.35,.42,.09),Vector3(.07,.84,.68),DARK)
		box(Vector3(x*.35,.42,.09),Vector3(.085,.55,.48),STEEL)
		box(Vector3(x*.35,.76,-.06),Vector3(.065,.065,.58),STEEL)
		box(Vector3(x*.21,.2,-.43),Vector3(.22,.045,.28),STEEL)

func surgery() -> void:
	box(Vector3(0,.36,0),Vector3(.62,.72,.8),STEEL,5)
	box(Vector3(0,.79,0),Vector3(1.0,.13,2.0),Color("4a7375"))
	for z in [-.7,-.2,.3,.8]:box(Vector3(0,.87,z),Vector3(.95,.035,.42),Color("477578"))
	box(Vector3(0,.94,-.67),Vector3(.6,.13,.38),LINEN)
	for x in [-1,1]:box(Vector3(x*.56,.95,.15),Vector3(.07,.07,1.45),STEEL)
	box(Vector3(.5,3.35,0),Vector3(.07,.5,.07),STEEL)
	box(Vector3(.15,3.09,0),Vector3(.78,.065,.065),STEEL)
	cylinder(Vector3(-.2,2.94,0),.47,.17,Color("81958a"))
	for i in range(5):
		var a=TAU*i/5.0;cylinder(Vector3(-.2+cos(a)*.29,2.835,sin(a)*.29),.11,.03,Color("ced7b5"))
	box(Vector3(.63,1.55,-.74),Vector3(.055,1.25,.055),STEEL)
	box(Vector3(.63,1.8,-.74),Vector3(.52,.38,.16),DARK)
	# Animated ECG surface on a small physical monitor.
	var monitor := MeshInstance3D.new();var screen := QuadMesh.new();screen.size=Vector2(.44,.28);monitor.mesh=screen;monitor.material_override=world.ecg_material();monitor.position=frame*Vector3(.63,1.8,-.829);monitor.rotation.y=frame.basis.get_euler().y+PI;world.add_child(monitor)

func trolley() -> void:
	legs(.8,.55,.83,STEEL)
	for y in [.25,.85]:box(Vector3(0,y,0),Vector3(.88,.055,.62),STEEL,5)
	box(Vector3(0,.9,0),Vector3(.67,.025,.45),Color.WHITE,14)
	for x in [-1,1]:box(Vector3(x*.38,.95,0),Vector3(.035,.16,.55),STEEL)
	box(Vector3(0,.4,0),Vector3(.5,.23,.4),Color("848f88"))
	for x in [-1,1]:
		for z in [-1,1]:box(Vector3(x*.34,.09,z*.21),Vector3(.1,.16,.08),DARK)

func medicine() -> void:
	box(Vector3(0,1.0,0),Vector3(1.2,2.0,.48),Color("8b9b8b"),7)
	panel(Vector3(0,1.29,-.249),Vector2(1.06,1.18),4)
	for x in [-.27,.27]:box(Vector3(x,.4,-.255),Vector3(.13,.025,.025),STEEL)
	box(Vector3(0,.62,-.25),Vector3(1.08,.025,.015),STEEL)

func oxygen() -> void:
	for x in [-.22,.22]:
		cylinder(Vector3(x,.65,0),.17,1.17,Color("6c8977"))
		cylinder(Vector3(x,1.28,0),.045,.14,STEEL)
		panel(Vector3(x,.73,-.175),Vector2(.21,.39),15)
	box(Vector3(0,.12,.17),Vector3(.74,.12,.5),DARK)
	box(Vector3(0,.8,.22),Vector3(.74,.07,.06),STEEL)

func supplies() -> void:
	for i in range(3):
		var p=Vector3(-.25 if i<2 else .28,.23 if i!=1 else .69,.02)
		box(p,Vector3(.52,.44,.57),Color.WHITE,11)
	box(Vector3(0,.035,0),Vector3(1.12,.07,.68),WOOD)

func waste() -> void:
	cylinder(Vector3(0,.48,0),.31,.9,Color("6d6b47"))
	cylinder(Vector3(0,.96,0),.33,.08,Color("9a8548"))
	panel(Vector3(0,.55,-.312),Vector2(.35,.39),10)

func crate_stack() -> void:
	box(Vector3(0,.08,0),Vector3(2.18,.16,2.18),WOOD)
	for p in [Vector3(-.51,.59,-.5),Vector3(.51,.59,-.5),Vector3(-.51,.59,.5),Vector3(.51,.59,.5),Vector3(0,1.43,0)]:
		box(p,Vector3(.98,.86,.95),Color("88704a"),11)
		for x in [-.42,.42]:box(p+Vector3(x,0,-.486),Vector3(.065,.88,.025),WOOD)
		for y in [-.38,.38]:box(p+Vector3(0,y,-.486),Vector3(.98,.06,.025),WOOD)

func shelf() -> void:
	for x in [-1.1,1.1]:
		for z in [-.33,.33]:box(Vector3(x,1.08,z),Vector3(.055,2.16,.055),STEEL)
	for y in [.12,.8,1.48,2.12]:
		box(Vector3(0,y,0),Vector3(2.25,.055,.72),STEEL,5)
		if y>2:continue
		for x in [-.73,0,.73]:box(Vector3(x,y+.27,0),Vector3(.62,.48,.59),Color("aa966b"),11)

func build_side_rooms() -> void:
	if floor_index!=1:return
	for room in map.side_rooms:
		var cell: Vector2i=room.cells[0]
		var p=Vector3((cell.x+.5)*map.TILE,0,(cell.y+.5)*map.TILE)
		place("records" if room.id==0 else ("medicine" if room.id==1 else "trolley"),p,0,Vector3(2.4,2.2,.85))
		var back=Vector3((cell.x+.5)*map.TILE,0,(cell.y+1.5)*map.TILE)
		place("medicine" if room.id!=2 else "shelf",back,0,Vector3(2.4,2.2,.8))

func build_rooms() -> void:
	var index=0
	for room in map.rooms[floor_index]:
		var corners: Array=[]
		for dx in range(-room.half.x,room.half.x):
			for dz in range(-room.half.y,room.half.y):corners.append(Vector3((room.cell.x+dx+.5)*map.TILE,0,(room.cell.y+dz+.5)*map.TILE))
		var main="reception" if floor_index==0 and index%3==0 else ("bed" if floor_index==0 else ("surgery" if floor_index==1 else "crate_stack"))
		var size=Vector3(2.4,1.65,.85) if main=="reception" else (Vector3(2.2,1.92,2.2) if main=="crate_stack" else Vector3(1.55,3.45,2.2))
		for p in corners:
			if place(main,p,0,size):break
		var reversed=corners.duplicate();reversed.reverse()
		if main in ["bed","crate_stack"]:
			for p in reversed:
				if place(main,p,0,size):break
		var extras=["bench","wheelchair"] if floor_index==0 else (["trolley","medicine"] if floor_index==1 else ["supplies","shelf"])
		for kind in extras:
			var extra_size=Vector3(2.16,1.12,.57) if kind=="bench" else (Vector3(2.3,2.2,.75) if kind=="shelf" else (Vector3(1.23,2.02,.5) if kind=="medicine" else Vector3(1.15,1.4,1.0)))
			for p in corners:
				if place(kind,p,PI*.5,extra_size):break
		room_sign(room,index,main)
		index+=1

func room_sign(room: Dictionary,index: int,main: String) -> void:
	var best=INF;var anchor=Vector3.ZERO;var yaw=0.0
	for dx in range(-room.half.x,room.half.x+1):
		for dz in range(-room.half.y,room.half.y+1):
			var cell: Vector2i=room.cell+Vector2i(dx,dz)
			for dir in map.DIRS:
				if layout_cells.has(cell+dir) or map.vent_cells[floor_index].has(cell+dir):continue
				var p=Vector3(cell.x*map.TILE,0,cell.y*map.TILE)+Vector3(dir.x,0,dir.y)*(map.TILE*.5-.12)
				if wall_protected(p):continue
				var distance=p.distance_to(Vector3(room.cell.x*map.TILE,0,room.cell.y*map.TILE))
				if distance<best:best=distance;anchor=p;yaw=atan2(float(dir.x),float(dir.y))
	if best==INF:return
	frame=Transform3D(Basis(Vector3.UP,yaw),anchor)
	box(Vector3(0,2.79,0),Vector3(2.6,.42,.08),[Color("344e45"),Color("344e60"),Color("69552f")][floor_index])
	var name="NURSES STATION" if main=="reception" else ("PATIENT WARD" if floor_index==0 else ("OPERATING THEATRE" if floor_index==1 else "SUPPLY WAREHOUSE"))
	local_label("%d%02d   /   %s"%[floor_index+1,index+1,name],Vector3(0,2.79,-.05),.0026)
	stamp("department_sign")

func iron_rack() -> void:
	for x in [-.82,.82]:
		for z in [-.19,.19]:box(Vector3(x,1.05,z),Vector3(.055,2.1,.055),STEEL)
	for y in [.15,.73,1.31,1.9]:
		box(Vector3(0,y,0),Vector3(1.74,.045,.43),Color("455351"),5)
		for x in [-.5,.3]:box(Vector3(x,y+.12,.03),Vector3(.32,.23,.29),LINEN if y<1 else Color("7b7e69"),11)
	for y in [.4,.95,1.5]:box(Vector3(0,y,.2),Vector3(1.65,.025,.025),STEEL)
	stamp("iron_rack")

func build_corridors() -> void:
	var count=0
	for cell in layout_cells:
		var p=Vector3(cell.x*map.TILE,0,cell.y*map.TILE)
		var seed_value=posmod(cell.x*37+cell.y*19+floor_index*41,97)
		if seed_value%7==0:ceiling_fixture(p,seed_value)
		for d in map.DIRS:
			if layout_cells.has(cell+d) or map.vent_cells[floor_index].has(cell+d):continue
			var direction=Vector3(d.x,0,d.y);var yaw=atan2(float(d.x),float(d.y))
			var wall=p+direction*(map.TILE*.5-.018)
			var demolished=not world.layout_grids.is_empty() and map.grids[floor_index].has(cell+d)
			var trim=[Color("52685e"),Color("4d6c77"),Color("7d6d46")][floor_index]
			if not demolished:
				frame=Transform3D(Basis(Vector3.UP,yaw),wall)
				box(Vector3(0,.1,-.025),Vector3(map.TILE,.2,.055),DARK)
				box(Vector3(0,.91,-.065),Vector3(map.TILE,.12,.13),trim)
				box(Vector3(0,3.45,-.04),Vector3(map.TILE,.15,.08),trim)
				stamp("wall_trim")
			if wall_protected(wall):continue
			if not demolished:
				var key=posmod(seed_value+d.x*13+d.y*23,29)
				if key==0:
					panel(Vector3(0,1.18,-.035),Vector2(1.02,2.35),3)
					for x in [-.55,.55]:box(Vector3(x,1.2,-.065),Vector3(.06,2.4,.06),trim)
					box(Vector3(0,2.42,-.065),Vector3(1.16,.06,.06),trim)
					box(Vector3(.37,1.04,-.09),Vector3(.16,.035,.05),STEEL)
					local_label("%d-%02d"%[floor_index+1,seed_value],Vector3(0,2.62,-.08));stamp("sealed_door")
				elif key in [1,2,3,4]:
					var tiles=[[0,9,8],[1,2,9],[10,11,11]][floor_index]
					var tile=tiles[posmod(seed_value,tiles.size())]
					var dimensions=Vector2(1.55,.95) if tile in [0,1,2] else Vector2(.68,.82)
					if tile==8:dimensions=Vector2(.45,.45)
					box(Vector3(0,1.99,-.035),Vector3(dimensions.x+.08,dimensions.y+.08,.04),DARK)
					panel(Vector3(0,1.99,-.06),dimensions,tile);stamp("wall_detail")
				elif key==5 and floor_index!=2:
					box(Vector3(0,1.4,-.08),Vector3(.21,.32,.16),LINEN)
					box(Vector3(0,1.32,-.18),Vector3(.1,.08,.06),DARK)
					local_label("SANITIZE",Vector3(0,1.72,-.09),.0024);stamp("dispenser")
			if seed_value%5!=0 or count>=48:continue
			var kind=["iron_rack","bench","wheelchair"][seed_value%3] if floor_index==0 else (["medicine","trolley","oxygen"][seed_value%3] if floor_index==1 else ["supplies","shelf"][seed_value%2])
			var size=Vector3(1.8,2.1,.45) if kind=="iron_rack" else (Vector3(2.16,1.12,.57) if kind=="bench" else (Vector3(2.3,2.2,.75) if kind=="shelf" else (Vector3(1.23,2.02,.5) if kind=="medicine" else (Vector3(1.0,1.25,.98) if kind=="wheelchair" else Vector3(1.14,1.4,.7)))))
			var anchor=wall-direction*(size.z*.5+.04)
			if place(kind,anchor,yaw,size):count+=1
	stamp("floor_built")

func wall_protected(p: Vector3) -> bool:
	for item in protected:
		if Vector2(p.x-item.p.x,p.z-item.p.z).length()<item.r:return true
	return false

func ceiling_fixture(p: Vector3,seed_value: int) -> void:
	frame=Transform3D(Basis.IDENTITY,p)
	box(Vector3(0,3.64,0),Vector3(.53,.09,1.65),DARK)
	var light_color=[Color("ebffec"),Color("e2faff"),Color("fff2cc")][floor_index]
	for x in [-.15,.15]:box(Vector3(x,3.582,0),Vector3(.08,.025,1.38),light_color,-1,true)
	world.ceiling_lamps.append(Vector3(p.x,3.45,p.z))
	for z in [-.55,.55]:box(Vector3(0,3.56,z),Vector3(.48,.04,.04),STEEL)
	if floor_index==2 and seed_value%2==0:
		for x in [-.7,-.45]:box(Vector3(x,3.26,0),Vector3(.12,.12,map.TILE),Color("6b5b42"),5)
	stamp("ceiling_light")

func build_light_switch() -> void:
	var landmark: Vector2i = [Vector2i(17, 34), Vector2i(3, 3), Vector2i(3, 10)][clampi(floor_index, 0, 2)]
	var cells: Array = layout_cells.keys()
	cells.sort_custom(func(a: Vector2i, b: Vector2i):
		return a.distance_squared_to(landmark) < b.distance_squared_to(landmark)
	)
	var chosen_pos := Vector3.ZERO
	var chosen_yaw := 0.0
	var found := false
	for strict in [true, false]:
		for cell in cells:
			var p := Vector3(cell.x * map.TILE, 0, cell.y * map.TILE)
			for d in map.DIRS:
				if layout_cells.has(cell + d) or map.vent_cells[floor_index].has(cell + d): continue
				var demolished: bool = not world.layout_grids.is_empty() and map.grids[floor_index].has(cell + d)
				if demolished: continue
				var wall: Vector3 = p + Vector3(d.x, 0, d.y) * (map.TILE * 0.5 - 0.018)
				if strict and wall_protected(wall): continue
				chosen_pos = wall - Vector3(d.x, 0, d.y) * 0.015 + Vector3(0, 1.32, 0)
				chosen_yaw = atan2(float(d.x), float(d.y))
				found = true
				break
			if found: break
		if found: break
	if not found: return
	var root := Node3D.new()
	root.name = "LightSwitch_F%d" % floor_index
	root.position = chosen_pos
	root.rotation.y = chosen_yaw
	world.add_child(root)
	var base_mat := StandardMaterial3D.new()
	base_mat.albedo_color = Color("d8dad2")
	base_mat.roughness = 0.55
	var rocker_mat := StandardMaterial3D.new()
	rocker_mat.albedo_color = Color("e8eae2")
	rocker_mat.roughness = 0.45
	var dot_mat := StandardMaterial3D.new()
	dot_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dot_mat.albedo_color = Color("d88238")
	var base := MeshInstance3D.new()
	var base_mesh := BoxMesh.new()
	base_mesh.size = Vector3(0.14, 0.14, 0.014)
	base.mesh = base_mesh
	base.material_override = base_mat
	base.position = Vector3(0, 0, -0.007)
	root.add_child(base)
	var rocker := MeshInstance3D.new()
	rocker.name = "Rocker"
	var rocker_mesh := BoxMesh.new()
	rocker_mesh.size = Vector3(0.095, 0.095, 0.010)
	rocker.mesh = rocker_mesh
	rocker.material_override = rocker_mat
	rocker.position = Vector3(0, 0, -0.016)
	root.add_child(rocker)
	var dot := MeshInstance3D.new()
	dot.name = "Dot"
	var dot_mesh := BoxMesh.new()
	dot_mesh.size = Vector3(0.020, 0.020, 0.008)
	dot.mesh = dot_mesh
	dot.material_override = dot_mat
	dot.position = Vector3(0, 0, -0.006)
	rocker.add_child(dot)
	var body := StaticBody3D.new()
	body.set_meta("feature_id", "switch_%d" % floor_index)
	root.add_child(body)
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(0.18, 0.18, 0.06)
	col.shape = shape
	col.position = Vector3(0, 0, -0.02)
	body.add_child(col)
	world.switch_nodes[floor_index] = {"root": root, "rocker": rocker, "dot_mat": dot_mat}
	world.update_switch_visual(floor_index)
	world.interactables.append({"kind": "light_switch", "id": "switch_%d" % floor_index, "pos": root.position})
	stamp("light_switch")
