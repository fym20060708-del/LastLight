extends Node2D

const GOLD=Color("d5b67d")
const PAPER=Color("e9dfc7")
const DIM=Color("a2aaa7")
var canvas: Node2D
var font:=SystemFont.new()
var serif:=SystemFont.new()
var data: Dictionary
var objects: Array
var flags: Dictionary={}
var props: Array=[]
var backgrounds: Array[Texture2D]=[]
var player: Node2D
var mode:="menu"
var room:=0
var carrying:=true
var lamp_ground:=Vector2(810,760)
var lamp_room:=0
var lamp_visual:=Vector2(850,620)
var transition:=-1.0
var transition_from:=Vector2.ZERO
var transition_grip:=Vector2.ZERO
var target_carry:=false
var t:=0.0
var paused:=false
var journal:=false
var journal_key:="intro"
var inspect:=-1
var selected:=0
var notice:=""
var notice_time:=0.0
var block:=""
var page:=0
var scare:=-1.0
var scare_key:=""
var scares:=true
var voice_on:=true
var master:=true
var voice: AudioStreamPlayer
var ambient: AudioStreamPlayer
var music: AudioStreamPlayer
var fx: AudioStreamPlayer
var footsteps: AudioStreamPlayer
var touch: AudioStreamPlayer
var foot_time:=0.0
var preview_index:=0
var shade: ColorRect
var ui: Node2D
var haunt: Texture2D
var lantern: Texture2D
var ending:=""
var operating:=-1.0
var pending_index:=-1
var journal_scroll:=0
var collisions: Array=[]

func _ready() -> void:
	get_tree().auto_accept_quit=false
	y_sort_enabled=true
	font.font_names=PackedStringArray(["Microsoft YaHei","Noto Sans CJK SC"])
	serif.font_names=PackedStringArray(["SimSun","serif"])
	data=JSON.parse_string(FileAccess.get_file_as_string("res://data/story.json"))
	objects=data.objects
	for path in ["cottage","bedroom","hall"]:backgrounds.append(load("res://assets/"+path+".png"))
	var bg:=Sprite2D.new()
	bg.texture=backgrounds[0]
	bg.centered=false
	bg.scale=Vector2(1600.0/bg.texture.get_width(),900.0/bg.texture.get_height())
	bg.z_index=-20
	bg.name="Backdrop"
	add_child(bg)
	player=Node2D.new()
	player.set_script(load("res://src/actor_v3.gd"))
	player.position=Vector2(780,760)
	add_child(player)
	for i in range(objects.size()):
		var prop:=Node2D.new()
		prop.set_script(load("res://src/prop_v2.gd"))
		prop.game=self
		prop.index=i
		prop.position=Vector2(objects[i][3],objects[i][4])
		add_child(prop)
		props.append(prop)
	shade=ColorRect.new()
	shade.size=Vector2(1600,900)
	shade.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var mat:=ShaderMaterial.new()
	mat.shader=load("res://assets/atmosphere.gdshader")
	shade.material=mat
	shade.z_index=50
	add_child(shade)
	ui=Node2D.new()
	ui.set_script(load("res://src/overlay.gd"))
	ui.z_index=100
	add_child(ui)
	haunt=load("res://assets/haunt.png")
	lantern=load("res://assets/lantern.png")
	voice=make_audio("",-2)
	ambient=make_audio("res://assets/rain.wav",-23)
	music=make_audio("res://assets/memory.wav",-28)
	fx=make_audio("res://assets/scare.wav",-13)
	footsteps=make_audio("res://assets/step.wav",-20)
	touch=make_audio("res://assets/touch.wav",-16)
	ambient.play()
	music.play()
	load_settings()
	change_room(0,Vector2(780,760),false)
	for arg in OS.get_cmdline_user_args():
		if arg=="--preview":mode="play"
		if arg.begins_with("--capture="):
			await get_tree().create_timer(1.0).timeout
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(arg.trim_prefix("--capture="))
			await quit_game()

func make_audio(path: String,db: float) -> AudioStreamPlayer:
	var p:=AudioStreamPlayer.new()
	if path!="":p.stream=load(path)
	p.volume_db=db
	add_child(p)
	return p

