extends Node2D

const Story = preload("res://src/story.gd")
const GOLD = Color("d9b77b")
const PAPER = Color("eee3ca")
const MUTED = Color("aaa99b")
var canvas: Node2D = self
var story = Story.new()
var font := SystemFont.new()
var serif := SystemFont.new()
var background: Texture2D
var traveler: Texture2D
var atmosphere: ColorRect
var mode := "menu"
var player_x := 790.0
var lamp_x := 830.0
var carrying := true
var facing := 1.0
var time := 0.0
var walk := 0.0
var paused := false
var journal := false
var scares := true
var sound := true
var dialogue: Array = []
var dialogue_index := 0
var scare_time := -1.0
var after_scare: Array = []
var ending_time := 0.0
var ambience: AudioStreamPlayer
var music: AudioStreamPlayer
var effect: AudioStreamPlayer
var screenshot_path := ""

func _ready() -> void:
	get_tree().auto_accept_quit = false
	font.font_names = PackedStringArray(["Microsoft YaHei", "Noto Sans CJK SC", "sans-serif"])
	serif.font_names = PackedStringArray(["SimSun", "Songti SC", "serif"])
	background = load("res://assets/cottage.png")
	traveler = load("res://assets/traveler.png")
	atmosphere = ColorRect.new()
	atmosphere.size = Vector2(1600,900)
	atmosphere.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = load("res://assets/atmosphere.gdshader")
	atmosphere.material = mat
	add_child(atmosphere)
	atmosphere.z_index = 1
	var overlay := Node2D.new()
	overlay.set_script(load("res://src/overlay.gd"))
	overlay.z_index = 2
	add_child(overlay)
	ambience = audio("res://assets/rain.wav", -20)
	music = audio("res://assets/memory.wav", -25)
	effect = audio("res://assets/scare.wav", -12)
	ambience.play()
	music.play()
	for arg in OS.get_cmdline_user_args():
		if arg == "--preview":
			mode = "playing"
		if arg.begins_with("--screenshot="):
			screenshot_path = arg.trim_prefix("--screenshot=")
	if screenshot_path != "":
		await get_tree().create_timer(2.0).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(screenshot_path)
		await close_game()

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		close_game()

func close_game() -> void:
	ambience.stop()
	music.stop()
	effect.stop()
	ambience.stream = null
	music.stream = null
	effect.stream = null
	await get_tree().create_timer(0.1).timeout
	get_tree().quit()

func audio(path: String, volume: float) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.stream = load(path)
	p.volume_db = volume
	add_child(p)
	return p

func start() -> void:
	story = Story.new()
	player_x = 790.0
	lamp_x = 830.0
	carrying = true
	paused = false
	journal = false
	scare_time = -1.0
	ending_time = 0.0
	mode = "playing"
	say([["归来", "外婆走后，这是我第一次回到这间屋子。\n窗外的雨，和那一夜一模一样。"], ["桌上的纸条", "「不要让灯熄灭。」\n字迹很熟悉。纸的背面还有一句：\n「听不清的时候，让它在暗处待一会儿。」"], ["一盏灯，三个旧物", "先去左边的收音机看看。\nA / D 移动 · 空格放下或提起灯 · E 调查\n光照能修复旧物；短暂的黑暗，也许能让往事开口。"]])

func say(lines: Array) -> void:
	dialogue = lines
	dialogue_index = 0

func next_line() -> void:
	dialogue_index += 1
	if dialogue_index >= dialogue.size():
		dialogue.clear()

func blocked() -> bool:
	return paused or journal or not dialogue.is_empty() or scare_time >= 0.0

