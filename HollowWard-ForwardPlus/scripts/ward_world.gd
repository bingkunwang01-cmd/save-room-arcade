extends Node3D
var map
var book_nodes: Dictionary = {}
var doors: Array = []
var wall_material: ShaderMaterial
var floor_material: ShaderMaterial
var ceiling_material: ShaderMaterial
var door_material: ShaderMaterial
var prop_materials: Array = []
var survival
var interactables: Array=[]
var feature_nodes: Dictionary={}
var current_theme=""
var wood_material: ShaderMaterial
var locker_material: ShaderMaterial
var duct_material: ShaderMaterial
var interior_materials: Array=[]
var interior_obstacles: Array=[]
var interior_placements: Array=[]
var interior_stats: Dictionary={}
var brightness_value: float=1.12
var signal_material: ShaderMaterial
var entrance_materials: Array=[]
var room_door_nodes: Dictionary={}
var theme_index: int=0
var alarm_amount: float=0.0
var vault_nodes: Dictionary={}
var layout_grids: Array=[]
var pickups
var stairs_model
var party_theme=false
var party_decor
var party_materials: Array=[]
var party_furnishings
var ceiling_lamps: Array=[]
var occ_texture: ImageTexture
var lamp_time := 0.0
var rt_enabled := true
var headlamp_on := true
var floor_lights_on: Array = [false, false, false]
var switch_nodes: Dictionary = {}
var world_env: WorldEnvironment
var lamp_pool: Array = []
var is_mobile: bool = OS.has_feature("mobile")
var terminal_mat: ShaderMaterial
var terminal_viewport: SubViewport
var terminal_body_label: Label
var terminal_bar_fill: ColorRect
var terminal_pct_label: Label
var terminal_scroll_t := 0.0
var terminal_line_idx := 0
const OCC_SUB := 8
const TERMINAL_LINES := [
	"[02:14:01] MOUNT /dev/ward_fs0 (ro, journal)",
	"[02:14:02] SCANNING SECTOR 0x01A0..0x0F40 ...",
	"  -> ward_admissions.dat   [OK] 14.2 MB",
	"  -> patient_records.idx   [OK]  8.7 MB",
	"[02:14:03] VERIFY CHECKSUM: sha256=9f4c..21a8",
	"  -> surgery_wing_log.bin  [WARN] 2 sectors",
	"  -> isolation_manifest    [OK] 11.4 MB",
	"  -> cctv_buffer_f1.raw    [OK] 32.0 MB",
	"[02:14:05] AUDIT: 150 ARCHIVE VOLUMES INDEXED",
	"  -> door_interlock_ctrl   [ACTIVE]",
	"  -> backup_power_bus      [STANDBY]",
	"[02:14:06] MEM_TEST 0x7FFE0000 .. PASS",
	"[02:14:07] DAEMON: ward_monitor.service OK",
	"  -> vent_sensor_array     [ANOMALY]",
	"  -> nurse_call_bus        [SILENT]",
	"[02:14:09] RE-INDEXING BLOCKS 4096..8192",
	"  -> pharmacy_vault.db     [LOCKED]",
	"  -> emergency_exit_seal   [ENGAGED]",
	"[02:14:11] SYNC COMPLETE · WAITING INPUT_"
]

func _init(data) -> void:
	map = data

func _ready() -> void:
	pickups=preload("res://scripts/ward_pickups.gd").new(self);stairs_model=preload("res://scripts/ward_stairs.gd").new(self)
	wall_material = make_surface(Vector2(0,0),Color(0.51,0.58,0.50),0)
	floor_material = make_surface(Vector2(0.5,0),Color(0.34,0.38,0.35),1)
	ceiling_material = make_surface(Vector2(0,0.5),Color(0.24,0.28,0.27),2)
	door_material = make_surface(Vector2(0.5,0.5),Color(0.28,0.35,0.28),3)
	wood_material=make_surface(Vector2(0,0),Color("705039"),3)
	locker_material=make_surface(Vector2(0.5,0),Color("526354"),3)
	duct_material=make_surface(Vector2(0,0.5),Color("43484b"),3)
	if ResourceLoader.exists("res://assets/interaction_textures.png"):
		for material in [wood_material,locker_material,duct_material]:material.set_shader_parameter("atlas",load("res://assets/interaction_textures.png"));material.set_shader_parameter("has_atlas",true)
	for c in [Color("52635e"),Color("a3a99b"),Color("323a39"),Color("47201d")]:
		var m := StandardMaterial3D.new()
		m.albedo_color = c
		m.roughness = 1.0
		prop_materials.append(m)
	world_env = WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color("070c0c")
	e.tonemap_mode = Environment.TONE_MAPPER_ACES
	e.tonemap_exposure = brightness_value
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("5e746c")
	e.ambient_light_energy = 0.18
	e.fog_enabled = true
	e.fog_light_color = Color("070d0d")
	e.fog_density = 0.030
	e.sdfgi_enabled = rt_enabled and not is_mobile
	e.sdfgi_use_occlusion = true
	e.sdfgi_bounce_feedback = 0.55
	e.sdfgi_cascades = 4
	e.sdfgi_min_cell_size = 0.25
	e.sdfgi_energy = 1.1
	e.sdfgi_normal_bias = 1.1
	e.sdfgi_probe_bias = 1.1
	e.ssao_enabled = rt_enabled and not is_mobile
	e.ssao_radius = 0.8
	e.ssao_intensity = 1.6
	e.glow_enabled = not is_mobile
	e.glow_intensity = 0.35
	e.glow_bloom = 0.15
	e.glow_hdr_threshold = 1.05
	world_env.environment=e; add_child(world_env)
	for i in range(8):
		var omni := OmniLight3D.new()
		omni.omni_range = 12.0
		omni.omni_attenuation = 1.5
		omni.visible = false
		omni.shadow_enabled = (i < 4 and rt_enabled and not is_mobile)
		omni.shadow_bias = 0.04
		omni.shadow_normal_bias = 1.4
		omni.shadow_blur = 1.8
		add_child(omni)
		lamp_pool.append(omni)

