extends SceneTree

const Story = preload("res://src/story.gd")
var failures := 0

func check(ok: bool, label: String) -> void:
	if not ok:
		printerr("FAIL: "+label)
		failures += 1
	else:
		print("PASS: "+label)

func _initialize() -> void:
	var s = Story.new()
	check(s.investigate(1) == "locked", "later clues require earlier memory")
	s.tick(8.0,800.0)
	check(s.state(0) == 1, "eight seconds unlocks echoes")
	check(s.investigate(0) == "clue", "radio memory can be collected")
	check(s.investigate(0) == "repeat", "memory remains available")
	s.tick(20.0,290.0)
	check(s.state(1) == 2, "twenty seconds disables device")
	check(s.investigate(1) == "failed", "disabled device cannot reveal clue")
	s.tick(2.9,800.0)
	check(s.state(1) == 2, "recovery requires full three seconds")
	s.tick(0.11,800.0)
	check(s.state(1) == 0, "light restores disabled device")
	s.tick(8.0,290.0)
	check(s.investigate(1) == "scare", "photo triggers story scare")
	check(s.investigate(1) == "repeat", "scare does not repeat")
	s.tick(3.0,1310.0)
	s.tick(8.0,800.0)
	check(s.investigate(2) == "clue" and s.complete(), "all memories permit ending")
	var reset = Story.new()
	check(not reset.complete() and not reset.scare_seen, "new run resets story")
	quit(failures)
