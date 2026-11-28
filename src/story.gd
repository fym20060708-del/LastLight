class_name LampStory
extends RefCounted

const LIGHT_RADIUS := 245.0
const CORRUPT_AT := 8.0
const FAIL_AT := 20.0
const RECOVER_TIME := 3.0
const POSITIONS := [290.0, 800.0, 1310.0]
var darkness: Array[float] = [0.0, 0.0, 0.0]
var recovery: Array[float] = [0.0, 0.0, 0.0]
var clues: Array[bool] = [false, false, false]
var scare_seen := false

func tick(delta: float, lamp_x: float) -> void:
	for i in range(3):
		if absf(POSITIONS[i] - lamp_x) <= LIGHT_RADIUS:
			recovery[i] += delta
			if recovery[i] >= RECOVER_TIME:
				darkness[i] = 0.0
		else:
			recovery[i] = 0.0
			darkness[i] = minf(FAIL_AT, darkness[i] + delta)

func state(i: int) -> int:
	if darkness[i] >= FAIL_AT:
		return 2
	return 1 if darkness[i] >= CORRUPT_AT else 0

func investigate(i: int) -> String:
	if clues[i]:
		return "repeat"
	if i > 0 and not clues[i - 1]:
		return "locked"
	if state(i) == 2:
		return "failed"
	if state(i) == 0:
		return "normal"
	clues[i] = true
	if i == 1 and not scare_seen:
		scare_seen = true
		return "scare"
	return "clue"

func complete() -> bool:
	return clues[0] and clues[1] and clues[2]