func make_surface(offset: Vector2, color: Color, kind: int) -> ShaderMaterial:
	var shader := Shader.new()
	shader.code = """shader_type spatial;
render_mode cull_disabled;
uniform sampler2D atlas : source_color, filter_nearest_mipmap_anisotropic, repeat_disable;
uniform bool has_atlas = false;
uniform vec2 tile_offset;
uniform vec4 base_color : source_color;
uniform float surface_kind;
uniform float brightness = 1.0;
uniform float alarm_amount = 0.0;
uniform vec2 tile_extent = vec2(0.5,0.5);
void fragment(){
 vec2 uv = fract(UV);
 if(surface_kind<0.5) uv.y=1.0-uv.y;
 vec3 c = base_color.rgb;
 if(has_atlas) c = texture(atlas, tile_offset + (uv*0.988+0.006)*tile_extent).rgb;
 else {
  vec2 p=floor(UV*64.0);
  float n=fract(sin(dot(p,vec2(12.9898,78.233)))*43758.5453);
  c *= 0.78+n*0.32;
  if(surface_kind<0.5){
   c *= mix(0.72,1.1,step(0.42,uv.y));
   float line=step(0.965,fract(UV.x*4.0))+step(0.965,fract(UV.y*4.0));
   c*=1.0-clamp(line,0.0,1.0)*0.18;
  } else { c *= 0.72 + 0.26*step(0.025,uv.x)*step(0.025,uv.y); }
 }
 c=mix(c,c*vec3(1.45,0.18,0.12)+vec3(0.04,0.0,0.0),alarm_amount);
 ALBEDO=c;
 ROUGHNESS=0.90;
 METALLIC=0.0;
 SPECULAR=0.14;
}"""
	var m := ShaderMaterial.new();m.shader=shader
	m.set_shader_parameter("tile_offset",offset)
	m.set_shader_parameter("base_color",color)
	m.set_shader_parameter("surface_kind",float(kind))
	if ResourceLoader.exists("res://assets/textures.png"):
		m.set_shader_parameter("atlas",load("res://assets/textures.png"))
		m.set_shader_parameter("has_atlas",true)
	return m

func set_brightness(value: float) -> void:
	brightness_value=value
	if world_env and world_env.environment:
		world_env.environment.tonemap_exposure = value
	if pickups:pickups.set_light(value,alarm_amount)
	if stairs_model:stairs_model.set_light(value,alarm_amount)
	for m in [wall_material,floor_material,ceiling_material,door_material,wood_material,locker_material,duct_material]+interior_materials+entrance_materials+party_materials:m.set_shader_parameter("brightness",value)

func set_alarm(value: float) -> void:
	alarm_amount=value
	if pickups:pickups.set_light(brightness_value,value)
	if stairs_model:stairs_model.set_light(brightness_value,value)
	for m in [wall_material,floor_material,ceiling_material,door_material,wood_material,locker_material,duct_material]+interior_materials+entrance_materials+party_materials:
		if m:m.set_shader_parameter("alarm_amount",value)
	for child in get_children():
		if child is WorldEnvironment:
			child.environment.fog_light_color=[Color("070d0d"),Color("080f19"),Color("190d06")][theme_index].lerp(Color("210302"),value)
			child.environment.background_color=child.environment.fog_light_color

func quad(st: SurfaceTool,a: Vector3,b: Vector3,c: Vector3,d: Vector3) -> void:
	st.set_smooth_group(-1)
	for pair in [[a,Vector2(0,0)],[b,Vector2(1,0)],[c,Vector2(1,1)],[a,Vector2(0,0)],[c,Vector2(1,1)],[d,Vector2(0,1)]]:
		st.set_uv(pair[1]);st.add_vertex(pair[0])

