class_name QuestionBank
## Soru bankaları ve normalize yardımcıları (web sürümündeki App.jsx fonksiyonlarının karşılığı).

const GROUP_KEYS := ["A", "B"]
const WORM_VALUE_OPTIONS := [10, 20, 30]
const PUZZLE_DIFFICULTY_OPTIONS := [
	{"key": "easy", "label": "Basit 3x3", "cols": 3, "rows": 3},
	{"key": "medium", "label": "Orta 4x4", "cols": 4, "rows": 4},
	{"key": "hard", "label": "Zor 5x5", "cols": 5, "rows": 5},
]
const CUP_ICON_OPTIONS := [
	{"id": "wifi", "label": "Wi-Fi"},
	{"id": "globe", "label": "İnternet"},
	{"id": "computer", "label": "Bilgisayar"},
]
const MATCH_GROUP_POOL_SIZE := 20
const PUZZLE_IMAGE_POOLS := {
	"A": ["res://assets/images/puzzles/a1.png", "res://assets/images/puzzles/a2.png"],
	"B": ["res://assets/images/puzzles/b1.png", "res://assets/images/puzzles/b2.png"],
}

static var _json_cache := {}
static var _id_space_regex: RegEx
static var _id_strip_regex: RegEx


static func load_json(path: String) -> Variant:
	if _json_cache.has(path):
		return _json_cache[path]
	var parsed: Variant = null
	if FileAccess.file_exists(path):
		var text := FileAccess.get_file_as_string(path)
		parsed = JSON.parse_string(text)
	_json_cache[path] = parsed
	return parsed


static func as_dict(value: Variant) -> Dictionary:
	return value if value is Dictionary else {}


static func as_array(value: Variant) -> Array:
	return value if value is Array else []


static func as_number(value: Variant, fallback: float = 0.0) -> float:
	if value is float or value is int:
		return float(value)
	if value is String and String(value).is_valid_float():
		return String(value).to_float()
	return fallback


static func as_text(value: Variant) -> String:
	if value == null:
		return ""
	if value is String:
		return value
	if value is float and is_equal_approx(value, round(value)):
		return str(int(value))
	return str(value)


static func shuffled(values: Array) -> Array:
	var next := values.duplicate()
	for index in range(next.size() - 1, 0, -1):
		var swap_index := randi() % (index + 1)
		var temp: Variant = next[index]
		next[index] = next[swap_index]
		next[swap_index] = temp
	return next


static func random_from(values: Array, fallback: Variant = null) -> Variant:
	if values.is_empty():
		return fallback
	return values[randi() % values.size()]


# ---------------------------------------------------------------------------
# Yedek (fallback) soru bankası
# ---------------------------------------------------------------------------

static func fallback_bank() -> Dictionary:
	return as_dict(load_json("res://data/fallbackQuestions.json"))


static func fallback_questions(game_id: String = "balloon", group_key: String = "A") -> Array:
	var bank := fallback_bank()
	var game_bank := as_dict(bank.get(game_id, bank.get("balloon", {})))
	var list := as_array(game_bank.get(group_key, game_bank.get("A", [])))
	if list.is_empty():
		return [{
			"question": "Soru",
			"answerOptions": [
				{"text": "Doğru", "rationale": "", "isCorrect": true},
				{"text": "Yanlış", "rationale": "", "isCorrect": false},
			],
			"hint": "",
		}]
	return list


# ---------------------------------------------------------------------------
# Normalize
# ---------------------------------------------------------------------------

static func _normalize_answer_option(option: Variant, fallback_option: Dictionary) -> Dictionary:
	var source := as_dict(option)
	var text := as_text(source.get("text", ""))
	var rationale := as_text(source.get("rationale", ""))
	var is_correct: bool = source.get("isCorrect") if source.get("isCorrect") is bool else bool(fallback_option.get("isCorrect", false))
	return {
		"text": text if text != "" else as_text(fallback_option.get("text", "")),
		"rationale": rationale if rationale != "" else as_text(fallback_option.get("rationale", "")),
		"isCorrect": is_correct,
	}


static func _find_option_by_text(options: Array, text: String) -> Variant:
	for option in options:
		if option is Dictionary and as_text(option.get("text")) == text:
			return option
	return null