func _notification(what: int) -> void:
	if what==NOTIFICATION_WM_CLOSE_REQUEST:quit_game()

func quit_game() -> void:
	if mode=="play":save_game()
	for p in [voice,ambient,music,fx]:p.stop()
	await get_tree().create_timer(0.1).timeout
	get_tree().quit()

func start() -> void:
	flags={}
	ending=""
	mode="play"
	voice.stream_paused=false
	fx.stream_paused=false
	paused=false
	journal=false
	inspect=-1
	scare=-1
	transition=-1
	operating=-1
	carrying=true
	lamp_room=0
	for prop in props:
		prop.dark=0
		prop.restore=0
		prop.phase=0
	change_room(0,Vector2(780,760),false)
	show_block("intro")
	save_game()

func active() -> bool:
	return mode=="play" and not paused and not journal and block=="" and scare<0 and inspect<0 and transition<0 and operating<0

func done(i: int) -> bool:
	return flags.get(objects[i][0],false)

func unlocked(i: int) -> bool:
	return objects[i][9]=="" or flags.get(objects[i][9],false)

func objective_index() -> int:
	for i in range(objects.size()):
		if not done(i):return i
	return objects.size()-1

func hint() -> String:
	var i:=objective_index()
	if i==0:return "客厅 · 收音机：将灯放远，让暗处产生回响"
	return ["客厅","姐妹卧室","后廊"][int(objects[i][2])]+" · "+str(objects[i][1])+"："+str(objects[i][5])

func change_room(next: int,pos: Vector2,save_: bool=true) -> bool:
	if next<0 or next>2:return false
	if next>=1 and not flags.get("frame",false):notify("卧室锁着。相框夹层里的钥匙还没找到。");return false
	if next>=2 and not flags.get("mirror",false):notify("后廊门锁着。先查清镜中的异常。");return false
	# The unique lantern must be retrieved, rather than silently duplicating it.
	if next!=room and not carrying:notify("先带上灯。旧屋另一边没有光源。");return false
	room=next
	player.position=pos
	var bg: Sprite2D=get_node("Backdrop")
	bg.texture=backgrounds[room]
	bg.scale=Vector2(1600.0/bg.texture.get_width(),900.0/bg.texture.get_height())
	for i in range(props.size()):props[i].visible=int(objects[i][2])==room
	collisions=[Rect2(180,580,220,85),Rect2(690,570,240,90)] if room!=1 else [Rect2(100,590,310,90),Rect2(700,575,230,90)]
	if carrying:lamp_room=room;lamp_ground=pos
	if save_:save_game()
	return true

func move_actor(axis: Vector2,delta: float) -> void:
	axis=axis.limit_length(1)
	var step:=axis*185*delta
	var p: Vector2=player.position
	for direction in [Vector2(step.x,0),Vector2(0,step.y)]:
		var candidate: Vector2=p+direction
		candidate.x=clampf(candidate.x,65,1535)
		candidate.y=clampf(candidate.y,640,815)
		var hit:=false
		for r in collisions:
			if r.grow(12).has_point(candidate):hit=true
		if not hit:p=candidate
	player.moving=p.distance_to(player.position)>0.01
	player.position=p
	if axis.x!=0:player.face=signf(axis.x)
	if player.moving:player.step+=delta*10
	if player.moving:
		foot_time+=delta
		if foot_time>0.33:foot_time=0;footsteps.pitch_scale=randf_range(0.9,1.1);footsteps.play()

func hand_pos() -> Vector2:
	return player.grip_global()+Vector2(0,58)

func toggle_lamp() -> void:
	if transition>=0:return
	if not carrying and (lamp_room!=room or player.position.distance_to(lamp_ground)>110):notify("走近地上的灯再拾取。");return
	target_carry=not carrying
	transition=0
	player.reaching=false
	transition_from=lamp_visual
	transition_grip=player.grip_global()
	if carrying:lamp_ground=player.position+Vector2(player.face*48,2)