func _process(delta: float) -> void:
	time += delta
	if mode == "playing" and not blocked():
		var axis := float(Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT)) - float(Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT))
		player_x = clampf(player_x + axis * 205.0 * delta, 110.0, 1490.0)
		if axis != 0.0:
			facing = axis
			walk += delta * 10.0
		if carrying:
			lamp_x = player_x + facing * 40.0
		story.tick(delta, lamp_x)
	if scare_time >= 0.0 and not paused:
		scare_time += delta
		if scare_time >= 2.9:
			scare_time = -1.0
			say(after_scare)
	if mode == "ending" and not paused:
		ending_time += delta
	atmosphere.material.set_shader_parameter("lamp", Vector2(lamp_x/1600.0, 0.72 if carrying else 0.82))
	atmosphere.material.set_shader_parameter("clock",time)
	atmosphere.material.set_shader_parameter("warmth",clampf(ending_time/4.0,0.0,1.0))
	queue_redraw()
	get_child(1).queue_redraw()

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var key: int = event.physical_keycode
		if key == KEY_F11:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN else DisplayServer.WINDOW_MODE_FULLSCREEN)
		if key == KEY_ESCAPE:
			if journal:
				journal = false
			elif mode == "playing":
				paused = not paused
			return
		if mode == "menu" and key == KEY_ENTER:
			start()
		elif mode == "playing":
			if paused:
				return
			if not dialogue.is_empty():
				if key in [KEY_E, KEY_ENTER, KEY_SPACE]:
					next_line()
				return
			if key == KEY_J and scare_time < 0.0:
				journal = not journal
			if blocked():
				return
			if key == KEY_SPACE:
				if carrying:
					carrying = false
				elif absf(player_x-lamp_x) < 110.0:
					carrying = true
			if key == KEY_E:
				interact()
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		click(get_global_mouse_position())

func click(p: Vector2) -> void:
	if mode == "menu":
		if Rect2(130,475,330,62).has_point(p): start()
		elif Rect2(130,558,400,40).has_point(p): scares = not scares
		elif Rect2(130,608,400,40).has_point(p): toggle_sound()
		elif Rect2(130,676,200,45).has_point(p): close_game()
	elif mode == "playing":
		if paused:
			if Rect2(615,365,370,60).has_point(p): paused = false
			elif Rect2(615,440,370,50).has_point(p): scares = not scares
			elif Rect2(615,505,370,50).has_point(p): toggle_sound()
			elif Rect2(615,575,370,50).has_point(p): start()
			elif Rect2(615,640,370,50).has_point(p):
				mode = "menu"
				paused = false
		elif not dialogue.is_empty(): next_line()
		elif journal: journal = false
		elif Rect2(1310,36,230,50).has_point(p): journal = true
	elif mode == "ending" and ending_time > 4.0:
		if Rect2(640,746,320,55).has_point(p): start()
		elif Rect2(640,815,320,45).has_point(p): mode = "menu"

func toggle_sound() -> void:
	sound = not sound
	AudioServer.set_bus_mute(0, not sound)

func nearest() -> int:
	for i in range(3):
		if absf(player_x-Story.POSITIONS[i]) < 115.0:
			return i
	return -1

func interact() -> void:
	if story.complete() and absf(player_x-800.0) < 115.0:
		if carrying or absf(lamp_x-800.0) > 115.0:
			say([["把灯留下", "把灯放在桌边吧。\n她等的，也许只是有人记得回家的路。"]])
		else:
			mode = "ending"
		return
	var i := nearest()
	if i < 0: return
	var result: String = story.investigate(i)
	match result:
		"locked": say([["还缺少一段回忆", "这些痕迹暂时没有意义。\n先找到前一件旧物留下的线索。"]])
		"failed": say([["被黑暗吞没", "它已经沉寂太久。\n把灯带到这里，停留三秒，再让它短暂回到暗处。"]])
		"normal": say([["灯下的旧物", ["只有沙沙的杂音。纸条说，让它在暗处待一会儿。\n试着把灯放远，等到指示变为「回响」，再来调查。", "照片里，外婆站在我身后，手搭在我的肩上。\n也许暗处藏着另一张面孔。", "信封上写着我的小名。\n窗上的雾气在光下散去了，似乎还没到读它的时候。"][i]]])
		"repeat": show_clue(i)
		"clue": show_clue(i)
		"scare":
			scare_time = 0.0
			after_scare = clue_lines(1)
			if sound and scares: effect.play()

func clue_lines(i: int) -> Array:
	return [
		[["回响 01 · 停电的夜晚", "「台风即将过境，请居民关好门窗……」\n收音机里传来二十年前的天气预报。\n然后是外婆的声音：「别怕，囡囡，外婆在这里。」"], ["新的方向", "我想起来了，那晚墙上的全家福掉了下来。\n去桌边看看那张照片。"]],
		[["回响 02 · 伸来的手", "那张脸……和我记忆里的怪物一样。\n可照片背面写着：\n「窗子碎了。她冲过来抱住我，手被玻璃划破了。」"], ["新的方向", "我一直记得那张惊慌的脸，却忘了她为什么扑向我。\n窗边那封没有寄出的信，也许还在。"]],
		[["回响 03 · 没寄出的信", "「囡囡，灯我修好了，以后不会一吹就灭。\n你那天说外婆像怪物，我没怪你。\n长大以后，怕黑也没关系。记得回家就好。」"], ["最后一盏灯", "原来，那不是扑向我的怪物。\n是她在黑暗里，先找到了我。\n把灯带回桌边，放下，再按 E 告别。"]]
	][i]