func build_floor(f: int, collected: Array) -> void:
	party_materials=[];party_decor=null;party_furnishings=null
	stairs_model.clear()
	for child in get_children():
		if child is WorldEnvironment or child is SubViewport or child is OmniLight3D: continue
		remove_child(child);child.queue_free()
	book_nodes.clear();doors.clear();interactables.clear();feature_nodes.clear();interior_materials.clear();interior_obstacles.clear();interior_placements.clear();interior_stats.clear();entrance_materials.clear();room_door_nodes.clear();ceiling_lamps.clear();switch_nodes.clear();set_floor_theme(f)
	vault_nodes.clear()
	var wall := SurfaceTool.new();wall.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ground := SurfaceTool.new();ground.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ceiling := SurfaceTool.new();ceiling.begin(Mesh.PRIMITIVE_TRIANGLES)
	var duct_floor := SurfaceTool.new();duct_floor.begin(Mesh.PRIMITIVE_TRIANGLES)
	var duct_ceiling := SurfaceTool.new();duct_ceiling.begin(Mesh.PRIMITIVE_TRIANGLES)
	var duct_wall := SurfaceTool.new();duct_wall.begin(Mesh.PRIMITIVE_TRIANGLES)
	var size: float = map.TILE
	var half: float = size*0.5
	var floor_cells: Dictionary=map.grids[f].duplicate()
	for cell in map.vent_cells[f]:floor_cells[cell]=true
	for cell in floor_cells:
		var p := Vector3(cell.x*size,0,cell.y*size)
		var is_duct: bool=map.vent_cells[f].has(cell)
		var height: float=0.98 if is_duct else 3.7
		quad(duct_floor if is_duct else ground,p+Vector3(-half,0,-half),p+Vector3(-half,0,half),p+Vector3(half,0,half),p+Vector3(half,0,-half))
		quad(duct_ceiling if is_duct else ceiling,p+Vector3(-half,height,-half),p+Vector3(half,height,-half),p+Vector3(half,height,half),p+Vector3(-half,height,half))
		for dir in map.DIRS:
			var mid := p+Vector3(dir.x*half,0,dir.y*half)
			var side := Vector3(-dir.y*half,0,dir.x*half)
			if floor_cells.has(cell+dir):
				var neighbor_duct: bool=map.vent_cells[f].has(cell+dir)
				if not is_duct and not neighbor_duct:
					var a=Vector3i(cell.x,f,cell.y);var b=Vector3i(cell.x+dir.x,f,cell.y+dir.y)
					if not map.partition_between(a,b) or map.id(a)>map.id(b):continue
				if map.duct_connected(cell,cell+dir,f):
					if not is_duct and neighbor_duct:quad(wall,mid-side+Vector3.UP*0.98,mid+side+Vector3.UP*0.98,mid+side+Vector3.UP*3.7,mid-side+Vector3.UP*3.7)
					continue
				if is_duct:mid-=Vector3(dir.x,0,dir.y)*0.015
			quad(duct_wall if is_duct else wall,mid-side,mid+side,mid+side+Vector3.UP*height,mid-side+Vector3.UP*height)
	var collision_meshes: Array=[]
	for pair in [[ground,floor_material,false],[ceiling,ceiling_material,true],[wall,wall_material,true],[duct_floor,duct_material,false],[duct_ceiling,duct_material,false],[duct_wall,duct_material,true]]:
		pair[0].generate_normals()
		var mesh: ArrayMesh = pair[0].commit()
		var instance := MeshInstance3D.new();instance.mesh=mesh;instance.material_override=pair[1];instance.gi_mode=GeometryInstance3D.GI_MODE_STATIC;add_child(instance)
		if pair[2]:collision_meshes.append(mesh)
	var body := StaticBody3D.new();add_child(body)
	# Solid floor avoids single-sided triangle seams and spawn penetration.
	var floor_shape := CollisionShape3D.new()
	var slab := BoxShape3D.new();slab.size=Vector3(map.W*size,0.5,map.W*size)
	floor_shape.shape=slab;floor_shape.position=Vector3((map.W-1)*size*0.5,-0.25,(map.W-1)*size*0.5);body.add_child(floor_shape)
	for mesh in collision_meshes:
		var wall_shape := CollisionShape3D.new();var triangles: ConcavePolygonShape3D=mesh.create_trimesh_shape();triangles.backface_collision=true;wall_shape.shape=triangles;body.add_child(wall_shape)
	for cell in map.vent_cells[f]:
		var shape := CollisionShape3D.new();var top := BoxShape3D.new();top.size=Vector3(size,0.16,size);shape.shape=top;shape.position=Vector3(cell.x*size,1.06,cell.y*size);body.add_child(shape)
	# Wayfinding remains sparse so landmarks stand out in the maze.
	for x in [3,18,33]:
		for z in [3,10,18,26,33]:
			if not map.grids[f].has(Vector2i(x,z)):continue
			var p := Vector3(x*size,0,z*size)
			if z==18:
				label("WARD %d  |  %s"%[f+1,["ADMISSIONS","SURGERY","ISOLATION"][f]],p+Vector3(0,2.7,-1.55),Color("9ba99a"),0.009)
	for book in map.books:
		if book.cell.y != f or collected.has(book.id):continue
		make_book(book)
	build_features(f)
	build_vault_obstacles(f)
	build_room_doors(f)
	preload("res://scripts/ward_interiors.gd").new(self,f).build()
	party_decor=preload("res://scripts/party_decor.gd").new(self,f);party_decor.build()
	party_furnishings=preload("res://scripts/party_furnishings.gd").new(self,f);add_child(party_furnishings);party_furnishings.build()
	set_brightness(brightness_value)
	apply_rt_uniforms()
	for link in map.stairs:
		var c: Vector3i = link.a if link.a.y == f else link.b
		if c.y != f:continue
		var up: bool = link.a.y==f
		stairs_model.build(c,up)
	if f==0:
		var e: Vector3 = map.world(map.entry)
		var lintel = box(e+Vector3(0,3.175,1.60),Vector3(map.TILE,1.05,.24),wall_material)
		lintel.name="EntranceLintel"
		lintel.create_trimesh_collision()
		for edge in [-1,1]:
			var jamb = box(e+Vector3(edge*1.675,1.325,1.60),Vector3(.25,2.65,.24),wall_material)
			jamb.create_trimesh_collision()
		box(e+Vector3(0,2.91,1.45),Vector3(1.13,.40,.05),prop_materials[0])
		var exit_sign=label("EXIT",e+Vector3(0,2.91,1.416),Color("a5d39d"),0.009)
		exit_sign.rotation.y=PI
		for side in [-1,1]:
			var pivot := Node3D.new();add_child(pivot);pivot.position=e+Vector3(side*1.55,0,1.60)
			var leaf := MeshInstance3D.new();leaf.mesh=BoxMesh.new();leaf.mesh.size=Vector3(1.53,2.65,0.10);leaf.position=Vector3(-side*0.765,1.325,0);leaf.material_override=door_material;pivot.add_child(leaf);doors.append(pivot)
			var solid := StaticBody3D.new();pivot.add_child(solid)
			var shape := CollisionShape3D.new();var box_shape := BoxShape3D.new();box_shape.size=Vector3(1.53,2.65,0.10);shape.shape=box_shape;shape.position=leaf.position;solid.add_child(shape)
			if ResourceLoader.exists("res://assets/entrance_doors.png"):
				var material=door_material.duplicate();material.set_shader_parameter("atlas",load("res://assets/entrance_doors.png"));material.set_shader_parameter("tile_offset",Vector2(0 if side==1 else .5,0));material.set_shader_parameter("tile_extent",Vector2(.5,1));entrance_materials.append(material)
				var front := MeshInstance3D.new();var quad_mesh := QuadMesh.new();quad_mesh.size=Vector2(1.53,2.65);front.mesh=quad_mesh;front.material_override=material;front.position=leaf.position+Vector3(0,0,-.056);front.rotation.y=PI;pivot.add_child(front)
			local_box(pivot,Vector3(-side*1.28,1.22,-.11),Vector3(.045,.43,.07),prop_materials[1])
	set_brightness(brightness_value)
	apply_rt_uniforms();set_alarm(alarm_amount)

