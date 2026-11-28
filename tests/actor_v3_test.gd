extends SceneTree
var game
var failures:=0
func check(ok: bool,label_: String) -> void:
	if not ok:failures+=1;printerr("FAIL "+label_)
func _initialize() -> void:call_deferred("run")
func frame(path: String) -> void:
	game.player.queue_redraw()
	game.queue_redraw()
	game.ui.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(path)
func run() -> void:
	game=load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.mode="play"
	game.player.position=Vector2(780,780)
	game.player.scale=Vector2.ONE*1.25
	game.set_process(false)
	var a=game.player
	for facing in [1.0,-1.0]:
		a.face=facing
		for angle in [0.0,PI/2,PI,3*PI/2]:
			a.moving=true
			a.step=angle
			for b in [0.0,0.5,1.0]:
				a.bend=b
				var p: Dictionary=a.pose()
				check(absf(p.near_hip.distance_to(p.near_knee)-62)<0.1,"thigh connected")
				check(absf(p.near_knee.distance_to(p.near_foot)-62)<0.1,"shin connected")
				check(absf(p.shoulder.distance_to(p.elbow)-47)<0.1,"upper arm connected")
				check(absf(p.elbow.distance_to(p.hand)-51)<0.1,"forearm connected")
				check(p.near_foot.y>=-6.1 and p.near_foot.y<=0,"feet stay near floor")
		a.bend=0
		a.step=PI/2
		game.lamp_visual=game.hand_pos()
		await frame("res://build/v3-"+("right" if facing>0 else "left")+".png")
	a.moving=false
	a.face=1
	a.raised=1
	a.bend=0
	game.lamp_visual=game.hand_pos()
	game.transition=-1
	game.carrying=true
	game.toggle_lamp()
	for i in range(12):
		game._process(0.1)
		var p: Dictionary=a.pose()
		check(p.near_foot.y==0,"feet planted while placing lamp")
		if i<5:check(a.grip_global().distance_to(game.lamp_visual-Vector2(0,58))<1,"hand follows lantern until release")
		if i in [2,5,11]:await frame("res://build/v3-drop-"+str(i)+".png")
	check(not game.carrying and not a.reaching and a.raised==0,"released empty hand")
	game.toggle_lamp()
	for i in range(12):game._process(0.1)
	check(game.carrying and a.raised==1 and not a.reaching,"pickup returns coherent standing pose")
	print("Actor V3 checks failures: ",failures)
	game.queue_free()
	await process_frame
	quit(failures)