func show_clue(i: int) -> void:
	say(clue_lines(i))

func _draw() -> void:
	canvas = self
	canvas.draw_texture_rect(background,Rect2(0,0,1600,900),false)
	# Soft pools of lamplight, motes, rain and the hand-drawn player belong to the scene.
	var ly := 640.0 if carrying else 748.0
	for n in range(22,0,-1):
		canvas.draw_circle(Vector2(lamp_x,ly),float(n)*12.0,Color(1.0,0.63,0.21,0.0025))
	for n in range(65):
		var x := 1110.0+fmod(float(n)*73.7+time*16.0,390.0)
		var y := 122.0+fmod(float(n)*47.4+time*210.0,315.0)
		canvas.draw_line(Vector2(x,y),Vector2(x-3,y+15),Color(0.52,0.73,0.82,0.20),1.0,true)
	for n in range(35):
		var p := Vector2(fmod(n*117.3+sin(time*0.3+n)*30.0,1500.0)+50.0,250.0+fmod(n*43.1-time*7.0,450.0))
		if absf(p.x-lamp_x)<260:
			canvas.draw_circle(p,1.2,Color(0.95,0.81,0.53,0.25))
	if mode != "menu":
		draw_person(Vector2(player_x,792.0))
	draw_lantern(Vector2(lamp_x,ly))

func draw_person(p: Vector2) -> void:
	canvas.draw_set_transform(p,0,Vector2(1.0,0.2))
	canvas.draw_circle(Vector2.ZERO,38,Color(0,0,0,0.40))
	canvas.draw_set_transform(p+Vector2(0,sin(walk)*1.4),sin(walk)*0.008,Vector2(facing,1.0))
	canvas.draw_texture_rect(traveler,Rect2(-75,-225,150,225),false)
	canvas.draw_set_transform(Vector2.ZERO)

func _exit_tree() -> void:
	if is_instance_valid(ambience): ambience.stop()
	if is_instance_valid(music): music.stop()
	if is_instance_valid(effect): effect.stop()

func draw_lantern(p: Vector2) -> void:
	canvas.draw_arc(p+Vector2(0,-23),11,PI,TAU,20,GOLD,2,true)
	canvas.draw_style_box(panel(Color("3c3224"),GOLD,3),Rect2(p-Vector2(13,19),Vector2(26,39)))
	canvas.draw_rect(Rect2(p-Vector2(8,14),Vector2(16,27)),Color("ffc979"))
	canvas.draw_line(p+Vector2(0,-15),p+Vector2(0,14),Color("6d4f29"),2,true)
	canvas.draw_circle(p,4+sin(time*9)*0.5,Color("fff0bd"))
	canvas.draw_line(p+Vector2(-16,20),p+Vector2(16,20),Color("b08c50"),4,true)

func panel(fill: Color, border: Color = Color.TRANSPARENT, radius: int = 4) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fill
	s.border_color = border
	s.set_border_width_all(1)
	s.set_corner_radius_all(radius)
	return s

func text_at(value: String, p: Vector2, size: int = 22, color: Color = PAPER, literary: bool = false) -> void:
	var f: Font = serif if literary else font
	var lines := value.split("\n")
	for i in range(lines.size()):
		canvas.draw_string(f,p+Vector2(0,i*(size+14)),lines[i],HORIZONTAL_ALIGNMENT_LEFT,-1,size,color)

func button(label: String, r: Rect2, primary: bool = false) -> void:
	var hover := r.has_point(get_global_mouse_position())
	canvas.draw_style_box(panel(Color(0.28,0.23,0.15,0.95) if hover else Color(0.08,0.10,0.11,0.90),GOLD if primary or hover else Color("4f514a")),r)
	var width := font.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,21).x
	text_at(label, r.position+Vector2((r.size.x-width)/2, r.size.y/2+7),21,GOLD if primary else PAPER)

