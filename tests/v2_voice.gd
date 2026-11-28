extends SceneTree
var failures:=0
func check(ok: bool,message: String) -> void:
	if not ok:failures+=1;printerr("FAIL "+message)
func _initialize() -> void:call_deferred("run")
func run() -> void:
	var game=load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.voice_on=true
	game.show_block("intro")
	check(game.voice.playing,"opening voice plays")
	check(game.voice.stream!=null and "voice_v3" in game.voice.stream.resource_path,"opening uses replacement voice set")
	var first: String=game.voice.stream.resource_path if game.voice.stream else ""
	game.next_page()
	check(game.voice.playing and game.voice.stream!=null and game.voice.stream.resource_path!=first,"skipping replaces voice")
	game.voice_on=false
	game.next_page()
	check(not game.voice.playing,"disabled voice does not play")
	for i in range(3):
		game.play_voice_preview()
		check(game.voice.playing,"expressive preview plays")
	var lines=JSON.parse_string(FileAccess.get_file_as_string("res://data/voice_lines.json"))
	for key in lines:
		var path: String="res://assets/voice_v3/"+key+".wav"
		check(ResourceLoader.exists(path),"missing voice: "+key)
		if not ResourceLoader.exists(path):continue
		var stream: AudioStream=load(path)
		check(stream.get_length()>0.4,"invalid voice length: "+key)
	print("PASS: ",lines.size()," voice files, playback, skip and mute")
	game.queue_free()
	await process_frame
	quit(failures)