func set_floor_theme(f: int) -> void:
	theme_index=f;current_theme=["ADMISSIONS","SURGERY","WAREHOUSE"][f]
	var path: String=["res://assets/textures.png","res://assets/textures_surgery.png","res://assets/textures_isolation.png"][f]
	if ResourceLoader.exists(path):
		for material in [wall_material,floor_material,ceiling_material,door_material]:material.set_shader_parameter("atlas",load(path));material.set_shader_parameter("has_atlas",true)
	for child in get_children():
		if child is WorldEnvironment:
			child.environment.fog_light_color=[Color("070d0d"),Color("080f19"),Color("190d06")][f]
			child.environment.background_color=child.environment.fog_light_color

func build_room_doors(f: int) -> void:
	for door in map.room_doors:
		if door.a.y!=f:continue
		var root := Node3D.new();root.name=door.id;root.position=door.pos;root.rotation.y=door.yaw;add_child(root)
		for x in [-1,1]:
			local_box(root,Vector3(x*1.33,1.325,0),Vector3(.94,2.65,.18),wall_material)
		local_box(root,Vector3(0,3.175,0),Vector3(map.TILE,1.05,.18),wall_material)
		var frame_body := StaticBody3D.new();root.add_child(frame_body)
		for x in [-1,1]:
			var collision := CollisionShape3D.new();var shape := BoxShape3D.new();shape.size=Vector3(.94,2.65,.18);collision.shape=shape;collision.position=Vector3(x*1.33,1.325,0);frame_body.add_child(collision)
		var upper := CollisionShape3D.new();var top_shape := BoxShape3D.new();top_shape.size=Vector3(map.TILE,1.05,.18);upper.shape=top_shape;upper.position.y=3.175;frame_body.add_child(upper)
		var pivot := Node3D.new();pivot.position.x=-.86;root.add_child(pivot)
		local_box(pivot,Vector3(.86,1.3,0),Vector3(1.7,2.6,.12),door_material)
		for side in [-1,1]:local_box(pivot,Vector3(1.47,1.15,side*.095),Vector3(.16,.04,.07),prop_materials[1])
		var body := StaticBody3D.new();body.set_meta("feature_id",door.id);pivot.add_child(body)
		var collision := CollisionShape3D.new();var shape := BoxShape3D.new();shape.size=Vector3(1.7,2.6,.14);collision.shape=shape;collision.position=Vector3(.86,1.3,0);body.add_child(collision)
		room_door_nodes[door.id]={"pivot":pivot,"body":body,"progress":0.0,"target":0.0}
		interactables.append({"kind":"door","id":door.id,"pos":door.pos+Vector3.UP*1.2})
		var sign=label(door.title,door.pos+Vector3.UP*2.98,Color("afc4c2"),.0036);sign.rotation.y=door.yaw

func build_vault_obstacles(f: int) -> void:
	for item in map.vaults:
		if item.floor!=f:continue
		var root := Node3D.new();root.name=item.id;root.position=item.pos;root.rotation.y=PI*.5 if item.axis.x!=0 else 0;add_child(root)
		if item.kind=="boxes":
			for x in [-1.13,0.0,1.13]:
				local_box(root,Vector3(x,item.height*.5,0),Vector3(1.11,item.height,item.depth),wood_material)
				for side in [-1,1]:local_box(root,Vector3(x+side*.46,item.height*.5,-item.depth*.51),Vector3(.065,item.height,.03),prop_materials[0])
		else:
			for x in [-1.55,1.55]:
				local_box(root,Vector3(x,item.height*.5,0),Vector3(.12,item.height,.15),prop_materials[2])
				local_box(root,Vector3(x,.06,0),Vector3(.42,.12,.85),prop_materials[2])
			for y in [.28,.68,1.0]:local_box(root,Vector3(0,item.height*y,0),Vector3(map.TILE*.94,.18,.16),wood_material)
		var body := StaticBody3D.new();body.collision_layer=4;body.collision_mask=0;body.set_meta("feature_id",item.id);root.add_child(body)
		var collision := CollisionShape3D.new();var shape := BoxShape3D.new();shape.size=Vector3(map.TILE*.96,item.height,item.depth);collision.shape=shape;collision.position.y=item.height*.5;body.add_child(collision)
		vault_nodes[item.id]=body;interactables.append({"kind":"vault","id":item.id,"pos":item.pos+Vector3.UP*item.height*.7})