func draw_overlay() -> void:
	canvas = get_child(1)
	if mode == "menu":
		canvas.draw_rect(Rect2(0,0,650,900),Color(0.025,0.043,0.05,0.88))
		text_at("拾 光 工 作 室    /    A SHORT STORY",Vector2(130,145),17,GOLD)
		text_at("最后一盏灯",Vector2(123,280),73,PAPER,true)
		text_at("THE LAST LIGHT",Vector2(132,326),22,GOLD)
		canvas.draw_line(Vector2(132,360),Vector2(205,360),GOLD,2)
		text_at("有些往事，要在暗处才能看清。\n有些人，一直在为你留灯。",Vector2(132,408),22,MUTED,true)
		button("提灯归来    →",Rect2(130,475,330,62),true)
		text_at("惊吓效果    "+("开启" if scares else "关闭")+"    [ 点击切换 ]",Vector2(132,585),19,MUTED)
		text_at("环境声音    "+("开启" if sound else "关闭")+"    [ 点击切换 ]",Vector2(132,635),19,MUTED)
		text_at("离开旧屋",Vector2(132,706),20,GOLD)
		text_at("序章 · 归灯",Vector2(130,820),17,MUTED)
		text_at("含一次剧情惊吓，可关闭   /   建议佩戴耳机",Vector2(980,852),17,PAPER)
		return
	if mode == "ending":
		canvas.draw_rect(Rect2(0,0,1600,900),Color(0.025,0.035,0.04,0.74))
		text_at("终章   /   灯还亮着",Vector2(650,190),22,GOLD)
		text_at("原来，你一直都在。",Vector2(449,295),48,PAPER,true)
		text_at("后来，我终于不再把那张脸叫作怪物。\n\n那是一个害怕失去我的人，在黑暗中伸出了手。\n\n外婆，灯修好了。\n\n我也回家了。",Vector2(485,390),25,PAPER,true)
		if ending_time > 4:
			button("再回旧屋",Rect2(640,746,320,55),true)
			button("回到标题",Rect2(640,815,320,45))
		return
	canvas.draw_rect(Rect2(0,0,1600,112),Color(0.015,0.025,0.03,0.84))
	text_at("最后一盏灯",Vector2(56,54),27,PAPER,true)
	text_at("序章 · 归灯",Vector2(57,84),14,GOLD)
	var count := int(story.clues[0])+int(story.clues[1])+int(story.clues[2])
	var objective: String = ["让收音机在暗处产生回响，再靠近调查", "调查暗处的全家福，找回那张脸的记忆", "去雨窗边，读一封没寄出的信", "把灯放回桌边，按 E 告别"][count]
	text_at(objective,Vector2(390,58),22,PAPER)
	text_at("已寻回的往事  %d / 3" % count,Vector2(391,87),15,GOLD)
	button("J  回忆手记",Rect2(1310,36,230,50))
	for i in range(3):
		var x: float = Story.POSITIONS[i]
		var st: int = story.state(i)
		var col: Color = [Color("a4b5ad"),GOLD,Color("ad6f69")][st]
		var label: String = ["安静", "回响 · 可调查", "失效 · 需照亮"][st]
		if story.clues[i]: label = "往事已寻回"
		canvas.draw_circle(Vector2(x,552),3,col)
		text_at(["01  旧收音机", "02  全家福", "03  窗边的信"][i],Vector2(x-65,581),17,PAPER)
		text_at(label,Vector2(x-65,608),15,col)
		canvas.draw_rect(Rect2(x-65,620,130,2),Color(0.5,0.5,0.5,0.25))
		canvas.draw_rect(Rect2(x-65,620,130*story.darkness[i]/20.0,2),col)
		if story.darkness[i]>0 and absf(lamp_x-x)<=Story.LIGHT_RADIUS:
			text_at("修复中 %.1f / 3s" % minf(story.recovery[i],3.0),Vector2(x-65,646),14,GOLD)
	canvas.draw_rect(Rect2(0,843,1600,57),Color(0.015,0.025,0.03,0.86))
	text_at("A / D  移动       空格  提放灯       E  调查       J  手记       ESC  暂停",Vector2(55,878),17,MUTED)
	text_at("灯："+("随身携带" if carrying else "已放下"),Vector2(1330,878),17,GOLD)
	if not blocked():
		var i := nearest()
		if i >= 0:
			button("E  "+("告别" if story.complete() and i == 1 else "调查"),Rect2(player_x-65,478,130,42),true)
		elif not carrying and absf(player_x-lamp_x)<110:
			text_at("空格  提起灯",Vector2(player_x-60,525),18,GOLD)
	if not dialogue.is_empty():
		canvas.draw_rect(Rect2(0,0,1600,900),Color(0,0,0,0.30))
		canvas.draw_style_box(panel(Color(0.035,0.055,0.065,0.98),Color("6b6550")),Rect2(270,570,1060,248))
		text_at(str(dialogue[dialogue_index][0]),Vector2(315,616),24,GOLD,true)
		text_at(str(dialogue[dialogue_index][1]),Vector2(315,658),21,PAPER,true)
		text_at("E / 空格 / 点击  继续    %d / %d" % [dialogue_index+1,dialogue.size()],Vector2(1000,790),15,MUTED)
	if journal: draw_journal()
	if scare_time >= 0.0: draw_scare()
	if paused: draw_pause()

