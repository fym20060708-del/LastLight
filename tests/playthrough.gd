extends SceneTree

var game
var failures := 0

func check(ok: bool, message: String) -> void:
	print(("PASS: " if ok else "FAIL: ")+message)
	if not ok: failures += 1

func press(key: int) -> void:
	var ev := InputEventKey.new()
	ev.physical_keycode = key
	ev.pressed = true
	game._input(ev)

func dismiss() -> void:
	while not game.dialogue.is_empty(): press(KEY_E)

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	check(game.mode == "menu", "starts at title")
	press(KEY_ENTER)
	check(game.mode == "playing" and not game.dialogue.is_empty(), "enter starts with tutorial")
	dismiss()
	press(KEY_SPACE)
	check(not game.carrying, "space places lantern")
	press(KEY_SPACE)
	check(game.carrying, "space retrieves nearby lantern")
	press(KEY_ESCAPE)
	var before: float = game.story.darkness[0]
	game._process(10.0)
	check(game.story.darkness[0] == before, "pause freezes device timer")
	press(KEY_ESCAPE)
	press(KEY_J)
	game._process(10.0)
	check(game.story.darkness[0] == before, "journal freezes device timer")
	press(KEY_J)
	game.player_x = 290.0
	game.carrying = false
	game.lamp_x = 800.0
	game._process(8.0)
	press(KEY_E)
	check(game.story.clues[0], "radio investigated through keyboard")
	dismiss()
	game.player_x = 800.0
	game.lamp_x = 290.0
	game._process(8.0)
	press(KEY_E)
	check(game.scare_time == 0.0 and game.story.clues[1], "photo begins single scare sequence")
	press(KEY_ESCAPE)
	game._process(1.0)
	check(game.scare_time == 0.0, "pause freezes scare")
	press(KEY_ESCAPE)
	game._process(3.0)
	check(not game.dialogue.is_empty() and game.scare_time < 0, "scare transitions to memory")
	dismiss()
	press(KEY_E)
	check(game.scare_time < 0.0, "repeat photo does not repeat scare")
	dismiss()
	game.player_x = 1310.0
	game.lamp_x = 1310.0
	game._process(3.0)
	game.lamp_x = 800.0
	game._process(8.0)
	press(KEY_E)
	check(game.story.complete(), "window letter completes memories")
	dismiss()
	game.player_x = 800.0
	game.carrying = true
	press(KEY_E)
	check(game.mode == "playing" and not game.dialogue.is_empty(), "ending requires placing lamp")
	dismiss()
	game.carrying = false
	game.lamp_x = 800.0
	press(KEY_E)
	check(game.mode == "ending", "placing lantern and saying goodbye reaches ending")
	game.start()
	check(not game.story.complete() and not game.story.scare_seen, "restart clears memories and scare")
	dismiss()
	game.scares = false
	game.story.clues[0] = true
	game.story.darkness[1] = 8.0
	game.player_x = 800.0
	press(KEY_E)
	game._process(3.0)
	check(game.story.clues[1] and not game.dialogue.is_empty(), "scares disabled retains photo memory")
	dismiss()
	game.mode = "menu"
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://build/title.png")
	game.queue_free()
	await process_frame
	quit(failures)