func _process(delta: float) -> void:
	t+=delta
	notice_time=maxf(0,notice_time-delta)
	if active():
		var axis:=Vector2(float(Input.is_physical_key_pressed(KEY_D))-float(Input.is_physical_key_pressed(KEY_A)),float(Input.is_physical_key_pressed(KEY_S))-float(Input.is_physical_key_pressed(KEY_W)))
		move_actor(axis,delta)
	else:player.moving=false
	player.scale=Vector2.ONE*lerpf(0.87,1.08,(player.position.y-640)/175)
	if transition>=0 and not paused:
		transition+=delta
		var u:=clampf(transition/1.15,0,1)
		player.bend=sin(u*PI)
		var ground:=lamp_ground+Vector2(0,-47)
		player.reaching=false
		player.raised=1
		var held:=hand_pos()
		if target_carry:
			lamp_visual=ground if u<0.48 else ground.lerp(held,smoothstep(0.48,0.9,u))
			player.reaching=true
			player.reach_world=transition_grip.lerp(ground-Vector2(0,58),smoothstep(0,0.43,u)) if u<0.48 else lamp_visual-Vector2(0,58)
		else:
			lamp_visual=transition_from.lerp(ground,smoothstep(0,0.55,u))
			player.reaching=u<0.58
			player.reach_world=lamp_visual-Vector2(0,58)
			player.raised=1.0-smoothstep(0.58,0.95,u)
		if transition>=1.15:
			carrying=target_carry
			transition=-1
			player.bend=0
			player.reaching=false
			player.raised=1 if carrying else 0
			save_game()
	elif transition<0:
		player.raised=1 if carrying else 0
		if carrying:
			lamp_ground=player.position
			lamp_visual=hand_pos()
		else:lamp_visual=lamp_ground+Vector2(0,-47)
	if scare>=0 and not paused:
		scare+=delta
		if scare>3.2:
			scare=-1
			show_block(scare_key)
	if operating>=0 and not paused:
		operating+=delta
		if operating>=1.6:
			operating=-1
			inspect=-1
			var key: String=objects[pending_index][10]
			if key in ["frame","mirror","final"]:
				scare=0
				scare_key=key
				if scares and master:fx.pitch_scale=1;fx.play()
			else:show_block(key)
			save_game()
	player.speaking=voice.playing and not paused
	player.queue_redraw()
	shade.material.set_shader_parameter("lamp",lamp_visual/Vector2(1600,900))
	shade.material.set_shader_parameter("clock",t)
	shade.material.set_shader_parameter("warmth",0.6 if ending=="good" else 0.0)
	queue_redraw()
	ui.queue_redraw()

func notify(value: String) -> void:
	notice=value
	notice_time=5

func nearest() -> int:
	var best:=-1
	var dist:=140.0
	for i in range(objects.size()):
		if int(objects[i][2])!=room:continue
		var d: float=player.position.distance_to(props[i].position)
		if d<dist:best=i;dist=d
	return best

func interact() -> void:
	if player.position.x>1460:
		if room<2:change_room(room+1,Vector2(100,760))
		else:notify("这里通向河边。先查清门闩与录音。")
		return
	if player.position.x<130 and room>0:change_room(room-1,Vector2(1430,760));return
	var i:=nearest()
	if i<0:notify("靠近亮起名称的旧物，按 E 调查。");return
	if not unlocked(i):notify("先查看「"+str(objects[objective_index()][1])+"」。证据之间还缺一环。");return
	if done(i):show_block(objects[i][10]);return
	inspect=i
	selected=0

func solve(choice: int) -> bool:
	if inspect<0 or operating>=0:return false
	var i:=inspect
	if objects[i][0] in ["radio","recorder"]:
		if props[i].dark<8:notify("它在光下沉寂。退出调查，把灯放远，让它在暗处停留 8 秒。");return false
		if props[i].dark>=20:notify("侵蚀过深。带灯照亮它 3 秒，再短暂移开灯，等待回响。");return false
	selected=choice
	if choice!=int(objects[i][8]):
		notify("这个操作没有解释眼前的证据。按 J 可回看已发现的原文。")
		fx.pitch_scale=1.5
		return false
	flags[objects[i][0]]=true
	notice_time=0
	touch.play()
	operating=0
	pending_index=i
	return true

