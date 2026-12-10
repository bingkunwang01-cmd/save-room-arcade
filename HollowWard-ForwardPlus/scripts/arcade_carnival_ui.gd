extends RefCounted
var view
var ui
var game
var frames: Texture2D
var ornaments: Texture2D
var materials: Texture2D
func _init(v) -> void:
	view=weakref(v);ui=v.ui;game=v.game;frames=load("res://assets/arcade_prize_frames_v014.png");ornaments=load("res://assets/arcade_ornaments_v014.png");materials=load("res://assets/arcade_cabinet_materials_v014.png")
func region(texture: Texture2D,columns: int,rows: int,index: int,rect: Rect2) -> void:
	var cell=texture.get_size()/Vector2(columns,rows);var atlas=AtlasTexture.new();atlas.atlas=texture;atlas.region=Rect2(Vector2(index%columns,index/columns)*cell,cell);ui.draw_texture_rect(atlas,rect,false)
func frame(index: int,rect: Rect2) -> void:
	ui.draw_rect(rect.grow(-7),Color("0d1814") if index==0 else Color("1b111b"));region(frames,2,1,index,rect)
func ornament(index: int,rect: Rect2) -> void:region(ornaments,2,2,index,rect)
func bulb(position: Vector2,index: int,spinning: bool=false) -> void:
	var time=game.arcade.machine.visual_time
	var bright=posmod(int(time*(6 if spinning else 2))+index,5)<2
	var color=[Color("f6b341"),Color("bb6de2"),Color("cf4352"),Color("6ba99d"),Color("e3d08f")][index%5]
	if game.arcade.broken() or game.arcade.cursed:bright=false
	ui.draw_circle(position,9,Color(color,.10 if bright else .015));ui.draw_circle(position,4,color*(1 if bright else .23));ui.draw_circle(position-Vector2(1,1),1.2,Color("fae9bf") if bright else Color("554936"))
func festoon(y: float,left: float,right: float,spinning: bool=false) -> void:
	var last=Vector2(left,y)
	for i in range(1,31):
		var point=Vector2(lerpf(left,right,i/30.0),y+sin(i/30.0*PI)*17)
		ui.draw_line(last,point,Color("534a3b"),1.5);last=point
		if i%2==0:bulb(point+Vector2(0,6),i/2,spinning)
func draw_modes() -> void:
	frame(0,Rect2(80,172,520,365));frame(1,Rect2(670,172,520,365))
	festoon(120,710,1150)
	ornament(1,Rect2(1003,409,125,150));ornament(3,Rect2(695,442,115,100))
func draw_machine() -> void:
	var spinning=not game.arcade.pending.is_empty()
	frame(0,Rect2(24,150,330,416));frame(1,Rect2(926,150,330,416))
	# A freestanding carnival cabinet surrounds the existing interactive reels and buttons.
	region(materials,2,2,0,Rect2(390,158,500,450));ui.draw_rect(Rect2(405,171,470,424),Color(.02,.008,.025,.75))
	ui.draw_rect(Rect2(390,158,500,450),Color("80643b"),false,3)
	for i in range(13):
		bulb(Vector2(404+i*38.5,163),i,spinning);bulb(Vector2(404+i*38.5,603),i+13,spinning)
	for i in range(10):
		bulb(Vector2(394,183+i*43),i+26,spinning);bulb(Vector2(886,183+i*43),i+36,spinning)
	festoon(15,370,910,spinning)
	ornament(2,Rect2(337,50,85,90));ornament(3,Rect2(843,62,100,85))
	var pose=1 if spinning or (not game.arcade.last_result.is_empty() and not game.arcade.broken()) else 0
	ornament(pose,Rect2(281,538,130,149));ornament(0 if game.arcade.broken() else 1,Rect2(876,538,130,149))
	for i in range(9):
		view.get_ref().symbol(int(game.arcade.RESULTS[i][2]),Rect2(51,214+i*33,24,24))
		view.get_ref().symbol(int(game.arcade.RESULTS[i+9][2]),Rect2(953,214+i*33,24,24))
