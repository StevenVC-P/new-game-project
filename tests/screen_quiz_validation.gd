extends SceneTree

# The questions put to someone playing by pictures alone (tests/visual/screen_quiz.gd, docs/SCREEN_QUESTIONS.md): every one
# has a truth in a saved game, the town's bar at the top tells the same, and answers are marked fairly.

const ScreenQuiz = preload("res://tests/visual/screen_quiz.gd")
const SAVES: Array[String] = ["res://tests/old_saves/2026-12-26_first_year.save", "res://tests/old_saves/2026-12-31_second_generation.save"]

var failure_count: int = 0

func _init() -> void:
	call_deferred("run")

func _check(ok: bool, message: String) -> void:
	if not ok:
		failure_count += 1
		push_error("FAILED: " + message)

func run() -> void:
	check_marking()
	for path: String in SAVES:
		check_truths(path)
	if failure_count > 0:
		push_error("Screen quiz validation failed: %d failure(s)" % failure_count)
		quit(1)
		return
	print("Screen quiz validation passed.")
	quit()

func check_marking() -> void:
	var count: Dictionary = {"is": 1204}
	_check(ScreenQuiz.mark(ScreenQuiz.NUMBER, "1,204 people", count) == ScreenQuiz.RIGHT, "a number may have its comma and its words")
	_check(ScreenQuiz.mark(ScreenQuiz.NUMBER, "1203", count) == ScreenQuiz.WRONG, "one off is wrong where the screen gives the number")
	_check(ScreenQuiz.mark(ScreenQuiz.NUMBER, "41", {"is": 40, "within": 1}) == ScreenQuiz.RIGHT, "a rounded figure may be one off")
	_check(ScreenQuiz.mark(ScreenQuiz.NUMBER, "unknown", count) == ScreenQuiz.UNKNOWN, "not knowing is not being wrong")
	_check(ScreenQuiz.find_fault(ScreenQuiz.NUMBER, "9 or 12") != "", "two numbers are no answer")
	_check(ScreenQuiz.find_fault(ScreenQuiz.NUMBER, "9 families") == "", "one number is")
	_check(ScreenQuiz.find_fault(ScreenQuiz.YES_NO, "maybe") != "", "yes or no means that")
	_check(ScreenQuiz.mark(ScreenQuiz.WORD, "spring or summer", {"is": "spring"}) == ScreenQuiz.WRONG, "naming two is naming neither")
	_check(ScreenQuiz.mark(ScreenQuiz.WORD, "A tent", {"is": "tent"}) == ScreenQuiz.RIGHT, "small words and capitals don't matter")
	var leavers: Dictionary = {"is": "Alder Thorne", "also": ["Maud Reed"]}
	_check(ScreenQuiz.mark(ScreenQuiz.NAME, "the Reed family", leavers) == ScreenQuiz.RIGHT, "any of them will do, by half the name")
	_check(ScreenQuiz.mark(ScreenQuiz.NAME, "Maud Thorne", leavers) == ScreenQuiz.WRONG, "but not a mixture of two")

func check_truths(path: String) -> void:
	var name: String = path.get_file()
	var state: Dictionary = SaveStore.new().read_state(path)
	var town: int = maxi(0, int(state["selected_city_index"]))
	var saved: Dictionary = ScreenQuiz.read_save(state, town)
	var city: City = saved["city"]
	var people: int = 0
	for household: Dictionary in state["cities"][town]["households"]:
		people += int(household["total_population"])
	_check(people > 0 and int(ScreenQuiz.get_truth("people", saved)["is"]) == people, "%s: everyone is counted (%d)" % [name, people])
	# What the bar says must be what the questions hold true, or a player who reads it well is marked wrong.
	var chips: Dictionary = {}
	for chip: Dictionary in TownStatusBar.get_chips(city):
		chips[chip["icon"]] = str(chip.get("long", chip["text"]))
	var bar: Array[float] = ScreenQuiz.get_numbers(chips["people"])
	_check(bar == [float(ScreenQuiz.get_truth("families", saved)["is"]), float(people)], "%s: the bar counts the same families and people" % name)
	_check(ScreenQuiz.get_numbers(chips["food"]) == [float(ScreenQuiz.get_truth("food_days", saved)["is"])], "%s: and the same days of food" % name)
	_check(ScreenQuiz.get_numbers(chips["labor"])[0] == float(ScreenQuiz.get_truth("at_work", saved)["is"]), "%s: and the same hands at work" % name)
	# Every question is asked once before any is asked twice, and what is asked can be marked.
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 5
	var asked: Dictionary = {}
	var fitting: int = ScreenQuiz.QUESTIONS.filter(func(question: Dictionary) -> bool: return not ScreenQuiz.get_truth(question["id"], saved, city.households[0].id).is_empty()).size()
	_check(fitting >= 15, "%s: there is plenty to ask (%d)" % [name, fitting])
	for _turn: int in fitting:
		var question: Dictionary = ScreenQuiz.choose(saved, asked, rng)
		asked[question["id"]] = int(asked.get(question["id"], 0)) + 1
		var truth: Dictionary = ScreenQuiz.get_truth(question["id"], saved, question["family"])
		_check(not str(question["ask"]).contains("{"), "%s: %s is asked in full" % [name, question["id"]])
		_check(ScreenQuiz.find_fault(question["form"], str(truth["is"])) == "" and ScreenQuiz.mark(question["form"], str(truth["is"]), truth) == ScreenQuiz.RIGHT, "%s: the truth of %s is marked right" % [name, question["id"]])
	_check(asked.size() == fitting, "%s: each is asked before any is asked again" % name)
	print("%s: %d questions fit it" % [name, fitting])