func show_block(key: String) -> void:
	block=key
	page=0
	play_voice()

func play_voice() -> void:
	voice.stop()
	if block=="" or not voice_on:return
	var path: String="res://assets/voice_v3/"+block+"_"+str(page)+".wav"
	if ResourceLoader.exists(path):voice.stream=load(path);voice.play()

func next_page() -> void:
	voice.stop()
	page+=1
	if page>=data.blocks[block].size():
		var previous:=block
		block=""
		page=0
		if previous=="final":mode="choice"
		elif previous in ["good","bad"]:ending=previous;mode="end"
		elif mode=="menu":mode="play"
		save_game()
	else:play_voice()

func choose_ending(good: bool) -> void:
	ending="good" if good else "bad"
	mode="play"
	show_block(ending)

func _input(ev: InputEvent) -> void:
	if ev is InputEventKey and ev.pressed and not ev.echo:
		var k: int=ev.physical_keycode
		if k==KEY_F11:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if DisplayServer.window_get_mode()==DisplayServer.WINDOW_MODE_FULLSCREEN else DisplayServer.WINDOW_MODE_FULLSCREEN)
		if k==KEY_ESCAPE:
			if operating>=0:paused=not paused
			elif inspect>=0:inspect=-1
			elif journal:journal=false
			elif mode=="play":paused=not paused;voice.stream_paused=paused;fx.stream_paused=paused
			return
		if mode=="menu":
			if k==KEY_ENTER:start()
			return
		if paused:return
		if journal:
			if k in [KEY_J,KEY_ESCAPE]:journal=false
			elif k==KEY_RIGHT:page=mini(page+1,data.blocks[journal_key].size()-1)
			elif k==KEY_LEFT:page=maxi(0,page-1)
			return
		if block!="":
			if k in [KEY_E,KEY_SPACE,KEY_ENTER]:next_page()
			elif k==KEY_LEFT:page=maxi(0,page-1);play_voice()
			return
		if scare>=0:return
		if inspect>=0:
			if k in [KEY_1,KEY_2,KEY_3]:solve(k-KEY_1)
			return
		if k==KEY_J and transition<0:journal=true;journal_key="intro";page=0
		elif k==KEY_SPACE and active():toggle_lamp()
		elif k==KEY_E and active():interact()
	if ev is InputEventMouseButton and ev.pressed and ev.button_index==MOUSE_BUTTON_LEFT:click(get_global_mouse_position())

func click(p: Vector2) -> void:
	if mode=="menu":
		if Rect2(120,440,350,60).has_point(p):start()
		elif Rect2(120,515,350,55).has_point(p):load_game()
		elif Rect2(120,590,440,40).has_point(p):scares=not scares;save_settings()
		elif Rect2(120,640,440,40).has_point(p):voice_on=not voice_on;save_settings()
		elif Rect2(500,710,160,45).has_point(p):play_voice_preview()
		elif Rect2(120,710,350,45).has_point(p):quit_game()
		return
	if operating>=0 and not paused:return
	if paused:
		if Rect2(600,310,400,55).has_point(p):paused=false;voice.stream_paused=false;fx.stream_paused=false
		elif Rect2(600,380,400,55).has_point(p):scares=not scares;save_settings()
		elif Rect2(600,450,400,55).has_point(p):voice_on=not voice_on;voice.stop();save_settings()
		elif Rect2(600,520,400,55).has_point(p):master=not master;save_settings()
		elif Rect2(600,590,400,55).has_point(p):save_game();paused=false;mode="menu";voice.stop()
		return
	if journal:
		var keys: Array=["intro"]
		for o in objects:
			if flags.get(o[0],false):keys.append(o[10])
		for i in range(keys.size()):
			if Rect2(130,190+i*39,280,36).has_point(p):journal_key=keys[i];page=0
		if Rect2(1210,746,180,45).has_point(p):page=mini(page+1,data.blocks[journal_key].size()-1)
		if Rect2(450,746,180,45).has_point(p):page=maxi(0,page-1)
		if Rect2(1300,113,100,45).has_point(p):journal=false
		return
	if block!="":
		if Rect2(1170,735,250,55).has_point(p):next_page()
		elif Rect2(195,735,180,55).has_point(p):page=maxi(0,page-1);play_voice()
		return
	if scare>=0:return
	if mode=="choice":
		if Rect2(340,560,920,65).has_point(p):choose_ending(true)
		elif Rect2(340,650,920,65).has_point(p):choose_ending(false)
		return
	if mode=="end":
		if Rect2(540,620,520,65).has_point(p):ending="";mode="choice"
		elif Rect2(540,710,520,65).has_point(p):mode="menu"
		return
	if inspect>=0:
		for n in range(3):
			if Rect2(850,380+n*90,590,65).has_point(p):solve(n)
		if Rect2(1300,150,120,50).has_point(p):inspect=-1
	elif Rect2(1330,28,220,50).has_point(p):journal=true;page=0