func draw_journal() -> void:
	canvas.draw_rect(Rect2(0,0,1600,900),Color(0,0,0,0.72))
	canvas.draw_style_box(panel(Color("162128"),Color("827354")),Rect2(380,150,840,600))
	text_at("回忆手记",Vector2(440,218),34,GOLD,true)
	var summaries := ["停电的夜晚：广播里传来外婆安慰我的声音。", "伸来的手：她扑向我，是因为窗子的玻璃碎了。", "没寄出的信：她修好了灯，一直盼着我回家。"]
	for i in range(3):
		text_at("0%d  %s" % [i+1,summaries[i] if story.clues[i] else "这一页，仍然空白。"],Vector2(440,295+i*84),20,PAPER if story.clues[i] else MUTED,true)
	text_at("调查提示",Vector2(440,559),21,GOLD)
	text_at("把灯放远，旧物在暗处约 8 秒会产生回响。\n超过 20 秒会失效，照亮 3 秒即可恢复。\n靠近旧物按 E 调查；手记和对话期间时间暂停。",Vector2(440,602),18,MUTED)
	text_at("J / ESC / 点击  合上手记",Vector2(850,715),17,GOLD)

func draw_pause() -> void:
	canvas.draw_rect(Rect2(0,0,1600,900),Color(0.01,0.02,0.03,0.88))
	text_at("让往事等一会儿",Vector2(621,285),36,PAPER,true)
	button("继续提灯",Rect2(615,365,370,60),true)
	button("惊吓效果："+("开启" if scares else "关闭"),Rect2(615,440,370,50))
	button("环境声音："+("开启" if sound else "关闭"),Rect2(615,505,370,50))
	button("重新开始",Rect2(615,575,370,50))
	button("回到标题",Rect2(615,640,370,50))

func draw_scare() -> void:
	if scare_time < 1.7:
		canvas.draw_rect(Rect2(0,0,1600,900),Color(0.01,0.02,0.03,scare_time*0.46))
		text_at("……囡囡？",Vector2(714,450),26,Color(0.85,0.85,0.8,scare_time/1.7),true)
	elif scare_time < 2.25 and scares:
		canvas.draw_rect(Rect2(0,0,1600,900),Color("0a1014"))
		var shake := Vector2(sin(time*110)*16,cos(time*93)*10)
		canvas.draw_set_transform(Vector2(800,465)+shake,0,Vector2(1.0,1.25))
		canvas.draw_circle(Vector2.ZERO,225,Color("131d20"))
		canvas.draw_colored_polygon(PackedVector2Array([Vector2(-190,-95),Vector2(-110,-210),Vector2(80,-195),Vector2(190,-80),Vector2(135,125),Vector2(0,230),Vector2(-140,130)]),Color("8c9386"))
		for side in [-1,1]:
			canvas.draw_line(Vector2(side*45,-50),Vector2(side*140,-70),Color("202e32"),25,true)
			canvas.draw_circle(Vector2(side*92,-57),11,Color("d2d2b6"))
			canvas.draw_line(Vector2(side*70,5),Vector2(side*132,75),Color("59665f"),3,true)
			canvas.draw_line(Vector2(side*166,120),Vector2(side*330,280),Color("929784"),55,true)
		canvas.draw_line(Vector2(-10,-10),Vector2(-26,70),Color("535f56"),8,true)
		canvas.draw_arc(Vector2(0,110),41,PI,TAU,24,Color("25332e"),17,true)
		canvas.draw_set_transform(Vector2.ZERO)
	else:
		canvas.draw_rect(Rect2(0,0,1600,900),Color(0.02,0.03,0.04,0.92))
		text_at("那双手……我认得。",Vector2(640,460),28,PAPER,true)
