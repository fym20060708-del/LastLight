extends SceneTree
var failed:=0
func check(ok: bool,label_: String) -> void:
	if not ok:failed+=1;printerr("FAIL "+label_)
func _initialize() -> void:
	var manifest=JSON.parse_string(FileAccess.get_file_as_string("res://data/voice_manifest.json"))
	check(manifest is Dictionary and manifest.get("count",0)==53,"53 new voices manifest")
	if manifest is Dictionary:
		for key in manifest.records:
			var path: String="res://assets/voice_v3/"+key+".wav"
			check(ResourceLoader.exists(path),"packed new voice "+key)
			if ResourceLoader.exists(path):
				var clip: AudioStream=load(path)
				check(absf(clip.get_length()-manifest.records[key].seconds)<0.02,"packed voice duration "+key)
	check(not ResourceLoader.exists("res://assets/voice/intro_0.wav"),"old voice excluded")
	check(ResourceLoader.exists("res://src/actor_v3.gd"),"fixed actor packed")
	check(ResourceLoader.exists("res://main.tscn"),"game scene packed")
	print("Package verification failures: ",failed)
	quit(failed)