func set_room_door(id_value: String,opened: bool,instant: bool=false) -> void:
	if not room_door_nodes.has(id_value):return
	var door=room_door_nodes[id_value];door.target=1.0 if opened else 0.0
	if instant:door.progress=door.target
	pose_room_door(door)

func pose_room_door(door: Dictionary) -> void:
	door.pivot.rotation.y=-door.progress*1.58
	door.body.collision_layer=0 if door.progress>=.86 else 1

func animate_room_doors(dt: float) -> void:
	for door in room_door_nodes.values():
		if not is_equal_approx(door.progress,door.target):door.progress=move_toward(door.progress,door.target,dt/.65);pose_room_door(door)

func room_door_ready(id_value: String) -> bool:
	return not room_door_nodes.has(id_value) or room_door_nodes[id_value].progress>=.86

func ecg_material() -> ShaderMaterial:
	if signal_material:return signal_material
	signal_material=ShaderMaterial.new();var shader := Shader.new()
	shader.code="shader_type spatial;render_mode unshaded;void fragment(){float p=fract(UV.x*1.6);float trace=0.52-0.30*exp(-pow((p-0.55)*28.0,2.0))+0.12*exp(-pow((p-0.42)*18.0,2.0));float line=1.0-smoothstep(0.01,0.027,abs(UV.y-trace));float grid=step(0.94,fract(UV.x*10.0))+step(0.94,fract(UV.y*7.0));float sweep=0.65+0.35*exp(-fract(UV.x-TIME*.3)*4.0);ALBEDO=(vec3(0.01,0.04,0.025)+vec3(0.10,0.65,0.30)*line+vec3(0.01,0.04,0.02)*grid)*sweep;}"
	signal_material.shader=shader;return signal_material

func ensure_terminal_viewport() -> void:
	if is_instance_valid(terminal_viewport): return
	terminal_viewport = SubViewport.new()
	terminal_viewport.size = Vector2i(512, 352)
	terminal_viewport.disable_3d = true
	terminal_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(terminal_viewport)
	var bg := ColorRect.new()
	bg.color = Color("04100a")
	bg.size = Vector2(512, 352)
	terminal_viewport.add_child(bg)
	var hdr_bg := ColorRect.new()
	hdr_bg.color = Color("0c2e1c")
	hdr_bg.position = Vector2(14, 12)
	hdr_bg.size = Vector2(484, 30)
	terminal_viewport.add_child(hdr_bg)
	var fnt: Font = load("res://assets/font.ttf") if ResourceLoader.exists("res://assets/font.ttf") else ThemeDB.fallback_font
	var hdr := Label.new()
	hdr.text = "HOLLOW WARD OS v2.4  //  DISK AUDIT"
	hdr.position = Vector2(22, 16)
	hdr.add_theme_font_override("font", fnt)
	hdr.add_theme_font_size_override("font_size", 16)
	hdr.add_theme_color_override("font_color", Color("8cffb8"))
	terminal_viewport.add_child(hdr)
	terminal_body_label = Label.new()
	terminal_body_label.position = Vector2(18, 52)
	terminal_body_label.size = Vector2(476, 240)
	terminal_body_label.add_theme_font_override("font", fnt)
	terminal_body_label.add_theme_font_size_override("font_size", 15)
	terminal_body_label.add_theme_color_override("font_color", Color("4ef08e"))
	terminal_viewport.add_child(terminal_body_label)
	var track := ColorRect.new()
	track.color = Color("0b2517")
	track.position = Vector2(18, 312)
	track.size = Vector2(396, 22)
	terminal_viewport.add_child(track)
	terminal_bar_fill = ColorRect.new()
	terminal_bar_fill.color = Color("3be07e")
	terminal_bar_fill.position = Vector2(21, 315)
	terminal_bar_fill.size = Vector2(120, 16)
	terminal_viewport.add_child(terminal_bar_fill)
	terminal_pct_label = Label.new()
	terminal_pct_label.position = Vector2(424, 311)
	terminal_pct_label.add_theme_font_override("font", fnt)
	terminal_pct_label.add_theme_font_size_override("font_size", 16)
	terminal_pct_label.add_theme_color_override("font_color", Color("8cffb8"))
	terminal_viewport.add_child(terminal_pct_label)
	update_terminal(0.0)

func update_terminal(dt: float) -> void:
	if not is_instance_valid(terminal_body_label): return
	var refresh := dt <= 0.0
	if dt > 0.0:
		terminal_scroll_t += dt
		if terminal_scroll_t >= 0.30:
			terminal_scroll_t = fmod(terminal_scroll_t, 0.30)
			terminal_line_idx = (terminal_line_idx + 1) % TERMINAL_LINES.size()
			refresh = true
	if not refresh: return
	var lines: Array = []
	for i in range(13):
		lines.append(TERMINAL_LINES[(terminal_line_idx + i) % TERMINAL_LINES.size()])
	terminal_body_label.text = "\n".join(lines)
	var pct: float = fposmod(lamp_time * 0.16, 1.0)
	if is_instance_valid(terminal_bar_fill):
		terminal_bar_fill.size.x = maxf(6.0, 390.0 * pct)
	if is_instance_valid(terminal_pct_label):
		terminal_pct_label.text = "%3d%%" % int(pct * 100.0)
	if is_instance_valid(terminal_viewport):
		terminal_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE

