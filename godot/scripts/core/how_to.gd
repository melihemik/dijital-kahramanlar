class_name HowTo
## İlk girişte gösterilen öğreticinin adımları: [canlandırma, resimler]. Her adımın cümlesi
## lines.json içindeki <oyun>_how_<sıra> anahtarıdır. Canlandırmaları HowToStage çizer.

const STEPS := {
	"balloon": [["tap", ["tease"]], ["skip", ["love"]]],
	"worm": [["stick", ["g_worm", "activity", "book"]], ["choose", ["activity", "tablet"]]],
	"bridge": [["choose", ["password", "insult", "megaphone"]], ["press", ["speaker"]]],
	"cup": [["cups", ["watch"]], ["cups", ["find"]]],
	"match": [["cards", ["love", "love"]], ["cards", ["love", "robot"]]],
	"maze": [["stick", ["hero", "coin", "coin"]], ["stick", ["hero", "shield", "virus"]], ["chase", ["hero", "virus"]]],
	"puzzle": [["press", ["picture"]], ["drag", ["g_puzzle", "picture"]]],
	"doctor": [["choose", ["cloth", "plug", "tablet"]], ["rub", ["cloth", "tablet"]]],
	"trap": [["tap", ["phishing"]], ["skip", ["love"]]],
	"secret": [["drag", ["password", "g_secret"]], ["drag", ["icecream", "megaphone"]]],
	"tower": [["stack", [3]], ["skip", ["birthday"]]],
	"door": [["look", ["cat", "robot", "child"]], ["answer", ["cat", true]], ["answer", ["stranger", false]]],
	"dance": [["pads", ["watch"]], ["pads", ["copy"]]],
	"photo": [["spot", ["look"]], ["spot", ["find"]]],
}


static func of(game_id: String) -> Array:
	return STEPS.get(game_id, [])


static func line(game_id: String, step: int) -> String:
	return "%s_how_%d" % [game_id, step + 1]
