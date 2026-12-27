class_name ScenePictures
extends RefCounted

# The painted scenes: one for each people the player can lead (FoundingCompany.KINDS) and one for each size a town
# reaches (SettlementStage). They only show what the words beside them say; nothing in play reads them. How each was
# made, so it can be made again: assets/scenes/RECIPES.md.

const FOLDER: String = "res://assets/scenes/"
# Height against width, the same for all.
const SHAPE: float = 304.0 / 880.0
# Days a town's new size stays pictured at the top of its panel.
const STAGE_SHOWN_DAYS: int = 30

static var _loaded: Dictionary = {}

static func name_company(kind: String) -> String:
	return "company_" + kind

static func name_stage(stage: int) -> String:
	return "stage_%d" % stage

# The picture by name, null where there is none. Drawing only: the pages say a name and never load.
static func get_picture(name: String) -> Texture2D:
	if not _loaded.has(name):
		var path: String = FOLDER + name + ".jpg"
		_loaded[name] = load(path) as Texture2D if ResourceLoader.exists(path) else null
	return _loaded[name]

# The side panel's picture of the size the town has just reached, {} once that is old news or while it is a camp.
static func get_stage_block(settlement: SettlementStage, day: int) -> Dictionary:
	if settlement.stage <= SettlementStage.CAMP or settlement.stage >= settlement.stage_days.size():
		return {}
	var since: int = day - settlement.stage_days[settlement.stage]
	if settlement.stage_days[settlement.stage] < 0 or since > STAGE_SHOWN_DAYS:
		return {}
	return {"kind": "picture", "name": name_stage(settlement.stage)}
