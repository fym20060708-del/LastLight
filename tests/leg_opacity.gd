extends SceneTree
var failed:=0
func _initialize() -> void:call_deferred("run")
func run() -> void:
	var viewport:=SubViewport.new()
	viewport.size=Vector2i(400,400)
	viewport.transparent_bg=true
	viewport.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	var actor:=Node2D.new()
	actor.set_script(load("res://src/actor_v3.gd"))
	actor.position=Vector2(200,350)
	viewport.add_child(actor)
	await process_frame
	for facing in [-1.0,1.0]:
		actor.face=facing
		for phase in [0.0,PI/2,PI,3*PI/2]:
			actor.step=phase
			actor.moving=true
			for crouch in [0.0,0.5,1.0]:
				actor.bend=crouch
				actor.queue_redraw()
				await process_frame
				await RenderingServer.frame_post_draw
				var img:=viewport.get_texture().get_image()
				var pose: Dictionary=actor.pose()
				for prefix in ["near","far"]:
					var hip: Vector2=pose[prefix+"_hip"]
					var knee: Vector2=pose[prefix+"_knee"]
					var ankle: Vector2=pose[prefix+"_foot"]+Vector2(0,-10)
					for point in [hip.lerp(knee,0.8),knee,knee.lerp(ankle,0.15),knee.lerp(ankle,0.6)]:
						var pixel: Vector2=actor.position+actor.mirror()*point
						if img.get_pixel(int(pixel.x),int(pixel.y)).a<0.95:
							failed+=1
							printerr("FAIL transparent trouser seam ",facing," ",phase," ",crouch)
	actor.bend=0
	actor.moving=false
	actor.face=1
	actor.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	viewport.get_texture().get_image().save_png("res://build/v4-leg-closeup.png")
	print("Leg opacity regression failures: ",failed)
	viewport.queue_free()
	await process_frame
	quit(failed)
