extends SceneTree
var g
var failed:=0
func check(ok: bool,label_: String) -> void:
	print(("PASS " if ok else "FAIL ")+label_)
	if not ok:failed+=1
func dismiss() -> void:
	while g.block!="":g.next_page()
func _initialize() -> void:call_deferred("run")
func run() -> void:
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	await process_frame
	g.voice_on=false
	g.start()
	dismiss()
	check(g.objects.size()==12,"12 evidence objects loaded")
	var p: Vector2=g.player.position
	g.move_actor(Vector2(0,-1),0.2)
	check(g.player.position.y<p.y,"W moves into room")
	g.move_actor(Vector2(0,1),0.2)
	check(g.player.position.y>p.y-1,"S moves toward camera")
	g.player.position=Vector2(300,700)
	g.move_actor(Vector2(0,-1),0.2)
	check(g.player.position.y>=677,"furniture blocks actor")
	g.player.position=Vector2(780,760)
	g.inspect=0
	g.notice_time=0
	g.props[0].dark=0
	check(not g.solve(1),"radio cannot be operated before dark echo")
	g.props[0].dark=20
	check(not g.solve(1),"over-corrupted radio needs light recovery")
	g.inspect=-1
	g.toggle_lamp()
	g._process(1.16)
	check(not g.carrying and g.player.raised==0,"placing lamp lowers hand")
	check(not g.change_room(1,Vector2(100,760)),"locked room cannot be entered")
	g.toggle_lamp()
	g._process(1.16)
	check(g.carrying and g.player.raised==1,"retrieving lamp raises hand")
	for i in range(g.objects.size()):
		var row: Array=g.objects[i]
		if int(row[2])!=g.room:
			check(g.change_room(int(row[2]),Vector2(100,760)),"chapter gate opens from evidence")
		g.player.position=Vector2(row[3],700)
		g.interact()
		g.props[i].dark=8
		check(g.inspect==i,"object reachable: "+str(row[0]))
		var wrong: int=(int(row[8])+1)%3
		check(not g.solve(wrong) and not g.done(i),"incorrect operation preserves evidence: "+str(row[0]))
		check(g.solve(int(row[8])),"correct operation changes state: "+str(row[0]))
		g._process(1.7)
		if g.scare>=0:
			g.paused=true
			g._process(1)
			check(g.scare==0,"pause freezes major scare")
			g.paused=false
			g._process(3.3)
		dismiss()
	check(g.mode=="choice","all evidence leads to informed choice")
	g.save_game()
	g.choose_ending(true)
	dismiss()
	check(g.mode=="end" and g.ending=="good","good ending completes")
	g.mode="choice"
	g.choose_ending(false)
	dismiss()
	check(g.mode=="end" and g.ending=="bad","bad ending completes")
	check(g.load_game() and g.flags.size()==12 and g.mode=="choice","checkpoint restores final choice")
	g.mode="play"
	g.block=""
	g.flags={}
	g.room=0
	g.carrying=false
	g.lamp_room=0
	g.lamp_ground=Vector2(800,760)
	g.flags.frame=true
	check(not g.change_room(1,Vector2(100,760)),"cannot abandon unique lamp across rooms")
	g.carrying=true
	g.player.position=Vector2(800,760)
	g.room=0
	g.change_room(0,g.player.position,false)
	g.inspect=0
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://build/v2-inspector.png")
	g.inspect=-1
	g.flags={"radio":true,"clock":true,"frame":true}
	g.change_room(1,Vector2(650,760),false)
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://build/v2-bedroom.png")
	g.queue_free()
	await process_frame
	quit(failed)
