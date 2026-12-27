extends SceneTree

# The painted scenes (ScenePictures): every people the player can lead and every size a town reaches has one, all of
# one shape; a new size is pictured for a while and then not; the panel lays the picture out in its own shape.

var failure_count: int = 0

func _init() -> void:
	call_deferred("run_all")

func run_all() -> void:
	for kind: String in FoundingCompany.KINDS:
		check_picture(ScenePictures.name_company(kind))
	for stage: int in range(SettlementStage.HAMLET, SettlementStage.GREAT_CITY + 1):
		check_picture(ScenePictures.name_stage(stage))
	_check(ScenePictures.get_picture("no_such_scene") == null, "a missing picture is no picture, not an error")

	var city: City = City.new()
	var settlement: SettlementStage = city.settlement
	_check(ScenePictures.get_stage_block(settlement, 0).is_empty(), "a founding camp isn't pictured")
	settlement.stage = SettlementStage.HAMLET
	settlement.stage_days = [0, 40, -1] as Array[int]
	var block: Dictionary = ScenePictures.get_stage_block(settlement, 45)
	_check(str(block.get("name", "")) == "stage_1", "a new hamlet is pictured")
	_check(ScenePictures.get_stage_block(settlement, 41 + ScenePictures.STAGE_SHOWN_DAYS).is_empty(), "and after a while it is old news")
	settlement.stage = SettlementStage.TOWN
	_check(ScenePictures.get_stage_block(settlement, 45).is_empty(), "a stage with no day recorded isn't pictured")
	var laid: Dictionary = SidebarPainter.new().layout([block], 0.0, 0.0, 264.0, {})
	var rect: Rect2 = laid["prims"][0]["rect"]
	_check(absf(rect.size.y / rect.size.x - ScenePictures.SHAPE) < 0.01 and float(laid["height"]) > rect.size.y, "the panel keeps the picture's shape")

	if failure_count > 0:
		push_error("Scene pictures validation failed: %d failure(s)" % failure_count)
		quit(1)
		return
	print("Scene pictures validation passed.")
	quit()

func check_picture(name: String) -> void:
	var picture: Texture2D = ScenePictures.get_picture(name)
	_check(picture != null, "there is a picture for %s" % name)
	if picture != null:
		_check(absf(float(picture.get_height()) / picture.get_width() - ScenePictures.SHAPE) < 0.01, "%s has the common shape" % name)

func _check(ok: bool, message: String) -> void:
	if not ok:
		failure_count += 1
		push_error(message)