static func normalize_answer_options(question: Dictionary, fallback_question: Dictionary) -> Array:
	var raw_options := as_array(question.get("answerOptions"))
	var fallback_options := as_array(fallback_question.get("answerOptions"))
	if fallback_options.size() < 2:
		fallback_options = [
			{"text": "Doğru", "rationale": "", "isCorrect": true},
			{"text": "Yanlış", "rationale": "", "isCorrect": false},
		]
	var cleaned: Array = []
	for option in raw_options:
		if option is Dictionary and option.get("text") is String and String(option.get("text")).strip_edges() != "":
			cleaned.append(option)
	var has_true_false := false
	for option in cleaned:
		var text := as_text(option.get("text"))
		if text == "Doğru" or text == "Yanlış":
			has_true_false = true
	if cleaned.size() >= 2 and not has_true_false:
		var normalized: Array = []
		for index in cleaned.size():
			normalized.append(_normalize_answer_option(cleaned[index], {
				"text": "Seçenek %d" % (index + 1),
				"rationale": "",
				"isCorrect": index == 0,
			}))
		var has_correct := false
		for option in normalized:
			if option.isCorrect:
				has_correct = true
		if not has_correct:
			normalized[0].isCorrect = true
		return normalized

	var correct_answer := as_text(question.get("correctAnswer", ""))
	var true_option: Variant = _find_option_by_text(raw_options, "Doğru")
	if true_option == null and correct_answer != "":
		true_option = {"text": "Doğru", "rationale": "", "isCorrect": correct_answer == "Doğru"}
	if true_option == null:
		true_option = fallback_options[0]
	var false_option: Variant = _find_option_by_text(raw_options, "Yanlış")
	if false_option == null and as_text(question.get("wrongAnswer", "")) != "":
		false_option = {"text": "Yanlış", "rationale": "", "isCorrect": correct_answer == "Yanlış"}
	if false_option == null:
		false_option = fallback_options[1]
	return [
		_normalize_answer_option(true_option, fallback_options[0]),
		_normalize_answer_option(false_option, fallback_options[1]),
	]


static func _normalize_id_part(value: String) -> String:
	if _id_space_regex == null:
		_id_space_regex = RegEx.create_from_string("\\s+")
		_id_strip_regex = RegEx.create_from_string("[^a-z0-9-]")
	var text := value.to_lower()
	text = _id_space_regex.sub(text, "-", true)
	text = _id_strip_regex.sub(text, "", true)
	return text.substr(0, 42)


static func build_question_id(game_id: String, group_key: String, question: Dictionary, index: int) -> String:
	var raw_id: Variant = question.get("id")
	if raw_id is String and String(raw_id).strip_edges() != "":
		return String(raw_id).strip_edges()
	var source_value: Variant = question.get("questionNumber", index + 1)
	if source_value == null:
		source_value = index + 1
	var question_text := as_text(question.get("question", ""))
	if question_text == "":
		question_text = "soru-%s" % as_text(source_value)
	return "%s-%s-%s-%s" % [game_id, group_key, as_text(source_value), _normalize_id_part(question_text)]


static func normalize_question(question_value: Variant, index: int, group_key: String = "A", game_id: String = "balloon") -> Dictionary:
	var question := as_dict(question_value)
	var fallbacks := fallback_questions(game_id, group_key)
	var fallback_question := as_dict(fallbacks[index % fallbacks.size()])
	var question_text := as_text(question.get("question", ""))
	var hint := as_text(question.get("hint", ""))
	var difficulty := as_text(question.get("difficulty", ""))
	var point_value := int(as_number(question.get("pointValue"), 0.0))
	var number: Variant = question.get("questionNumber", index + 1)
	if number == null:
		number = index + 1
	var result := {
		"id": build_question_id(game_id, group_key, question, index),
		"questionNumber": number,
		"question": question_text if question_text != "" else as_text(fallback_question.get("question", "Soru")),
		"imageUrl": as_text(question.get("imageUrl", "")),
		"answerOptions": normalize_answer_options(question, fallback_question),
		"hint": hint if hint != "" else as_text(fallback_question.get("hint", "")),
		"difficulty": difficulty if difficulty != "" else "medium",
	}
	if point_value != 0:
		result["pointValue"] = point_value
	return result


static func infer_difficulty_from_number(question_number: float) -> String:
	if question_number <= 17:
		return "easy"
	if question_number <= 33:
		return "medium"
	return "hard"


