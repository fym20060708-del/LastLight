extends Node2D

var game
var index := 0
var phase := 0.0
var age := 0.0
var dark := 0.0
var restore := 0.0

func _process(delta: float) -> void:
	if game == null or not visible:return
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
	if game == null:return
	var name_: String=game.objects[index][0]
	var col := Color("c8a567")
	var y := -76.0
	var p := phase
	var pulse := sin(age*5)*2
	# Independent animated physical details, anchored in the world.
	match name_:
		"radio","recorder":
			draw_style_box(game.box(Color("302d28"),col),Rect2(-62,-130,124,75))
			for n in range(7):draw_line(Vector2(-48,-115+n*5),Vector2(1,-115+n*5),Color("877858"),2)
			for n in range(2):
				draw_arc(Vector2(23+n*25,-95),13,age*(1+p),age*(1+p)+5.4,22,col,2,true)
			if p>0:
				for n in range(14):draw_line(Vector2(-50+n*8,-65),Vector2(-50+n*8,-65-sin(age*9+n)*9),col,1)
		"clock":
			draw_circle(Vector2(0,-130),39,Color("352d24"))
			draw_arc(Vector2(0,-130),37,0,TAU,50,col,3,true)
			draw_line(Vector2(0,-130),Vector2(0,-157).rotated(0)+Vector2(15*p,0),col,3)
			draw_line(Vector2(0,-130),Vector2(26,-125),col,2)
			var end := Vector2(sin(age*2)*16*p,-43)
			draw_line(Vector2(0,-90),end,col,3)
			draw_circle(end,10,col)
		"frame":
			draw_set_transform(Vector2(0,-125),sin(age)*0.025*p,Vector2(1.0-p*0.12,1))
			draw_style_box(game.box(Color("514635"),col),Rect2(-48,-60,96,110))
			for n in range(3):
				draw_circle(Vector2(-27+n*26,-26),10,Color("a99d85"))
				draw_line(Vector2(-27+n*26,-15),Vector2(-27+n*26,26),Color("8e8574"),18)
			if p>0:draw_line(Vector2(-35,-46),Vector2(34,35),Color("c2c5bd"),1)
			draw_set_transform(Vector2.ZERO)
		"diary","mailbox":
			draw_style_box(game.box(Color("88734e"),col),Rect2(-55,-95,110,65))
			draw_colored_polygon(PackedVector2Array([Vector2(-50,-91),Vector2(0,-85),Vector2(0,-35),Vector2(-50,-40)]),Color("d1c5a5"))
			draw_colored_polygon(PackedVector2Array([Vector2(0,-85),Vector2(50-20*p,-91-18*p),Vector2(50-20*p,-40-18*p),Vector2(0,-35)]),Color("e3d6b5"))
			for n in range(4):draw_line(Vector2(-43,-78+n*9),Vector2(-8,-75+n*9),Color("736a57"),1)
		"drawer":
			draw_style_box(game.box(Color("433629"),col),Rect2(-65,-100,130,75))
			draw_style_box(game.box(Color("69513a"),col),Rect2(-58,-90+28*p,116,40))
			draw_circle(Vector2(0,-69+28*p),4,col)
		"music":
			draw_style_box(game.box(Color("514032"),col),Rect2(-48,-90,96,55))
			draw_arc(Vector2(0,-92),25,age*p,age*p+5.5,30,col,3,true)
			draw_line(Vector2(0,-87),Vector2(sin(age*2)*14*p,-128),col,4)
			draw_circle(Vector2(sin(age*2)*14*p,-133),9,col)
		"mirror":
			draw_style_box(game.box(Color("253941"),col),Rect2(-52,-210,104,190))
			draw_circle(Vector2(sin(age*0.7)*8*p,-167),18,Color(0.52,0.61,0.61,0.4))
			draw_line(Vector2(0,-146),Vector2(sin(age)*8*p,-50),Color(0.3,0.42,0.44,0.6),35)
		"window":
			for n in range(12):
				var x := -55+fmod(n*13.3,110)
				var yy := -180+fmod(n*41+age*80,150)
				draw_line(Vector2(x,yy),Vector2(x-2,yy+12),Color(0.65,0.8,0.85,0.4),1)
			if p>0:
				draw_circle(Vector2(0,-100),14,Color(0.68,0.75,0.75,0.4))
				for n in range(5):draw_line(Vector2(-16+n*7,-108),Vector2(-16+n*7,-135+abs(n-2)*3),Color(0.68,0.75,0.75,0.4),4)
		"latch","final":
			draw_style_box(game.box(Color("2a2624"),Color("756448")),Rect2(-58,-190,116,180))
			draw_line(Vector2(-47,-96),Vector2(46,-96-p*10+sin(age)*p*3),col,8)
			if p>0:draw_line(Vector2(52,-180),Vector2(52,-15),Color(0.7,0.57,0.3,0.6),2)
	var near: bool = game.player.position.distance_to(position)<135
	if near:
		draw_circle(Vector2(0,-225),4,col)
		game.label_on(self,game.objects[index][1]+(" · 已调查" if p>0.9 else " · E"),Vector2(-72,-240),17,col)
	if dark>=8 and dark<20 and name_ in ["radio","mirror","recorder"]:
		draw_arc(Vector2(0,-85),75+pulse,0,TAU,40,Color(0.5,0.65,0.67,0.25),1)
