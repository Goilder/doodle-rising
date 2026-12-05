extends RefCounted

enum Direction { LEFT, UP, RIGHT, DOWN }
enum Grade { PERFECT, GOOD, MISS }

const BPM := 90.0
const STEP := 30.0 / BPM
const PERFECT_WINDOW := 0.075
const GOOD_WINDOW := 0.150
const APPROACH_TIME := 1.65
const ARROWS := [Vector2.LEFT, Vector2.UP, Vector2.RIGHT, Vector2.DOWN]
const GRADE_NAMES := ["Perfect", "Good", "Miss"]

# Eight eighth notes per measure. The opening measure lets the player hear the pulse.
const MEASURES := [
	"........",
	"L.U.R.D.", "D.R.U.L.", "L.R.U.R.", "D.L.D.U.",
	"U.R.D.L.", "R.U.L.D.", "L.R.LU.R", "D.U.DR.L",
	"U.R.L.D.", "R.L.UR.D", "L.D.R.UL", "D.U.LR.U",
	"L.U.RD.L", "U.D.L.UR", "R.L.DU.R", "D.R.UL.D",
	"U.R.D.L.", "L.R.UD.L", "U.D.R...",
]

var note_times := PackedFloat64Array()
var directions := PackedInt32Array()
var grades := PackedInt32Array([0, 0, 0])
var next_note := 0
var combo := 0
var best_combo := 0
var score := 0
var last_grade := -1
var feedback_time := -INF


func _init() -> void:
	for bar in MEASURES.size():
		var measure: String = MEASURES[bar]
		for step in measure.length():
			var direction := "LURD".find(measure[step])
			if direction >= 0:
				note_times.append((bar * 8 + step) * STEP)
				directions.append(direction)


func advance(at: float) -> void:
	while next_note < note_times.size() and at > note_times[next_note] + GOOD_WINDOW:
		_judge(Grade.MISS, at)


func hit(direction: int, at: float) -> void:
	advance(at)
	if next_note == note_times.size():
		return
	var error := absf(at - note_times[next_note])
	if error > GOOD_WINDOW:
		return
	if directions[next_note] != direction:
		_judge(Grade.MISS, at)
	else:
		_judge(Grade.PERFECT if error <= PERFECT_WINDOW else Grade.GOOD, at)


func _judge(grade: Grade, at: float) -> void:
	grades[grade] += 1
	last_grade = grade
	feedback_time = at
	next_note += 1
	if grade == Grade.MISS:
		combo = 0
	else:
		combo += 1
		best_combo = maxi(best_combo, combo)
		score += 100 if grade == Grade.PERFECT else 60
