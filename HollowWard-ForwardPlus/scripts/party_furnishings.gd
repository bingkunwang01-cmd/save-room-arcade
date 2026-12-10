extends Node3D
## Decorative props only: furniture leaves navigation lanes clear; balloons never collide or target players.
var world
var game
var floor_index=0
var placement_grid: Dictionary
var tables: Array=[]
var cakes: Array=[]
var music_boxes: Array=[]
var balloons: Array=[]
var materials: Array=[]
var reserved: Array=[]
var protected: Array=[]
var cloth: ShaderMaterial
var cake_side: ShaderMaterial
var walnut: ShaderMaterial
var brass: ShaderMaterial
var cream: ShaderMaterial
var cherry: ShaderMaterial
var dark: ShaderMaterial
var wax: ShaderMaterial
var glow: StandardMaterial3D
func _init(w,f: int) -> void:world=w;game=w.survival.game;floor_index=f
func solid(color: Color) -> ShaderMaterial:
	var mat=world.make_surface(Vector2.ZERO,color,3);mat.set_shader_parameter("has_atlas",false);materials.append(mat);return mat
func tile(index: int) -> ShaderMaterial:
	var mat=world.make_surface(Vector2((index%2)*.5,(index/2)*.5),Color.WHITE,3);mat.set_shader_parameter("atlas",load("res://assets/party_props_materials_v016.png"));mat.set_shader_parameter("has_atlas",true);materials.append(mat);return mat
func mesh(parent: Node3D,shape: Mesh,p: Vector3,mat: Material) -> MeshInstance3D:
	var node=MeshInstance3D.new();node.mesh=shape;node.position=p;node.material_override=mat;parent.add_child(node);return node
func cylinder(parent: Node3D,p: Vector3,radius: float,height: float,mat: Material,top: float=-1) -> MeshInstance3D:
	var shape=CylinderMesh.new();shape.top_radius=radius if top<0 else top;shape.bottom_radius=radius;shape.height=height;shape.radial_segments=12;return mesh(parent,shape,p,mat)
func ball(radius: float) -> SphereMesh:
	var shape=SphereMesh.new();shape.radius=radius;shape.height=radius*2;shape.radial_segments=12;shape.rings=6;return shape
func instances(parent: Node3D,shape: Mesh,poses: Array,mat: Material) -> MultiMeshInstance3D:
	var node=MultiMeshInstance3D.new();var mm=MultiMesh.new();mm.transform_format=MultiMesh.TRANSFORM_3D;mm.mesh=shape;mm.instance_count=poses.size()
	for i in range(poses.size()):mm.set_instance_transform(i,poses[i])
	node.multimesh=mm;node.material_override=mat;parent.add_child(node);return node
func build() -> void:
	name="PartyFurnishings"
	if not world.party_theme:return
	placement_grid=world.layout_grids[floor_index] if not world.layout_grids.is_empty() else game.map.grids[floor_index]
	cloth=tile(0);cake_side=tile(1);walnut=tile(2);brass=tile(3);cream=solid(Color("d1bd94"));cherry=solid(Color("5d1221"));dark=solid(Color("241820"));wax=solid(Color("c8a75c"))
	glow=StandardMaterial3D.new();glow.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED;glow.albedo_color=Color("ffd17b");glow.emission_enabled=true;glow.emission=Color("d66d36")
	for bounds in world.interior_obstacles:reserved.append(bounds)
	for item in game.map.cabinets:
		if item.floor==floor_index:protected.append({"p":item.pos,"r":3});protected.append({"p":item.front,"r":2.6})
	for stair in game.map.stairs:
		for c in [stair.a,stair.b]:
			if c.y==floor_index:protected.append({"p":game.map.world(c),"r":5})
	for door in game.map.room_doors:
		if door.a.y==floor_index:protected.append({"p":door.pos,"r":3.2})
	for item in game.map.barriers:
		if item.cell.y==floor_index:protected.append({"p":game.map.world(item.cell),"r":3.5})
	for item in game.map.vaults:
		if item.floor==floor_index:protected.append({"p":item.pos,"r":3.5})
	for cell in game.map.vent_cells[floor_index]:protected.append({"p":game.map.world(Vector3i(cell.x,floor_index,cell.y)),"r":2.5})
	if floor_index==0:protected.append({"p":game.map.world(game.map.entry),"r":4.5})
	var candidates: Array=[]
	for room in game.map.rooms[floor_index]:
		for dx in range(-room.half.x,room.half.x):
			for dz in range(-room.half.y,room.half.y):candidates.append({"p":Vector3((room.cell.x+dx+.5)*game.map.TILE,0,(room.cell.y+dz+.5)*game.map.TILE),"yaw":0.0})
	for cell in placement_grid:
		var p=game.map.world(Vector3i(cell.x,floor_index,cell.y))
		for d in game.map.DIRS:
			if placement_grid.has(cell+d) or game.map.vent_cells[floor_index].has(cell+d):continue
			candidates.append({"p":p+Vector3(d.x,0,d.y)*(game.map.TILE*.5-.48),"yaw":atan2(float(d.x),float(d.y))})
	var origin=game.map.world(game.map.entry) if floor_index==0 else game.map.world(Vector3i(17,floor_index,17))
	candidates.sort_custom(func(a,b):return a.p.distance_squared_to(origin)<b.p.distance_squared_to(origin))
	for candidate in candidates:
		if tables.size()>=6:break
		if tables.any(func(t):return t.position.distance_to(candidate.p)<9):continue
		if free_table(candidate.p,candidate.yaw):make_table(candidate.p,candidate.yaw)
	build_balloons(origin)
	world.party_materials.append_array(materials)
