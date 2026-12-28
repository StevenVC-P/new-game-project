class_name Credits
extends RefCounted

# What the game is made with, and the notices those things ask to be shown: read from the engine itself, so they are
# always those of the version the game was built on.

const MADE: Array[String] = [
	"The maps and the plain signals were made for the game by programs written for it. The music was written with an AI model and is played by recordings of a real harp, cello and violas (VSCO 2 Community Edition, by Versilian Studios, given to everyone under CC0). The countryside, the town and most other sounds were made with an AI sound model (Stable Audio 3 small, by Stability AI, under its community licence). The painted scenes and the engravings were made with an AI picture model (FLUX.2 klein 4B, by Black Forest Labs, under the Apache 2.0 licence). Large parts of the game were written with the help of AI.",
	"It runs on the Godot Engine, made by Juan Linietsky, Ariel Manzur and its contributors, and given freely to everyone.",
]

# [{heading, lines}], as the realm's story is.
static func tell() -> Array[Dictionary]:
	var parts: Array[Dictionary] = [{"heading": str(ProjectSettings.get_setting("application/config/name", "")), "lines": ["Version %s" % ProjectSettings.get_setting("application/config/version", "?")]}, {"heading": "How it was made", "lines": MADE.duplicate()}]
	parts.append({"heading": "Godot Engine's licence", "lines": [Engine.get_license_text().strip_edges()]})
	var others: Array = []
	for work: Dictionary in Engine.get_copyright_info():
		var rows: Array[String] = []
		for part: Dictionary in work["parts"]:
			rows.append("%s. Licence: %s" % ["; ".join(part["copyright"]), part["license"]])
		others.append("%s: %s" % [work["name"], " ".join(rows)])
	parts.append({"heading": "Other work inside the engine", "lines": others})
	var licences: Dictionary = Engine.get_license_info()
	for named: String in licences:
		parts.append({"heading": named, "lines": [str(licences[named]).strip_edges()]})
	return parts