func terminal_material() -> ShaderMaterial:
	ensure_terminal_viewport()
	if terminal_mat:
		terminal_mat.set_shader_parameter("screen_tex", terminal_viewport.get_texture())
		return terminal_mat
	terminal_mat=ShaderMaterial.new();var shader := Shader.new()
	shader.code="""shader_type spatial;
render_mode unshaded, cull_disabled;
uniform sampler2D screen_tex : source_color, filter_linear, repeat_disable;
void fragment(){
 vec3 col = texture(screen_tex, UV).rgb;
 float scan = 0.92 + 0.08 * sin(UV.y * 260.0 + TIME * 5.0);
 vec2 vig = UV * (1.0 - UV);
 float edge = clamp(pow(vig.x * vig.y * 22.0, 0.20), 0.0, 1.0);
 ALBEDO = col * scan * edge;
}"""
	terminal_mat.shader=shader
	terminal_mat.set_shader_parameter("screen_tex", terminal_viewport.get_texture())
	return terminal_mat

func world_to_occ(wx: float, wz: float) -> Vector2i:
	var res: int = map.W * OCC_SUB
	var px: int = clampi(int(floor((wx / map.TILE + 0.5) * float(OCC_SUB))), 0, res - 1)
	var pz: int = clampi(int(floor((wz / map.TILE + 0.5) * float(OCC_SUB))), 0, res - 1)
	return Vector2i(px, pz)

func stamp_occ_rect(img: Image, min_x: float, min_z: float, max_x: float, max_z: float, set_r: float, set_g: float) -> void:
	var a := world_to_occ(min_x, min_z)
	var b := world_to_occ(max_x, max_z)
	var x0: int = mini(a.x, b.x)
	var x1: int = maxi(a.x, b.x)
	var z0: int = mini(a.y, b.y)
	var z1: int = maxi(a.y, b.y)
	for pz in range(z0, z1 + 1):
		for px in range(x0, x1 + 1):
			var cur := img.get_pixel(px, pz)
			var nr: float = cur.r if set_r < 0.0 else set_r
			var ng: float = maxf(cur.g, set_g) if set_g >= 0.0 else cur.g
			img.set_pixel(px, pz, Color(nr, ng, 0.0, 1.0))

func build_occ_texture(f: int) -> void:
	var res: int = map.W * OCC_SUB
	var img := Image.create_empty(res, res, false, Image.FORMAT_RG8)
	img.fill(Color(0.0, 0.0, 1.0, 1.0))
	for cell in map.grids[f]:
		if cell.x >= 0 and cell.x < map.W and cell.y >= 0 and cell.y < map.W:
			var bx: int = cell.x * OCC_SUB
			var bz: int = cell.y * OCC_SUB
			for dz in range(OCC_SUB):
				for dx in range(OCC_SUB):
					img.set_pixel(bx + dx, bz + dz, Color(1.0, 0.0, 0.0, 1.0))
	for cell in map.vent_cells[f]:
		if cell.x >= 0 and cell.x < map.W and cell.y >= 0 and cell.y < map.W:
			var bx: int = cell.x * OCC_SUB
			var bz: int = cell.y * OCC_SUB
			for dz in range(OCC_SUB):
				for dx in range(OCC_SUB):
					img.set_pixel(bx + dx, bz + dz, Color(1.0, 0.0, 0.0, 1.0))
	# Rasterize partition walls between adjacent floor cells.
	for cell in map.grids[f]:
		if cell.x < 0 or cell.x >= map.W or cell.y < 0 or cell.y >= map.W: continue
		var a_cell := Vector3i(cell.x, f, cell.y)
		for dir in [Vector2i(1, 0), Vector2i(0, 1)]:
			var nb: Vector2i = cell + dir
			if not map.grids[f].has(nb): continue
			var b_cell := Vector3i(nb.x, f, nb.y)
			if map.partition_between(a_cell, b_cell):
				var p: Vector3 = Vector3(cell.x * map.TILE, 0, cell.y * map.TILE) + Vector3(dir.x, 0, dir.y) * (map.TILE * 0.5)
				if dir.x != 0:
					stamp_occ_rect(img, p.x - 0.12, p.z - map.TILE * 0.48, p.x + 0.12, p.z + map.TILE * 0.48, 0.0, -1.0)
				else:
					stamp_occ_rect(img, p.x - map.TILE * 0.48, p.z - 0.12, p.x + map.TILE * 0.48, p.z + 0.12, 0.0, -1.0)
	# Rasterize room door jambs while leaving the 1.7m center doorway open.
	for door in map.room_doors:
		if door.a.y != f: continue
		var dpos: Vector3 = door.pos
		var along_x: bool = absf(sin(door.yaw)) > 0.5
		if along_x:
			for s in [-1.0, 1.0]:
				stamp_occ_rect(img, dpos.x - 0.14, dpos.z + s * 1.33 - 0.47, dpos.x + 0.14, dpos.z + s * 1.33 + 0.47, 0.0, -1.0)
		else:
			for s in [-1.0, 1.0]:
				stamp_occ_rect(img, dpos.x + s * 1.33 - 0.47, dpos.z - 0.14, dpos.x + s * 1.33 + 0.47, dpos.z + 0.14, 0.0, -1.0)
	# Rasterize furniture & props into G channel (normalized height) for headlamp & lamp shadows.
	for bounds in interior_obstacles:
		var h_norm: float = clampf(bounds.size.y / 3.7, 0.0, 1.0)
		stamp_occ_rect(img, bounds.position.x + 0.04, bounds.position.z + 0.04, bounds.end.x - 0.04, bounds.end.z - 0.04, -1.0, h_norm)
	for item in map.cabinets:
		if item.floor != f: continue
		var hx: float = 0.42 if absf(sin(item.yaw)) > 0.5 else 0.65
		var hz: float = 0.65 if absf(sin(item.yaw)) > 0.5 else 0.42
		stamp_occ_rect(img, item.pos.x - hx, item.pos.z - hz, item.pos.x + hx, item.pos.z + hz, -1.0, clampf(2.2 / 3.7, 0.0, 1.0))
	for item in map.vaults:
		if item.floor != f: continue
		var hx: float = item.depth * 0.5 if item.axis.x != 0 else map.TILE * 0.45
		var hz: float = map.TILE * 0.45 if item.axis.x != 0 else item.depth * 0.5
		stamp_occ_rect(img, item.pos.x - hx, item.pos.z - hz, item.pos.x + hx, item.pos.z + hz, -1.0, clampf(item.height / 3.7, 0.0, 1.0))
	occ_texture = ImageTexture.create_from_image(img)