func free_table(p: Vector3,yaw: float) -> bool:
	var size=Vector3(.8,1.8,1.7) if absf(sin(yaw))>.5 else Vector3(1.7,1.8,.8);var bounds=AABB(p-Vector3(size.x*.5,0,size.z*.5),size)
	for existing in reserved:
		if bounds.grow(.2).intersects(existing):return false
	for item in protected:
		var nearest=Vector3(clampf(item.p.x,bounds.position.x,bounds.end.x),0,clampf(item.p.z,bounds.position.z,bounds.end.z))
		if nearest.distance_to(item.p)<item.r:return false
	# The largest ordinary monster radius is .78; leave .9 metres around all route segments.
	var expanded=bounds.grow(.9)
	for cell in placement_grid:
		var start=game.map.world(Vector3i(cell.x,floor_index,cell.y))
		if start.x>expanded.position.x and start.x<expanded.end.x and start.z>expanded.position.z and start.z<expanded.end.z:return false
		for d in [Vector2i.RIGHT,Vector2i.DOWN]:
			if not placement_grid.has(cell+d):continue
			var end=start+Vector3(d.x,0,d.y)*game.map.TILE
			if d.x!=0 and start.z>expanded.position.z and start.z<expanded.end.z and end.x>expanded.position.x and start.x<expanded.end.x:return false
			if d.y!=0 and start.x>expanded.position.x and start.x<expanded.end.x and end.z>expanded.position.z and start.z<expanded.end.z:return false
	reserved.append(bounds);world.interior_obstacles.append(bounds);world.interior_placements.append({"kind":"party_table","pos":p,"bounds":bounds,"yaw":yaw});return true
func make_table(p: Vector3,yaw: float) -> void:
	var table=Node3D.new();table.name="PartyTable_%d"%tables.size();table.position=p;table.rotation.y=yaw;add_child(table);tables.append(table)
	var body=StaticBody3D.new();body.name="PartyTableCollision";table.add_child(body);var collision=CollisionShape3D.new();var shape=BoxShape3D.new();shape.size=Vector3(1.7,1.05,.8);collision.shape=shape;collision.position.y=.525;body.add_child(collision)
	var leg=BoxMesh.new();leg.size=Vector3(.07,.94,.07);var legs: Array=[]
	for x in [-.7,.7]:
		for z in [-.29,.29]:legs.append(Transform3D(Basis.IDENTITY,Vector3(x,.47,z)))
	instances(table,leg,legs,walnut);world.local_box(table,Vector3(0,.98,0),Vector3(1.7,.12,.8),walnut)
	var st=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	world.quad(st,Vector3(-.9,1.052,-.45),Vector3(-.9,1.052,.45),Vector3(.9,1.052,.45),Vector3(.9,1.052,-.45))
	for side in [-1,1]:
		for i in range(8):
			var left=-.9+i*.225;var right=left+.225;var bottom=.7+(.035 if i%2==0 else -.035)
			world.quad(st,Vector3(left,1.052,side*.45),Vector3(right,1.052,side*.45),Vector3(right,bottom,side*.46),Vector3(left,bottom,side*.46))
	for x in [-1,1]:world.quad(st,Vector3(x*.9,1.052,-.45),Vector3(x*.9,1.052,.45),Vector3(x*.89,.73,.45),Vector3(x*.89,.73,-.45))
	st.generate_normals();mesh(table,st.commit(),Vector3.ZERO,cloth)
	make_cake(table,Vector3(-.42,1.067,0))
	if tables.size()<=2:make_music_box(table,Vector3(.5,1.07,.02))
	else:
		for x in [.27,.65]:
			cylinder(table,Vector3(x,1.09,.05),.14,.025,cream);cylinder(table,Vector3(x,1.18,.05),.065,.16,cherry)