func save_game() -> void:
	if mode not in ["play","choice"]:return
	var f:=FileAccess.open("user://save_v2.json",FileAccess.WRITE)
	var saved_block: String=objects[pending_index][10] if operating>=0 else (scare_key if scare>=0 else block)
	f.store_string(JSON.stringify({"version":2,"flags":flags,"room":room,"x":player.position.x,"y":player.position.y,"carrying":carrying,"lx":lamp_ground.x,"ly":lamp_ground.y,"lamp_room":lamp_room,"block":saved_block,"page":0 if operating>=0 or scare>=0 else page,"choice":mode=="choice" or flags.get("final",false)}))

func play_voice_preview() -> void:
	var keys: Array=["intro_0","intro_2","good_3"]
	var path: String="res://assets/voice_v3/"+keys[preview_index]+".wav"
	voice.stop()
	voice.stream_paused=false
	if ResourceLoader.exists(path):voice.stream=load(path);voice.play();notify("女主配音试听 %d / 3 · 剧情关键台词使用同款新女声。" % (preview_index+1))
	preview_index=(preview_index+1)%3

func load_game() -> bool:
	if not FileAccess.file_exists("user://save_v2.json"):notify("还没有存档，请先开始新故事。");return false
	var s=JSON.parse_string(FileAccess.get_file_as_string("user://save_v2.json"))
	if not s is Dictionary or s.get("version",0)!=2:notify("存档无法读取，请开始新故事。");return false
	flags=s.flags
	carrying=true
	change_room(int(s.room),Vector2(s.x,s.y),false)
	carrying=s.carrying
	lamp_ground=Vector2(s.lx,s.ly)
	lamp_room=int(s.lamp_room)
	mode="choice" if s.choice else "play"
	paused=false
	journal=false
	inspect=-1
	scare=-1
	transition=-1
	operating=-1
	voice.stream_paused=false
	fx.stream_paused=false
	ending=""
	block=s.get("block","")
	page=int(s.get("page",0))
	if block!="":mode="play";page=mini(page,data.blocks[block].size()-1);play_voice()
	return true

func save_settings() -> void:
	AudioServer.set_bus_mute(0,not master)
	var f:=FileAccess.open("user://settings_v2.json",FileAccess.WRITE)
	f.store_string(JSON.stringify({"scares":scares,"voice":voice_on,"master":master}))

func load_settings() -> void:
	if FileAccess.file_exists("user://settings_v2.json"):
		var s=JSON.parse_string(FileAccess.get_file_as_string("user://settings_v2.json"))
		if s is Dictionary:scares=s.get("scares",true);voice_on=s.get("voice",true);master=s.get("master",true)
	AudioServer.set_bus_mute(0,not master)

func box(fill: Color,border: Color=Color.TRANSPARENT) -> StyleBoxFlat:
	var b:=StyleBoxFlat.new()
	b.bg_color=fill
	b.border_color=border
	b.set_border_width_all(1)
	b.set_corner_radius_all(5)
	return b