func all_rt_materials() -> Array:
	return [wall_material,floor_material,ceiling_material,door_material,wood_material,locker_material,duct_material]+interior_materials+entrance_materials+party_materials

func set_rt(enabled: bool) -> void:
	rt_enabled=enabled
	if world_env and world_env.environment:
		world_env.environment.sdfgi_enabled = rt_enabled and not is_mobile
		world_env.environment.ssao_enabled = rt_enabled and not is_mobile
	for i in range(lamp_pool.size()):
		if is_instance_valid(lamp_pool[i]):
			lamp_pool[i].shadow_enabled = (i < 4 and rt_enabled and not is_mobile)

func set_headlamp(enabled: bool) -> void:
	headlamp_on = enabled

func is_floor_lights_on(f: int) -> bool:
	if f < 0 or f >= floor_lights_on.size(): return false
	return bool(floor_lights_on[f])

func toggle_floor_lights(f: int) -> bool:
	if f < 0 or f >= floor_lights_on.size(): return false
	floor_lights_on[f] = not bool(floor_lights_on[f])
	apply_floor_lights_uniform(f)
	update_switch_visual(f)
	return bool(floor_lights_on[f])

func apply_floor_lights_uniform(f: int) -> void:
	var val: float = 1.0 if is_floor_lights_on(f) else 0.0
	for m in all_rt_materials():
		if m: m.set_shader_parameter("floor_lights_on", val)

func update_switch_visual(f: int) -> void:
	if not switch_nodes.has(f): return
	var sw: Dictionary = switch_nodes[f]
	var on: bool = is_floor_lights_on(f)
	if is_instance_valid(sw.get("rocker")):
		sw.rocker.rotation.x = -0.14 if on else 0.14
	if sw.get("dot_mat") is StandardMaterial3D:
		sw.dot_mat.albedo_color = Color("b8ffd0") if on else Color("d88238")

func apply_rt_uniforms() -> void:
	var empty_lamps: Array=[]
	for _i in range(8):empty_lamps.append(Vector4.ZERO)
	for m in interior_materials:
		if m:
			m.set_shader_parameter("floor_lights_on",1.0 if is_floor_lights_on(theme_index) else 0.0)
			m.set_shader_parameter("lamp_lights",empty_lamps)

func update_lights(dt: float,player_pos: Vector3,f: int) -> void:
	lamp_time+=dt
	update_terminal(dt)
	var on: bool = is_floor_lights_on(f)
	var lights: Array=[]
	var lcol: Vector3=[Vector3(0.65,0.74,0.62),Vector3(0.60,0.78,0.82),Vector3(0.78,0.68,0.46)][clampi(f,0,2)]
	var lc := Color(lcol.x, lcol.y, lcol.z)
	if on:
		var ranked: Array=[]
		for lp in ceiling_lamps:
			var d2: float=(lp-player_pos).length_squared()
			if d2<324.0:ranked.append({"d":d2,"p":lp})
		ranked.sort_custom(func(a,b):return a.d<b.d)
		for i in range(8):
			if i<ranked.size():
				var lp: Vector3=ranked[i].p
				var h: float=fposmod(sin(lp.x*12.9898+lp.z*78.233)*43758.5453,1.0)
				var cyc: float=fposmod(lamp_time+h*9.0,5.2+h*4.0)
				var w: float=0.9+0.1*sin(lamp_time*14.0+h*20.0)
				if cyc<0.55:
					var fl: float=sin(lamp_time*47.0+h*31.0)*cos(lamp_time*23.0+h*11.0)
					w=0.06 if fl<0.0 else 0.85
				lights.append(Vector4(lp.x,lp.y,lp.z,w))
				if i < lamp_pool.size() and is_instance_valid(lamp_pool[i]):
					var omni: OmniLight3D = lamp_pool[i]
					omni.visible = w > 0.01
					omni.position = lp - Vector3(0, 0.12, 0)
					omni.light_color = lc
					omni.light_energy = w * 2.4
			else:
				lights.append(Vector4.ZERO)
				if i < lamp_pool.size() and is_instance_valid(lamp_pool[i]):
					lamp_pool[i].visible = false
	else:
		for i in range(8):
			lights.append(Vector4.ZERO)
			if i < lamp_pool.size() and is_instance_valid(lamp_pool[i]):
				lamp_pool[i].visible = false
	for m in interior_materials:
		if m:
			m.set_shader_parameter("floor_lights_on", 1.0 if on else 0.0)
			m.set_shader_parameter("lamp_lights",lights)

func safe_interior_position(p: Vector3,f: int) -> Vector3:
	for bounds in interior_obstacles:
		var expanded: AABB=bounds.grow(.37)
		if p.x>expanded.position.x and p.x<expanded.end.x and p.z>expanded.position.z and p.z<expanded.end.z:
			return map.world(map.nearest(p,f))+Vector3.UP*.08
	return p

