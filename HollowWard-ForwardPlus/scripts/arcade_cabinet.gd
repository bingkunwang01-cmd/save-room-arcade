extends RefCounted
var m
var game
var w
func _init(machine) -> void:m=machine;game=m.game;w=game.world
func body_mesh(root: Node3D) -> void:
	var outline=PackedVector2Array([Vector2(-.5,.18),Vector2(.5,.18),Vector2(.54,1.65),Vector2(.43,1.84),Vector2(.3,1.93),Vector2(-.3,1.93),Vector2(-.43,1.84),Vector2(-.54,1.65)])
	var st=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES);var indices=Geometry2D.triangulate_polygon(outline)
	for z in [-.33,.33]:
		for id_value in indices:
			var p: Vector2=outline[id_value];st.set_uv(Vector2(p.x+.54,p.y/2));st.add_vertex(Vector3(p.x,p.y,z))
	for i in range(outline.size()):
		var a: Vector2=outline[i];var b: Vector2=outline[(i+1)%outline.size()]
		w.quad(st,Vector3(a.x,a.y,-.33),Vector3(b.x,b.y,-.33),Vector3(b.x,b.y,.33),Vector3(a.x,a.y,.33))
	st.generate_normals();var instance=MeshInstance3D.new();instance.mesh=st.commit();instance.material_override=m.surfaces[0];root.add_child(instance)
func ornament(root: Node3D,index: int,p: Vector3,width: float) -> Sprite3D:
	var sprite=Sprite3D.new();sprite.texture=load("res://assets/arcade_ornaments_v014.png");sprite.hframes=2;sprite.vframes=2;sprite.frame=index;sprite.pixel_size=width/(sprite.texture.get_width()/2.0);sprite.position=p;sprite.rotation.y=PI;sprite.shaded=false;sprite.texture_filter=BaseMaterial3D.TEXTURE_FILTER_NEAREST;sprite.alpha_cut=SpriteBase3D.ALPHA_CUT_DISCARD;root.add_child(sprite);return sprite
func bulb(root: Node3D,p: Vector3,index: int) -> void:
	var node=MeshInstance3D.new();var sphere=SphereMesh.new();sphere.radius=.033;sphere.height=.066;sphere.radial_segments=8;sphere.rings=4;node.mesh=sphere;node.position=p;node.material_override=m.cabinet_glows[index%5];root.add_child(node)
func build() -> void:
	var root=m.root;var brass=m.surfaces[1];var dark=m.surfaces[3];body_mesh(root)
	w.local_box(root,Vector3(0,.12,0),Vector3(1.10,.24,.76),brass)
	for x in [-.48,.48]:
		w.local_box(root,Vector3(x,1.03,-.36),Vector3(.085,1.65,.10),brass)
		w.local_box(root,Vector3(x,1.94,-.1),Vector3(.11,.18,.52),brass)
	w.local_box(root,Vector3(0,1.28,-.38),Vector3(.91,.72,.10),brass)
	w.local_box(root,Vector3(0,1.29,-.447),Vector3(.82,.61,.035),dark)
	var white=StandardMaterial3D.new();white.albedo_color=Color("b4b19b");white.roughness=.6
	var symbols: Texture2D=load("res://assets/arcade_symbols.png");var cell=symbols.get_size()/Vector2(5,4)
	for i in range(3):
		var drum=MeshInstance3D.new();var cylinder=CylinderMesh.new();cylinder.top_radius=.24;cylinder.bottom_radius=.24;cylinder.height=.22;cylinder.radial_segments=16;drum.mesh=cylinder;drum.material_override=white;drum.rotation.z=PI*.5;drum.position=Vector3((i-1)*.27,1.29,-.25);root.add_child(drum)
		var reel=Sprite3D.new();reel.texture=symbols;reel.hframes=5;reel.vframes=4;reel.frame=[0,8,7][i];reel.pixel_size=.205/cell.x;reel.position=Vector3((i-1)*.27,1.29,-.507);reel.rotation.y=PI;reel.shaded=false;reel.texture_filter=BaseMaterial3D.TEXTURE_FILTER_NEAREST;root.add_child(reel);m.reels.append(reel)
	for x in [-.405,-.135,.135,.405]:w.local_box(root,Vector3(x,1.29,-.51),Vector3(.018,.57,.025),brass)
	for y in [1.0,1.58]:w.local_box(root,Vector3(0,y,-.51),Vector3(.84,.03,.03),brass)
	w.local_box(root,Vector3(0,1.87,-.15),Vector3(1.04,.34,.63),brass);w.local_box(root,Vector3(0,1.88,-.487),Vector3(.91,.23,.03),m.surfaces[2])
	ornament(root,2,Vector3(0,2.22,-.47),.7)
	m.sign=Label3D.new();m.sign.text="LUCK 0/3";m.sign.font_size=36;m.sign.pixel_size=.0036;m.sign.position=Vector3(0,1.88,-.51);m.sign.rotation.y=PI;m.sign.modulate=Color("ecd08f");root.add_child(m.sign)
	var console=w.local_box(root,Vector3(0,.82,-.43),Vector3(.96,.19,.3),m.surfaces[2]);console.rotation.x=.17
	w.local_box(root,Vector3(.24,.83,-.595),Vector3(.20,.055,.035),brass);w.local_box(root,Vector3(.24,.835,-.617),Vector3(.125,.012,.012),dark)
	for i in range(3):bulb(root,Vector3(-.3+i*.15,.87,-.61),i)
	w.local_box(root,Vector3(0,.44,-.37),Vector3(.7,.38,.08),m.surfaces[2]);w.local_box(root,Vector3(0,.36,-.43),Vector3(.57,.16,.10),dark);w.local_box(root,Vector3(0,.26,-.49),Vector3(.68,.055,.24),brass)
	m.lever=Node3D.new();m.lever.position=Vector3(.61,1.10,0);root.add_child(m.lever);w.local_box(m.lever,Vector3(0,.22,0),Vector3(.04,.48,.04),brass)
	var ball=MeshInstance3D.new();var sphere=SphereMesh.new();sphere.radius=.09;sphere.height=.18;ball.mesh=sphere;ball.position.y=.49;ball.material_override=m.cabinet_glows[2];m.lever.add_child(ball)
	m.jack=ornament(root,0,Vector3(-.65,.29,-.13),.4)
	for i in range(9):
		bulb(root,Vector3(-.43+i*.107,1.68,-.44),i);bulb(root,Vector3(-.43+i*.107,.62,-.47),i+9)
	for i in range(6):
		bulb(root,Vector3(-.48,.72+i*.16,-.44),i+18);bulb(root,Vector3(.48,.72+i*.16,-.44),i+24)
	var body=StaticBody3D.new();body.set_meta("feature_id","arcade_machine");root.add_child(body)
	var shape=CollisionShape3D.new();var box=BoxShape3D.new();box.size=Vector3(.96,2,.67);shape.shape=box;shape.position.y=1;body.add_child(shape)