func make_cake(parent: Node3D,p: Vector3) -> void:
	var cake=Node3D.new();cake.name="BirthdayCake";cake.position=p;parent.add_child(cake);cakes.append(cake)
	cylinder(cake,Vector3(0,.015,0),.4,.03,brass);cylinder(cake,Vector3(0,.18,0),.3,.3,cake_side);cylinder(cake,Vector3(0,.347,0),.308,.055,cream)
	cylinder(cake,Vector3(0,.43,0),.21,.14,cake_side);cylinder(cake,Vector3(0,.514,0),.22,.04,cream)
	var frosting: Array=[]
	for i in range(16):
		var a=i*TAU/16;frosting.append(Transform3D(Basis.IDENTITY,Vector3(cos(a)*.28,.365,sin(a)*.28)))
	instances(cake,ball(.045),frosting,cream)
	var candles: Array=[];var flames: Array=[];var cherries: Array=[]
	for i in range(5):
		var a=i*TAU/5;var c=Vector3(cos(a)*.13,.605,sin(a)*.13);candles.append(Transform3D(Basis.IDENTITY,c));flames.append(Transform3D(Basis.IDENTITY.scaled(Vector3(.65,1.4,.65)),c+Vector3.UP*.105));cherries.append(Transform3D(Basis.IDENTITY,Vector3(cos(a)*.24,.388,sin(a)*.24)))
	var stick=CylinderMesh.new();stick.top_radius=.014;stick.bottom_radius=.014;stick.height=.15;stick.radial_segments=6
	instances(cake,stick,candles,wax);instances(cake,ball(.023),flames,glow);instances(cake,ball(.032),cherries,cherry)
func make_music_box(parent: Node3D,p: Vector3) -> void:
	var box=Node3D.new();box.name="MechanicalMusicBox";box.position=p;parent.add_child(box)
	world.local_box(box,Vector3(0,.11,0),Vector3(.46,.22,.36),walnut);world.local_box(box,Vector3(0,.227,0),Vector3(.425,.025,.325),cherry)
	for z in [-.18,.18]:world.local_box(box,Vector3(0,.19,z),Vector3(.47,.025,.025),brass)
	var lid=Node3D.new();lid.position=Vector3(0,.23,.18);lid.rotation.x=1.15;box.add_child(lid)
	world.local_box(lid,Vector3(0,0,-.18),Vector3(.47,.045,.37),walnut);world.local_box(lid,Vector3(0,-.025,-.18),Vector3(.38,.01,.28),brass)
	var rotor=Node3D.new();rotor.position=Vector3(0,.276,-.055);box.add_child(rotor);var drum=cylinder(rotor,Vector3.ZERO,.05,.26,brass);drum.rotation.z=PI*.5
	var teeth: Array=[]
	for i in range(14):teeth.append(Transform3D(Basis.IDENTITY.scaled(Vector3(1,1,.7+i*.045)),Vector3(-.13+i*.02,.26,.06)))
	var tooth=BoxMesh.new();tooth.size=Vector3(.011,.014,.10);instances(box,tooth,teeth,brass)
	var dancer=Node3D.new();dancer.position=Vector3(.1,.24,.045);box.add_child(dancer)
	cylinder(dancer,Vector3(0,.05,0),.012,.10,brass);cylinder(dancer,Vector3(0,.115,0),.061,.075,cream,.015);cylinder(dancer,Vector3(0,.17,0),.018,.05,brass);mesh(dancer,ball(.027),Vector3(0,.22,0),cream)
	world.local_box(dancer,Vector3(0,.18,0),Vector3(.115,.012,.015),brass)
	var audio=AudioStreamPlayer3D.new();audio.name="MusicBoxChimes";audio.position=Vector3(0,.25,0);audio.unit_size=3;audio.max_distance=18;audio.volume_db=-12;box.add_child(audio)
	var stream=load("res://assets/party_musicbox_v016.wav");stream.loop_mode=AudioStreamWAV.LOOP_FORWARD;stream.loop_end=int(stream.get_length()*stream.mix_rate);audio.stream=stream
	if game.audio_enabled:audio.play(fmod(game.elapsed,stream.get_length()))
	music_boxes.append({"node":box,"rotor":rotor,"dancer":dancer,"audio":audio})
