extends SceneTree
var game
func _initialize() -> void:call_deferred("run")
func shot(name_: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://build/"+name_+".png")
func run() -> void:
	game=load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.mode="play"
	game.flags={"radio":true,"clock":true,"frame":true}
	game.change_room(1,Vector2(630,760),false)
	game.player.moving=true
	game.player.step=PI/2
	game.lamp_ground=game.player.position
	game.lamp_visual=game.hand_pos()
	game.shade.material.set_shader_parameter("lamp",game.lamp_visual/Vector2(1600,900))
	game.set_process(false)
	game.queue_redraw()
	game.player.queue_redraw()
	game.ui.queue_redraw()
	await shot("v2-walk-a")
	game.player.step=3*PI/2
	game.player.queue_redraw()
	await shot("v2-walk-b")
	game.carrying=false
	game.player.raised=0
	game.player.moving=false
	game.lamp_ground=Vector2(720,760)
	game.lamp_visual=game.lamp_ground+Vector2(0,-25)
	game.shade.material.set_shader_parameter("lamp",game.lamp_visual/Vector2(1600,900))
	game.player.queue_redraw()
	game.queue_redraw()
	await shot("v2-lamp-down")
	game.show_block("diary")
	game.page=2
	game.ui.queue_redraw()
	await shot("v2-story")
	game.queue_free()
	await process_frame
	quit()