static func point_value_from_difficulty(difficulty: String) -> int:
	if difficulty == "easy":
		return 10
	if difficulty == "hard":
		return 30
	return 20


static func point_value_from_index(index_in_group: int) -> int:
	if index_in_group < 10:
		return 10
	if index_in_group < 20:
		return 20
	return 30


static func worm_point_value(question: Dictionary, index_in_group: int) -> int:
	var explicit := int(as_number(question.get("pointValue"), 0.0))
	if explicit in WORM_VALUE_OPTIONS:
		return explicit
	if question.get("difficulty") is String:
		return point_value_from_difficulty(question.get("difficulty"))
	return point_value_from_index(index_in_group)


static func difficulty_for_value(value: int) -> String:
	if value == 10:
		return "easy"
	if value == 30:
		return "hard"
	return "medium"


static func create_true_false_question(question_text: String, is_correct_true: bool, extra: Dictionary = {}) -> Dictionary:
	var question := {
		"question": question_text,
		"answerOptions": [
			{"text": "Doğru", "rationale": "", "isCorrect": is_correct_true},
			{"text": "Yanlış", "rationale": "", "isCorrect": not is_correct_true},
		],
		"hint": "",
	}
	question.merge(extra, true)
	return question


static func create_fill_blank_question(question_text: String, correct_text: String, wrong_options: Array, extra: Dictionary = {}) -> Dictionary:
	var safe_correct := correct_text.strip_edges()
	var option_texts: Array = []
	for item in [safe_correct] + wrong_options:
		var text := as_text(item).strip_edges()
		if text != "" and not option_texts.has(text):
			option_texts.append(text)
	if option_texts.size() < 2:
		option_texts = [safe_correct if safe_correct != "" else "Doğru Seçenek", "Yanlış Seçenek"]
	var correct_key: String = safe_correct if safe_correct != "" else option_texts[0]
	var options: Array = []
	for text in option_texts:
		options.append({"text": text, "rationale": "", "isCorrect": text == correct_key})
	var question := {
		"question": question_text,
		"answerOptions": shuffled(options),
		"hint": "",
	}
	question.merge(extra, true)
	return question


static func normalize_custom_questions(raw_custom: Variant) -> Dictionary:
	var raw := as_dict(raw_custom)
	var normalized := {}
	for game_id in ["balloon", "worm", "bridge"]:
		normalized[game_id] = {}
		var raw_game := as_dict(raw.get(game_id))
		for group_key in GROUP_KEYS:
			var list: Array = []
			var source := as_array(raw_game.get(group_key))
			var index := 0
			for question_value in source:
				var question := as_dict(question_value)
				if as_text(question.get("question", "")).strip_edges() == "":
					continue
				if game_id == "worm":
					var copy := question.duplicate(true)
					var value := worm_point_value(question, index)
					copy["pointValue"] = value
					if not (copy.get("difficulty") is String):
						copy["difficulty"] = difficulty_for_value(value)
					list.append(normalize_question(copy, index, group_key, game_id))
				else:
					list.append(normalize_question(question, index, group_key, game_id))
				index += 1
			normalized[game_id][group_key] = list
	return normalized


# ---------------------------------------------------------------------------
# Grup soruları
# ---------------------------------------------------------------------------