func label_on(node: Node2D,value: String,pos: Vector2,size: int=22,col: Color=PAPER) -> void:
	node.draw_string(font,pos,value,HORIZONTAL_ALIGNMENT_LEFT,-1,size,col)

func txt(value: String,p: Vector2,size: int=22,col: Color=PAPER) -> void:
	label_on(canvas,value,p,size,col)

func paragraph(value: String,p: Vector2,width: float,size: int=26,col: Color=PAPER) -> void:
	var line:=""
	var y:=p.y
	for c in value:
		if c=="\n" or font.get_string_size(line+c,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x>width:
			txt(line,Vector2(p.x,y),size,col)
			y+=size+18
			line="" if c=="\n" else c
		else:line+=c
	if line!="":txt(line,Vector2(p.x,y),size,col)

func button(value: String,r: Rect2,primary: bool=false) -> void:
	canvas.draw_style_box(box(Color("263236") if r.has_point(get_global_mouse_position()) else Color("122027"),GOLD if primary else Color("57615b")),r)
	var sz:=20 if value.length()<32 else 17
	txt(value,r.position+Vector2(22,r.size.y/2+7),sz,GOLD if primary else PAPER)

func lamp_draw(p: Vector2,scale_: float=1.0) -> void:
	canvas.draw_set_transform(p,sin(player.step)*0.04 if player.moving and carrying else sin(t*1.3)*0.008,Vector2.ONE*scale_)
	for n in range(18,0,-1):canvas.draw_circle(Vector2(0,10),n*7,Color(1,0.62,0.18,0.004))
	canvas.draw_texture_rect(lantern,Rect2(-27,-58,54,105),false,Color(1,0.98+sin(t*9)*0.015,0.95,1))
	canvas.draw_circle(Vector2(0,0),3+sin(t*11)*0.4,Color(1,0.82,0.4,0.35))
	canvas.draw_set_transform(Vector2.ZERO)

func _draw() -> void:
	canvas=self
	if lamp_room==room or carrying:lamp_draw(lamp_visual,1)
	# Animated rain and illuminated dust are part of the room, not interface overlays.
	for n in range(50):
		var p:=Vector2(1100+fmod(n*51.3,400),120+fmod(n*31+t*155,330))
		if room==2:p.x-=800
		draw_line(p,p+Vector2(-2,12),Color(0.6,0.75,0.8,0.17),1)
	if mode=="play":
		for side in [0,1]:
			if (side==0 and room>0) or (side==1 and room<2):
				var x:=65 if side==0 else 1450
				label_on(self,"E ← 返回" if side==0 else "前往 → E",Vector2(x,740),18,GOLD)

func draw_overlay() -> void:
	canvas=ui
	if mode=="menu":
		canvas.draw_rect(Rect2(0,0,660,900),Color(0.02,0.04,0.05,0.92))
		txt("一部关于声音、隐瞒与告别的悬疑故事",Vector2(120,155),18,GOLD)
		txt("最后一盏灯",Vector2(115,270),66)
		txt("没有寄出的第二封信",Vector2(122,325),27,GOLD)
		paragraph("她的声音回来了。\n可那句话，她从未说过。",Vector2(122,380),470,23,DIM)
		button("开始新故事",Rect2(120,440,350,60),true)
		button("继续调查",Rect2(120,515,350,55))
		txt("惊吓效果："+("开启" if scares else "关闭")+"  [点击切换]",Vector2(122,618),20,DIM)
		txt("中文关键配音："+("开启" if voice_on else "关闭"),Vector2(122,668),20,DIM)
		button("离开旧屋",Rect2(120,710,350,45))
		button("台词试听",Rect2(500,710,160,45))
		txt("WASD 移动 / 空格提放灯 / E 调查 / J 手记",Vector2(120,820),17,GOLD)
	elif mode=="choice":
		veil()
		txt("它重复了我的问题。",Vector2(480,270),42)
		paragraph("门外的声音很熟悉。可是它没有回答，那天河堤上只有我们知道的事。",Vector2(350,360),900,27)
		button("把灯留在门内，拒绝开门。",Rect2(340,560,920,65),true)
		button("也许她只是忘了。提灯开门。",Rect2(340,650,920,65))
	elif mode=="end":
		veil()
		txt("天亮以后" if ending=="good" else "还有人在等",Vector2(580,310),52,GOLD)
		paragraph("照片里，三个人都在。" if ending=="good" else "一处轻微的剪接之后：我在家等你。",Vector2(500,420),650,28)
		button("返回最终选择 · 查看另一个结局",Rect2(540,620,520,65),true)
		button("回到标题",Rect2(540,710,520,65))
	else:
		canvas.draw_rect(Rect2(0,0,1600,108),Color(0.015,0.03,0.04,0.93))
		txt("最后一盏灯",Vector2(45,48),27)
		txt(["第一幕 · 她留下的声音","第二幕 · 被删掉的人","第三幕 · 那晚是谁开的门"][room],Vector2(45,80),16,GOLD)
		txt(hint(),Vector2(460,48),23)
		txt("已收集证据 %d / 12 · 可在手记回看原文" % flags.size(),Vector2(460,80),16,DIM)
		button("J 证据手记",Rect2(1330,28,220,50))
		canvas.draw_rect(Rect2(0,844,1600,56),Color(0.015,0.03,0.04,0.94))
		txt("W/S 前后  A/D 左右   空格 提放灯   E 调查   J 手记   ESC 暂停   F11 全屏",Vector2(40,879),17,DIM)
		txt("提灯中" if carrying else "灯已放下",Vector2(1420,879),18,GOLD)
	if inspect>=0:draw_inspector()
	if block!="":draw_dialogue(block)
	if journal:draw_journal()
	if scare>=0:draw_scare()
	if paused:draw_pause()
	if notice_time>0:
		canvas.draw_style_box(box(Color(0.06,0.09,0.1,0.97),GOLD),Rect2(300,115,1000,60))
		paragraph(notice,Vector2(325,153),950,19)

func veil() -> void:
	canvas.draw_rect(Rect2(0,0,1600,900),Color(0.015,0.025,0.035,0.88))

func draw_dialogue(key: String) -> void:
	canvas.draw_rect(Rect2(0,0,1600,900),Color(0,0,0,0.35))
	canvas.draw_style_box(box(Color(0.035,0.055,0.067,0.98),Color("7b715a")),Rect2(160,470,1280,345))
	txt("林晚 · "+("独白" if not key in ["mailbox","diary"] else "阅读与回忆"),Vector2(200,515),23,GOLD)
	paragraph(str(data.blocks[key][page]),Vector2(200,565),1195,24 if str(data.blocks[key][page]).length()>125 else 26)
	button("← 上一页",Rect2(195,735,180,55))
	txt("%d / %d   ·   %s" % [page+1,data.blocks[key].size(),"正在配音" if voice.playing else "E / 空格继续"],Vector2(650,770),17,DIM)
	button("继续 →",Rect2(1170,735,250,55),true)

func draw_inspector() -> void:
	veil()
	var o: Array=objects[inspect]
	txt(o[1],Vector2(180,205),38,GOLD)
	button("返回 ESC",Rect2(1300,150,120,50))
	canvas.draw_style_box(box(Color("17282d"),Color("5a6256")),Rect2(180,260,580,470))
	# The close-up uses the same animated prop; the operation changes its pose.
	lamp_draw(Vector2(470,460),2.5) if o[0]=="final" else draw_detail(o[0],selected)
	paragraph(o[6],Vector2(850,300),580,25)
	if o[0] in ["radio","recorder"]:
		txt("回响：%.1f / 20 秒 · 有效区间 8～20 秒" % props[inspect].dark,Vector2(850,347),17,GOLD)
	for n in range(3):button(str(n+1)+"  "+str(o[7][n]),Rect2(850,380+n*90,590,65),selected==n)
	paragraph("操作会改变物件的状态。\n完成后可在场景中看到持续反应，\n并在手记里重读所有证据。",Vector2(850,730),580,18,DIM)

func draw_detail(kind: String,value: int) -> void:
	var prop=props[inspect]
	var tex: Texture2D=prop.texture
	var aspect:=float(tex.get_width())/float(tex.get_height())
	var size_:=Vector2(400.0,400.0/aspect)
	if size_.y>360:size_*=360.0/size_.y
	var progress:=clampf(operating/1.6,0,1) if operating>=0 else 0.0
	var offset:=Vector2(0,progress*45 if kind=='drawer' else 0)
	var turn:=sin(progress*PI)*0.28 if kind in ['diary','mailbox','frame'] else 0.0
	canvas.draw_set_transform(Vector2(470,470)+offset,turn+(sin(t)*0.015 if kind in ['mirror','frame'] else 0))
	canvas.draw_texture_rect(tex,Rect2(-size_/2,size_),false)
	canvas.draw_set_transform(Vector2.ZERO)
	if kind in ['radio','recorder','music']:
		for n in range(18):canvas.draw_line(Vector2(290+n*20,650),Vector2(290+n*20,650-sin(t*7+n)*10*(value+1)),GOLD,2)
		txt(['88.0','94.6','106.2'][value] if kind=='radio' else '转轴正在响应操作',Vector2(360,700),24,GOLD)
	elif kind=='clock':txt(['21:17','22:17','22:07'][value],Vector2(390,700),28,GOLD)
	elif kind=='drawer':txt(['0716','1017','2217'][value],Vector2(390,700),28,GOLD)
	else:txt('观察细节，再选择操作',Vector2(330,700),22,GOLD)
	if operating>=0:
		canvas.draw_line(Vector2(270,725),Vector2(270+400*progress,725),GOLD,3)
		txt('正在'+str(objects[inspect][5])+'……',Vector2(340,755),20,GOLD)

func draw_journal() -> void:
	veil()
	txt("证据手记 · 原文与疑点",Vector2(130,140),32,GOLD)
	button("关闭 J",Rect2(1300,113,100,45))
	var keys: Array=["intro"]
	var names: Array=["包裹与自己的声音"]
	for o in objects:
		if flags.get(o[0],false):keys.append(o[10]);names.append(o[1])
	for i in range(keys.size()):button(names[i],Rect2(130,190+i*39,280,36),keys[i]==journal_key)
	canvas.draw_style_box(box(Color("18262b"),Color("6a6756")),Rect2(445,190,955,535))
	paragraph(data.blocks[journal_key][page],Vector2(480,250),875,26)
	if data.has("facts") and data.facts.has(journal_key):paragraph(data.facts[journal_key],Vector2(480,570),875,20,GOLD)
	txt("第 %d / %d 页 · 原文按发现顺序保存" % [page+1,data.blocks[journal_key].size()],Vector2(700,700),17,DIM)
	button("← 上一页",Rect2(450,746,180,45))
	button("下一页 →",Rect2(1210,746,180,45))
	txt("当前调查方向："+hint(),Vector2(450,840),19,GOLD)

func draw_scare() -> void:
	veil()
	if scare<1.7:
		paragraph("倒影没有停下来……" if scare_key=="mirror" else "那个声音，离我更近了。",Vector2(570,430),650,28)
	elif scares and scare<2.5:
		var grow:=lerpf(0.75,1.35,(scare-1.7)/0.8)
		var sz:=Vector2(1400,940)*grow
		canvas.draw_texture_rect(haunt,Rect2(Vector2(800,470)-sz/2+Vector2(sin(t*97)*14,cos(t*81)*9),sz),false)
	else:paragraph("我举起灯。它退了回去。",Vector2(570,460),650,28)

func draw_pause() -> void:
	veil()
	txt("让往事等一会儿",Vector2(600,230),38,GOLD)
	button("继续调查",Rect2(600,310,400,55),true)
	button("惊吓效果："+("开启" if scares else "关闭"),Rect2(600,380,400,55))
	button("关键配音："+("开启" if voice_on else "关闭"),Rect2(600,450,400,55))
	button("全部声音："+("开启" if master else "关闭"),Rect2(600,520,400,55))
	button("保存并返回标题",Rect2(600,590,400,55))
