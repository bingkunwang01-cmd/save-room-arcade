extends RefCounted
var world
var floor_index=0
var carpet_tiles=0
var paintings: Array=[]
var materials: Array=[]
func _init(w,f: int) -> void:world=w;floor_index=f
func material(tile: int) -> ShaderMaterial:
	var m=world.make_surface(Vector2((tile%2)*.5,(tile/2)/3.0),Color.WHITE,3)
	m.set_shader_parameter("atlas",load("res://assets/party_decor_atlas_v015.png"));m.set_shader_parameter("has_atlas",true);m.set_shader_parameter("tile_extent",Vector2(.5,1.0/3));materials.append(m);return m
func build() -> void:
	if not world.party_theme:return
	var grid: Dictionary=world.map.grids[floor_index];var selected: Dictionary={}
	for cell in grid:
		var c=Vector3i(cell.x,floor_index,cell.y)
		if world.map.stair_at(c)!=null:continue
		selected[cell]=true
	var st=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for cell in selected:
		var p=world.map.world(Vector3i(cell.x,floor_index,cell.y))+Vector3.UP*.009;var half=world.map.TILE*.5
		var left=half if selected.has(cell+Vector2i.LEFT) else half-.12;var right=half if selected.has(cell+Vector2i.RIGHT) else half-.12
		var front=half if selected.has(cell+Vector2i.UP) else half-.12;var back=half if selected.has(cell+Vector2i.DOWN) else half-.12
		world.quad(st,p+Vector3(-left,0,-front),p+Vector3(-left,0,back),p+Vector3(right,0,back),p+Vector3(right,0,-front));carpet_tiles+=1
	st.generate_normals();var mesh=st.commit()
	if mesh!=null:
		var carpet=MeshInstance3D.new();carpet.name="PartyCarpets";carpet.mesh=mesh;carpet.material_override=material(5);world.add_child(carpet)
	var candidates: Array=[]
	for cell in grid:
		if cell.y<1 or world.map.vent_cells[floor_index].has(cell):continue
		var p=world.map.world(Vector3i(cell.x,floor_index,cell.y));var protected=false
		for stair in world.map.stairs:
			for c in [stair.a,stair.b]:
				if c.y==floor_index and p.distance_to(world.map.world(c))<5:protected=true
		for cabinet in world.map.cabinets:
			if cabinet.floor==floor_index and p.distance_to(cabinet.pos)<3:protected=true
		if protected:continue
		for d in world.map.DIRS:
			if grid.has(cell+d) or world.map.vent_cells[floor_index].has(cell+d):continue
			candidates.append({"pos":p+Vector3(d.x,0,d.y)*(world.map.TILE*.5-.12),"direction":d})
	var origin=world.map.world(world.map.entry) if floor_index==0 else world.map.world(Vector3i(17,floor_index,17))
	candidates.sort_custom(func(a,b):return a.pos.distance_squared_to(origin)<b.pos.distance_squared_to(origin))
	for candidate in candidates:
		if paintings.size()>=5:break
		if paintings.any(func(existing):return existing.position.distance_to(candidate.pos)<4):continue
		var root=Node3D.new();root.name="PartyPainting_%d"%paintings.size();world.add_child(root);root.position=candidate.pos+Vector3.UP*2.05;root.rotation.y=atan2(float(-candidate.direction.x),float(-candidate.direction.y))
		world.local_box(root,Vector3.ZERO,Vector3(1.35,1.45,.07),world.prop_materials[2])
		for x in [-.64,.64]:world.local_box(root,Vector3(x,0,.045),Vector3(.065,1.45,.055),world.prop_materials[0])
		for y in [-.69,.69]:world.local_box(root,Vector3(0,y,.045),Vector3(1.35,.065,.055),world.prop_materials[0])
		var picture=MeshInstance3D.new();var quad=QuadMesh.new();quad.size=Vector2(1.22,1.32);picture.mesh=quad;picture.material_override=material(paintings.size());picture.position.z=.043;root.add_child(picture);paintings.append(root)
	world.party_materials=materials