func build_balloons(origin: Vector3) -> void:
	var cells: Array=game.map.grids[floor_index].keys();cells.sort_custom(func(a,b):return game.map.world(Vector3i(a.x,floor_index,a.y)).distance_squared_to(origin)<game.map.world(Vector3i(b.x,floor_index,b.y)).distance_squared_to(origin))
	var colors=[solid(Color("741e3b")),solid(Color("59396b")),solid(Color("b19248")),solid(Color("2f5f62"))];var string_mat=solid(Color("9b967f"))
	for cell in cells:
		if balloons.size()>=8:break
		var a=Vector3i(cell.x,floor_index,cell.y);var p=game.map.world(a)
		if game.map.stair_at(a)!=null or not balloon_clear(p) or balloons.any(func(b):return b.origin.distance_to(p)<9):continue
		var next=null
		for d in game.map.DIRS:
			var b=Vector3i(cell.x+d.x,floor_index,cell.y+d.y)
			if not game.map.grids[floor_index].has(cell+d) or game.map.stair_at(b)!=null or game.map.partition_between(a,b) or game.map.door_between(a,b)!=null:continue
			if not game.map.graph.are_points_connected(game.map.id(a),game.map.id(b)) or game.map.graph.is_point_disabled(game.map.id(b)):continue
			if not balloon_clear(game.map.world(b)):continue
			next=b;break
		if next==null:continue
		var balloon=Node3D.new();balloon.name="WanderingBalloon_%d"%balloons.size();add_child(balloon);var shape=ball(.27);var skin=mesh(balloon,shape,Vector3.ZERO,colors[balloons.size()%4]);skin.scale=Vector3(.88,1.35,.88)
		cylinder(balloon,Vector3(0,-.38,0),.035,.075,colors[balloons.size()%4],.005)
		var ribbon=SurfaceTool.new();ribbon.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in range(8):
			var p0=Vector3(sin(i*.65)*.035,-.42-i*.1,0);var p1=Vector3(sin((i+1)*.65)*.035,-.52-i*.1,0)
			world.quad(ribbon,p0+Vector3.LEFT*.004,p0+Vector3.RIGHT*.004,p1+Vector3.RIGHT*.004,p1+Vector3.LEFT*.004)
		ribbon.generate_normals();mesh(balloon,ribbon.commit(),Vector3.ZERO,string_mat)
		balloons.append({"node":balloon,"origin":p,"target":game.map.world(next),"phase":float(balloons.size())*1.23+floor_index*.7})
	update(game,0)
func balloon_clear(p: Vector3) -> bool:
	for item in protected:
		if p.distance_to(item.p)<item.r+1:return false
	return true
func music_distance() -> float:
	var nearest=INF
	for box in music_boxes:nearest=minf(nearest,game.player.position.distance_to(box.node.global_position))
	return nearest
func update(g,dt: float) -> void:
	if not world.party_theme:return
	var playing=g.state=="play"
	for box in music_boxes:
		box.audio.stream_paused=not playing;box.audio.volume_db=linear_to_db(maxf(.0001,g.music_volume*.26))
		if playing:box.rotor.rotation.x=g.elapsed*1.4;box.dancer.rotation.y=g.elapsed*.8
	if not playing:return
	for item in balloons:
		var t=g.elapsed;var phase: float=item.phase;item.node.position=item.origin.lerp(item.target,(sin(t*.19+phase)+1)*.5)+Vector3.UP*(2.65+sin(t*.85+phase)*.12);item.node.rotation.z=sin(t*.67+phase)*.07
func _exit_tree() -> void:
	for box in music_boxes:
		if is_instance_valid(box.audio):box.audio.stop();box.audio.stream=null