static func get_questions_for_group(game_id: String, group_key: String, custom_questions: Variant = null) -> Array:
	var custom := as_dict(custom_questions)
	var fallbacks := fallback_questions(game_id, group_key)

	if game_id == "worm":
		var bank := as_dict(load_json("res://data/wormQuestions.json"))
		var raw_worm := as_array(bank.get("questions"))
		var selected: Array = []
		if raw_worm.size() >= 50:
			selected = raw_worm.slice(0, 25) if group_key == "A" else raw_worm.slice(25, 50)
		else:
			for index in raw_worm.size():
				if (group_key == "A" and index % 2 == 0) or (group_key != "A" and index % 2 == 1):
					selected.append(raw_worm[index])
			if selected.is_empty():
				selected = raw_worm
		if selected.is_empty():
			var fallback_list: Array = []
			for index in fallbacks.size():
				var copy := as_dict(fallbacks[index]).duplicate(true)
				copy["difficulty"] = "easy"
				copy["pointValue"] = 10
				fallback_list.append(normalize_question(copy, index, group_key, "worm"))
			return fallback_list
		var result: Array = []
		for index in selected.size():
			var question := as_dict(selected[index]).duplicate(true)
			if not (question.get("difficulty") is String):
				var number: Variant = question.get("questionNumber", index + 1)
				question["difficulty"] = infer_difficulty_from_number(as_number(number, float(index + 1)))
			question["pointValue"] = worm_point_value(as_dict(selected[index]), index)
			result.append(normalize_question(question, index, group_key, "worm"))
		result.append_array(as_array(as_dict(custom.get("worm")).get(group_key)))
		return result

	if game_id == "bridge":
		var bridge_bank := as_dict(load_json("res://data/bridgeQuestions.json"))
		var other_key := "B" if group_key == "A" else "A"
		var merged: Array = []
		for key in [group_key, other_key]:
			var group_set: Variant = bridge_bank.get(key)
			if group_set is Dictionary:
				merged.append_array(as_array(group_set.get("questions")))
			elif group_set is Array:
				merged.append_array(group_set)
		if merged.is_empty():
			merged = fallbacks
		var bridge_result: Array = []
		for index in merged.size():
			bridge_result.append(normalize_question(merged[index], index, group_key, "bridge"))
		bridge_result.append_array(as_array(as_dict(custom.get("bridge")).get(group_key)))
		return bridge_result

	var question_bank := as_dict(load_json("res://data/questions.json"))
	var group_question_set: Variant = as_dict(question_bank.get(game_id)).get(group_key)
	var raw_questions: Array = []
	if group_question_set is Array:
		raw_questions = group_question_set
	elif group_question_set is Dictionary:
		raw_questions = as_array(group_question_set.get("questions"))
	if raw_questions.is_empty():
		raw_questions = fallbacks
	var questions: Array = []
	for index in raw_questions.size():
		questions.append(normalize_question(raw_questions[index], index, group_key, game_id))
	questions.append_array(as_array(as_dict(custom.get(game_id)).get(group_key)))
	return questions


static func pick_random_without_repeat(questions: Array, asked_ids: Array) -> Dictionary:
	if questions.is_empty():
		return {"question": null, "askedQuestionIds": []}
	var all_ids := {}
	for question in questions:
		all_ids[question.get("id")] = true
	var asked := {}
	for question_id in asked_ids:
		if all_ids.has(question_id):
			asked[question_id] = true
	var candidates: Array = []
	for question in questions:
		if not asked.has(question.get("id")):
			candidates.append(question)
	if candidates.is_empty():
		asked.clear()
		candidates = questions
	var picked: Variant = random_from(candidates, questions[0])
	if picked is Dictionary and picked.has("id"):
		asked[picked.id] = true
	return {"question": picked, "askedQuestionIds": asked.keys()}


static func answer_choices(question: Variant) -> Array:
	return as_array(as_dict(question).get("answerOptions"))


static func correct_choice(question: Variant) -> Variant:
	for choice in answer_choices(question):
		if choice is Dictionary and choice.get("isCorrect", false):
			return choice
	return null


static func puzzle_difficulty(key: String) -> Dictionary:
	for option in PUZZLE_DIFFICULTY_OPTIONS:
		if option.key == key:
			return option
	return PUZZLE_DIFFICULTY_OPTIONS[1]


# ---------------------------------------------------------------------------
# Eşleştirme kartları
# ---------------------------------------------------------------------------

static func match_icon_items() -> Array:
	return as_array(load_json("res://data/matchIcons.json"))


static func match_icon_pool(group_key: String) -> Array:
	var items := match_icon_items()
	var start := MATCH_GROUP_POOL_SIZE if group_key == "B" else 0
	return items.slice(start, start + MATCH_GROUP_POOL_SIZE)


static func create_matching_cards(group_key: String, pair_count: int) -> Array:
	var pool := match_icon_pool(group_key)
	var safe_count := clampi(pair_count, 1, maxi(1, pool.size()))
	var selected := shuffled(pool).slice(0, safe_count)
	var cards: Array = []
	for icon in selected:
		for suffix in ["a", "b"]:
			cards.append({
				"id": "%s-%s" % [icon.id, suffix],
				"iconId": icon.id,
				"label": icon.label,
				"iconPath": "res://assets/images/match-icons/%s" % icon.iconFile,
			})
	return shuffled(cards)