func local_box(parent: Node3D,p: Vector3,s: Vector3,material: Material) -> MeshInstance3D:
	var node := MeshInstance3D.new();var mesh := BoxMesh.new();mesh.size=s;node.mesh=mesh;node.material_override=material;node.position=p;parent.add_child(node);return node

func build_features(f: int) -> void:
	for item in map.ammo:
		if item.cell.y!=f or (survival and survival.ammo_taken.has(item.id)):continue
		var root := Node3D.new();root.position=map.world(item.cell)+Vector3.UP*0.7;add_child(root)
		var brass := StandardMaterial3D.new();brass.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED;brass.albedo_color=Color("c8a35a")
		local_box(root,Vector3.ZERO,Vector3(0.18,0.46,0.18),brass)
		local_box(root,Vector3(0,0.29,0),Vector3(0.13,0.17,0.13),prop_materials[1])
		feature_nodes["ammo_%d"%item.id]=root
	for item in map.barriers:
		if item.cell.y!=f or (survival and survival.broken.has(item.id)):continue
		var root := Node3D.new();root.position=map.world(item.cell);add_child(root)
		for i in range(4):
			var size_value := Vector3(0.15,0.28,map.TILE*0.92) if item.along_x else Vector3(map.TILE*0.92,0.28,0.15)
			var plank=local_box(root,Vector3(0,0.55+i*0.52,0),size_value,wood_material)
			if item.along_x:plank.rotation.x=0.16 if i%2==0 else -0.16
			else:plank.rotation.z=0.16 if i%2==0 else -0.16
		var body := StaticBody3D.new();body.set_meta("feature_id",str(item.id));root.add_child(body)
		var collision := CollisionShape3D.new();var shape := BoxShape3D.new();shape.size=Vector3(0.24,2.8,map.TILE) if item.along_x else Vector3(map.TILE,2.8,0.24);collision.shape=shape;collision.position.y=1.4;body.add_child(collision)
		feature_nodes["board_%d"%item.id]=root;interactables.append({"kind":"board","id":item.id,"pos":root.position+Vector3.UP*1.2})
	for item in map.cabinets:
		if item.floor!=f:continue
		var root := Node3D.new();root.position=item.pos;root.rotation.y=item.yaw;add_child(root)
		local_box(root,Vector3(0,1.1,0.42),Vector3(1.3,2.2,0.08),prop_materials[0])
		for side in [-1,1]:local_box(root,Vector3(side*0.62,1.1,0),Vector3(0.08,2.2,0.85),prop_materials[0])
		var front := MeshInstance3D.new();front.name="Front";front.mesh=QuadMesh.new();front.mesh.size=Vector2(1.3,2.2);front.position=Vector3(0,1.1,-0.44);front.material_override=locker_material;root.add_child(front)
		var body := StaticBody3D.new();body.set_meta("feature_id",item.id);root.add_child(body)
		var collision := CollisionShape3D.new();var shape := BoxShape3D.new();shape.size=Vector3(1.3,2.2,0.85);collision.shape=shape;collision.position.y=1.1;body.add_child(collision)
		feature_nodes[item.id]=root;interactables.append({"kind":"cabinet","id":item.id,"pos":item.front,"hide_pos":item.pos+Vector3.UP*0.08,"yaw":item.yaw})
	for vent in map.vents:
		if vent.floor!=f:continue
		for index in [0,vent.mouths.size()-1]:
			var mouth=vent.mouths[index]
			var p: Vector3=map.world(Vector3i(mouth.inner.x,f,mouth.inner.y))+map.world(Vector3i(mouth.outer.x,f,mouth.outer.y))
			p*=0.5
			label("VENT / CROUCH",p+Vector3.UP*1.25,Color("9badb6"),0.006,true)

func remove_feature(id_value: String,animated: bool=false) -> void:
	if not feature_nodes.has(id_value):return
	var node=feature_nodes[id_value];feature_nodes.erase(id_value)
	for i in range(interactables.size()-1,-1,-1):
		if id_value=="board_%s"%str(interactables[i].id):interactables.remove_at(i)
	if animated:
		for child in node.get_children():
			if child is StaticBody3D:child.collision_layer=0;child.collision_mask=0
		var tween=create_tween();tween.tween_property(node,"position:y",-2.8,0.4);tween.tween_callback(node.queue_free)
	else:node.queue_free()

func set_cabinet_hidden(id_value: String,value: bool) -> void:
	if feature_nodes.has(id_value):
		var front=feature_nodes[id_value].get_node_or_null("Front")
		if front:front.visible=not value

func box(p: Vector3,s: Vector3,m: Material) -> MeshInstance3D:
	var node := MeshInstance3D.new();var mesh := BoxMesh.new();mesh.size=s;node.mesh=mesh;node.material_override=m;node.position=p;add_child(node);return node

func label(text: String,p: Vector3,c: Color,scale_value: float,billboard: bool=false) -> Label3D:
	var l := Label3D.new();l.text=text;l.position=p;l.font_size=38;l.pixel_size=scale_value;l.modulate=c;l.no_depth_test=false
	if billboard:l.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	add_child(l)
	return l

func make_book(b: Dictionary) -> void:
	var root: Node3D=pickups.make(b.kind);root.position=map.world(b.cell)+Vector3(0,.95,0);add_child(root)
	book_nodes[b.id]=root

func stair_elevation(p: Vector3,f: int) -> float:return stairs_model.elevation(p,f) if stairs_model else 0.0

func animate_books(t: float) -> void:
	for n in book_nodes.values():
		if is_instance_valid(n):n.rotation.y=t*0.55;n.position.y=0.95+sin(t*2.0+n.position.x)*0.10
