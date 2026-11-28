extends Node2D
var game
var index:=0
var phase:=0.0
var age:=0.0
var dark:=0.0
var restore:=0.0
var texture: AtlasTexture
var bounds:=Rect2(-75,-205,150,150)
func _ready() -> void:
	var tiles: Texture2D=load("res://assets/objects.png")
	var cell:=Vector2(tiles.get_width()/4.0,tiles.get_height()/3.0)
	texture=AtlasTexture.new()
	texture.atlas=tiles
	texture.region=Rect2(Vector2(index%4,index/4)*cell+Vector2(3,3),cell-Vector2(6,6))
	if index in [1,6,11]:bounds=Rect2(-64,-255,128,230)
func _process(delta: float) -> void:
	if game==null or not visible:return
	if game.active():
		age+=delta
		if position.distance_to(game.lamp_ground)<245:
			restore+=delta
			if restore>=3:dark=0
		else:
			restore=0
			dark=minf(20,dark+delta)
	phase=move_toward(phase,1.0 if game.done(index) else 0.0,delta*1.4)
	queue_redraw()
func _draw() -> void:
	if texture==null:return
	var color:=Color("c7b185")
	if index in [0,2,3,5,9,10]:
		draw_style_box(game.box(Color("46392b"),Color("766049")),Rect2(-80,-59,160,10))
		for x in [-68,68]:draw_line(Vector2(x,-49),Vector2(x,0),Color("3d3026"),7)
	var angle:=sin(age)*0.018*phase if index in [2,6] else 0.0
	draw_set_transform(Vector2(0,phase*16 if index==4 else 0),angle)
	draw_texture_rect(texture,bounds,false)
	draw_set_transform(Vector2.ZERO)
	if phase>0:
		match index:
			0:
				for n in range(14):draw_line(Vector2(-53+n*7,-92),Vector2(-53+n*7,-92-sin(age*7+n)*5),Color(0.9,0.7,0.35,0.7),1)
			1:
				var end:=Vector2(sin(age*2)*13,-85)
				draw_line(Vector2(0,-146),end,color,2)
				draw_circle(end,7,color)
			2:draw_line(Vector2(-46,-183),Vector2(40,-87),Color(0.8,0.9,0.9,0.6),1)
			3,9:
				draw_colored_polygon(PackedVector2Array([Vector2(0,-180),Vector2(55+sin(age)*4,-190),Vector2(55,-95),Vector2(0,-90)]),Color(0.8,0.75,0.6,0.3))
			4:draw_style_box(game.box(Color("302820"),Color("856d47")),Rect2(-55,-156,110,18))
			5:draw_arc(Vector2(0,-135),16,age*2,age*2+5.5,28,color,2,true)
			6:
				draw_circle(Vector2(sin(age)*8,-167),15,Color(0.4,0.52,0.57,0.32))
				draw_line(Vector2(0,-148),Vector2(0,-90),Color(0.3,0.43,0.48,0.2),26)
			7:
				draw_circle(Vector2(0,-145),10,Color(0.8,0.87,0.86,0.35))
				for n in range(5):draw_line(Vector2(-12+n*5,-151),Vector2(-12+n*5,-175+abs(n-2)*3),Color(0.8,0.87,0.86,0.35),3)
			8,11:draw_line(Vector2(-35,-132),Vector2(35,-132+sin(age)*5),color,4)
			10:
				for x in [-34,34]:draw_arc(Vector2(x,-158),22,age*2,age*2+5.5,28,Color(0.65,0.6,0.45,0.7),2,true)
	if game.player.position.distance_to(position)<135:
		draw_circle(Vector2(0,-270),4,color)
		game.label_on(self,game.objects[index][1]+(" · 已调查" if phase>0.9 else " · E"),Vector2(-80,-285),17,color)
		if index in [0,10] and phase<0.9:
			game.label_on(self,"沉寂" if dark<8 else ("回响 · 可操作" if dark<20 else "失效 · 需照亮"),Vector2(-65,-258),16,color)
