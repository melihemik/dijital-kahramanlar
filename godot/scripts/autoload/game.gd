extends Node
## Oturum durumu (web sürümündeki App bileşeninin durum makinesi).
## Tüm değişiklikler _commit() ile kaydedilir ve session_changed yayınlanır.

signal session_changed
## Puan her değiştiğinde: hangi takım, ne kadar, yeni toplam.
signal score_changed(group_key: String, amount: int, total: int)
## Tur bittiğinde (oturum bir sonraki sıraya geçmeden hemen önce).
signal turn_ended(info: Dictionary)

const SAVE_PATH := "user://session.json"
const CUSTOM_PUZZLE_DIR := "user://custom_puzzles"
const TENSION_THRESHOLD_SECONDS := 15
const BRIDGE_TARGET_STEPS := 5
const CUP_ROUNDS_PER_GROUP := 3
const FALLBACK_GAME := {
	"id": "balloon",
	"title": "Balon Oyunu",
	"durationSeconds": 90,
	"pointsPerCorrect": 10,
	"pointsPerWrong": 0,
}
const VALID_PHASES := ["intro", "playing", "puzzleSetup", "winner"]

var default_session: Dictionary = {}
var data: Dictionary = {}
## Sahne yeniden kurulumlarını zorlamak için artan sayaç (sıfırlama, geliştirici atlamaları).
var nonce := 0
## Her tur başlangıç/bitişinde artar; eski zamanlayıcıların yanlış turu bitirmesini engeller.
var turn_serial := 0
## Başlık ekranı açıkken oturum fazından bağımsız olarak giriş müziği çalar.
var on_title := true
## Oyunlar arasında dünya haritası gösterilsin mi (geliştirici atlamalarında gösterilmez).
var map_trip := true

var _paused_at := -1.0
var _dirty := false
var _save_wait := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	randomize()
	default_session = QuestionBank.as_dict(QuestionBank.load_json("res://data/defaultSession.json")).duplicate(true)
	data = normalize_session(_load_saved())
	_rewind_turn()
	_save()


func _process(delta: float) -> void:
	if data.is_empty():
		return
	if data.phase == "playing" and data.roundStatus == "running" and get_time_left() <= 0:
		finish_turn("time")
	if _dirty:
		_save_wait -= delta
		if _save_wait <= 0.0:
			_save()
	_update_music()


func _notification(what: int) -> void:
	if (what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_EXIT_TREE) and _dirty:
		_save()


# ---------------------------------------------------------------------------
# Okuma yardımcıları
# ---------------------------------------------------------------------------

func active_game() -> Dictionary:
	var games: Array = data.get("games", [])
	var index := int(data.get("activeGameIndex", 0))
	if index >= 0 and index < games.size():
		return games[index]
	return games[0] if not games.is_empty() else FALLBACK_GAME.duplicate(true)


func active_game_id() -> String:
	return String(active_game().get("id", "balloon"))


func active_group() -> String:
	return String(data.get("activeGroup", "A"))


func active_turn() -> Dictionary:
	return data.gameState.turns[active_group()]


func is_running() -> bool:
	return data.get("roundStatus", "") == "running"


func group_name(group_key: String) -> String:
	return String(data.groups[group_key].get("name", "%s Grubu" % group_key))


func group_score(group_key: String) -> int:
	return int(data.groups[group_key].get("score", 0))


func game_number(key: String, fallback: float) -> float:
	return QuestionBank.as_number(active_game().get(key), fallback)


func get_time_left() -> int:
	return int(ceil(time_left_exact()))


## Kalan süre (saniye, kesirli); tur başlamadıysa turun tam süresi.
func time_left_exact() -> float:
	var timer: Dictionary = data.get("timer", {})
	var duration := QuestionBank.as_number(timer.get("durationSeconds"), 90.0)
	if data.get("roundStatus", "") != "running" or timer.get("endsAt") == null:
		return duration
	var ends_at := QuestionBank.as_number(timer.get("endsAt"), -1.0)
	if ends_at < 0.0:
		return 0.0
	return maxf(0.0, ends_at - _now())


func _now() -> float:
	return _paused_at if _paused_at >= 0.0 else Time.get_unix_time_from_system()


func is_paused() -> bool:
	return _paused_at >= 0.0


## Duraklatınca sayaç donar; devam edince bitiş zamanı duraklama kadar ötelenir.
func set_paused(value: bool) -> void:
	if value == is_paused():
		return
	if value:
		_paused_at = Time.get_unix_time_from_system()
	else:
		var gap := Time.get_unix_time_from_system() - _paused_at
		_paused_at = -1.0
		if is_running() and data.timer.get("endsAt") != null:
			data.timer["endsAt"] = QuestionBank.as_number(data.timer.endsAt) + gap
			_dirty = true
	get_tree().paused = value
	Sound.duck(value)


func format_time(total_seconds: int) -> String:
	@warning_ignore("integer_division")
	var minutes := total_seconds / 60
	var seconds := total_seconds % 60
	return "%d:%02d" % [minutes, seconds]


func winner_text() -> String:
	var a := group_score("A")
	var b := group_score("B")
	if a == b:
		return "Beraberlik"
	return "A Grubu Kazandı" if a > b else "B Grubu Kazandı"


func custom_questions() -> Dictionary:
	return data.settings.customQuestions


func questions_for(game_id: String, group_key: String) -> Array:
	return QuestionBank.get_questions_for_group(game_id, group_key, custom_questions())


func current_question(game_id: String) -> Dictionary:
	var group_key := active_group()
	var questions := questions_for(game_id, group_key)
	if questions.is_empty():
		return QuestionBank.normalize_question(QuestionBank.fallback_questions(game_id, group_key)[0], 0, group_key, game_id)
	var current_id: Variant = active_turn().get("currentQuestionId")
	for question in questions:
		if question.get("id") == current_id:
			return question
	return questions[0]


func puzzle_image_pool(group_key: String) -> Array:
	var pool: Array = QuestionBank.PUZZLE_IMAGE_POOLS.get(group_key, QuestionBank.PUZZLE_IMAGE_POOLS.A).duplicate()
	for puzzle in data.settings.get("customPuzzles", []):
		var path := String(puzzle.get("imageUrl", ""))
		if path != "" and FileAccess.file_exists(path):
			pool.append(path)
	return pool


# ---------------------------------------------------------------------------
# Kalıcılık
# ---------------------------------------------------------------------------

func _load_saved() -> Variant:
	if not FileAccess.file_exists(SAVE_PATH):
		return null
	# Bozuk ya da yarım kayıt varsayılan oturuma döner.
	var reader := JSON.new()
	return reader.data if reader.parse(FileAccess.get_file_as_string(SAVE_PATH)) == OK else null


func _save() -> void:
	_dirty = false
	_save_wait = 1.0
	# Önce yanına yazılıp sonra yerine geçirilir: elektrik kesilse bile kayıt yarım kalmaz.
	var draft := "%s.%d.tmp" % [SAVE_PATH, OS.get_process_id()]
	var file := FileAccess.open(draft, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(data, "  "))
		file.close()
		DirAccess.rename_absolute(draft, SAVE_PATH)


## Diske yazma en çok saniyede bir yapılır; oyun sırasında takılma olmaz.
func _commit() -> void:
	_dirty = true
	session_changed.emit()


## Yarım kalan turu başa sarar: süre yenilenir, puan tur başındaki değerine döner.
func _rewind_turn() -> void:
	if data.get("phase") != "playing" or data.get("roundStatus") != "running":
		return
	var group_key := active_group()
	var turn := active_turn()
	if turn.has("startScore"):
		data.groups[group_key]["score"] = maxi(0, int(QuestionBank.as_number(turn.startScore)))
	data.gameState.turns[group_key] = _fresh_turns()[group_key]
	data["roundStatus"] = "idle"
	data["timer"] = _timer_for(int(data.activeGameIndex))
	turn_serial += 1


func restart_turn() -> void:
	_rewind_turn()
	nonce += 1
	_commit()


## Başlık ekranına dönerken süren tur başa sarılır, puanlar korunur.
func leave_to_title() -> void:
	_rewind_turn()
	_commit()


## Kaldığı yerden devam edilebilecek bir oturum var mı?
func has_progress() -> bool:
	if data.get("phase", "intro") in ["intro", "winner"]:
		return false
	return true


# ---------------------------------------------------------------------------
# Normalize
# ---------------------------------------------------------------------------

func _merged(base: Variant, extra: Variant) -> Dictionary:
	var result := QuestionBank.as_dict(base).duplicate(true)
	result.merge(QuestionBank.as_dict(extra).duplicate(true), true)
	return result


func _normalize_group(base_group: Dictionary, group_value: Variant) -> Dictionary:
	var group := _merged(base_group, group_value)
	var raw := QuestionBank.as_dict(group_value)
	group["score"] = maxi(0, int(QuestionBank.as_number(raw.get("score"), QuestionBank.as_number(base_group.get("score"), 0))))
	group["completedGames"] = QuestionBank.as_array(raw.get("completedGames")).duplicate()
	group["name"] = QuestionBank.as_text(group.get("name", base_group.get("name", "")))
	return group


func _normalize_turn(base_turn: Dictionary, turn_value: Variant) -> Dictionary:
	var turn := _merged(base_turn, turn_value)
	var raw := QuestionBank.as_dict(turn_value)
	turn["askedQuestionIds"] = QuestionBank.as_array(raw.get("askedQuestionIds", base_turn.get("askedQuestionIds", []))).duplicate()
	turn["currentQuestionId"] = raw.get("currentQuestionId") if raw.get("currentQuestionId") is String else null
	for key in ["questionIndex", "answered", "correct", "balloonLevel"]:
		turn[key] = int(QuestionBank.as_number(turn.get(key), 0))
	turn["status"] = QuestionBank.as_text(turn.get("status", "waiting"))
	return turn


func _normalize_game(game_value: Variant, index: int) -> Dictionary:
	var base_games: Array = default_session.get("games", [])
	var base_game: Dictionary = base_games[index] if index < base_games.size() else FALLBACK_GAME
	var game := FALLBACK_GAME.duplicate(true)
	game.merge(base_game.duplicate(true), true)
	var source := QuestionBank.as_dict(game_value).duplicate(true)
	source.erase("questions")
	game.merge(source, true)
	if game.get("id") == "match":
		game["durationSeconds"] = 120
	return game


func _normalize_games(raw_games: Variant, base_games: Array) -> Array:
	var session_games := QuestionBank.as_array(raw_games)
	var defaults: Array = base_games if not base_games.is_empty() else [FALLBACK_GAME]
	var result: Array = []
	var required_ids := {}
	for index in defaults.size():
		var default_game: Dictionary = defaults[index]
		required_ids[default_game.get("id")] = true
		var selected: Variant = default_game
		for session_game in session_games:
			if session_game is Dictionary and session_game.get("id") == default_game.get("id"):
				selected = session_game
				break
		result.append(_normalize_game(selected, index))
	var extra_index := defaults.size()
	for session_game in session_games:
		if session_game is Dictionary and session_game.get("id") is String and not required_ids.has(session_game.get("id")):
			result.append(_normalize_game(session_game, extra_index))
			extra_index += 1
	return result


func _normalize_custom_puzzles(raw_value: Variant) -> Array:
	var result: Array = []
	var index := 0
	for puzzle in QuestionBank.as_array(raw_value):
		if puzzle is Dictionary and puzzle.get("imageUrl") is String and String(puzzle.imageUrl).strip_edges() != "":
			var puzzle_id := QuestionBank.as_text(puzzle.get("id", ""))
			result.append({
				"id": puzzle_id if puzzle_id != "" else "custom-puzzle-%d" % (index + 1),
				"imageUrl": puzzle.imageUrl,
			})
			index += 1
	return result


func normalize_settings(raw_value: Variant) -> Dictionary:
	var base: Dictionary = default_session.settings
	var settings := _merged(base, raw_value)
	var raw := QuestionBank.as_dict(raw_value)
	settings["developerMode"] = bool(raw.get("developerMode", false))
	settings["customQuestions"] = QuestionBank.normalize_custom_questions(raw.get("customQuestions"))
	settings["customPuzzles"] = _normalize_custom_puzzles(raw.get("customPuzzles"))
	return settings


func normalize_session(raw_value: Variant) -> Dictionary:
	var base: Dictionary = default_session.duplicate(true)
	var raw := QuestionBank.as_dict(raw_value)
	var session: Dictionary
	if raw.is_empty() or int(QuestionBank.as_number(raw.get("schemaVersion"), -1)) != int(QuestionBank.as_number(base.get("schemaVersion"), 0)):
		session = base
		session["games"] = _normalize_games(base.games, base.games)
		session["settings"] = normalize_settings(base.settings)
	else:
		session = _merged(base, raw)
		session["timer"] = _merged(base.timer, raw.get("timer"))
		session["groups"] = {
			"A": _normalize_group(base.groups.A, QuestionBank.as_dict(raw.get("groups")).get("A")),
			"B": _normalize_group(base.groups.B, QuestionBank.as_dict(raw.get("groups")).get("B")),
		}
		var raw_state := QuestionBank.as_dict(raw.get("gameState"))
		var state := _merged(base.gameState, raw_state)
		state["transition"] = _merged(base.gameState.transition, raw_state.get("transition"))
		var raw_turns := QuestionBank.as_dict(raw_state.get("turns"))
		state["turns"] = {
			"A": _normalize_turn(base.gameState.turns.A, raw_turns.get("A")),
			"B": _normalize_turn(base.gameState.turns.B, raw_turns.get("B")),
		}
		session["gameState"] = state
		session["settings"] = normalize_settings(raw.get("settings"))
		session["games"] = _normalize_games(raw.get("games"), base.games)
	# Tür düzeltmeleri (JSON tüm sayıları float olarak okur).
	session["schemaVersion"] = int(QuestionBank.as_number(base.get("schemaVersion"), 13))
	session["activeGameIndex"] = clampi(int(QuestionBank.as_number(session.get("activeGameIndex"), 0)), 0, maxi(0, session.games.size() - 1))
	session["activeGroup"] = "B" if session.get("activeGroup") == "B" else "A"
	if not VALID_PHASES.has(session.get("phase")):
		session["phase"] = "intro"
	session["roundStatus"] = QuestionBank.as_text(session.get("roundStatus", "idle"))
	var timer: Dictionary = session.timer
	timer["durationSeconds"] = int(QuestionBank.as_number(timer.get("durationSeconds"), 90))
	if not (timer.get("endsAt") is float or timer.get("endsAt") is int):
		timer["endsAt"] = null
	if not (timer.get("startedAt") is float or timer.get("startedAt") is int):
		timer["startedAt"] = null
	for group_key in ["A", "B"]:
		session.groups[group_key]["score"] = maxi(0, int(QuestionBank.as_number(session.groups[group_key].get("score"), 0)))
		session.gameState.turns[group_key] = _normalize_turn(base.gameState.turns[group_key], session.gameState.turns[group_key])
	return session


# ---------------------------------------------------------------------------
# Oturum oluşturma
# ---------------------------------------------------------------------------

func _fresh_turns() -> Dictionary:
	return default_session.gameState.turns.duplicate(true)


func _timer_for(game_index: int) -> Dictionary:
	var games: Array = data.get("games", [])
	var duration := 90
	if game_index >= 0 and game_index < games.size():
		duration = int(QuestionBank.as_number(games[game_index].get("durationSeconds"), 90))
	return {"durationSeconds": duration, "startedAt": null, "endsAt": null}


func _create_session_for_game(game_id: String = "") -> Dictionary:
	var keep_settings: Dictionary = data.get("settings", default_session.settings).duplicate(true)
	var session := normalize_session(default_session.duplicate(true))
	session["settings"] = normalize_settings(keep_settings)
	var index := 0
	if game_id != "":
		for i in session.games.size():
			if session.games[i].get("id") == game_id:
				index = i
				break
	session["phase"] = "playing"
	session["activeGameIndex"] = index
	session["activeGroup"] = "A"
	session["roundStatus"] = "idle"
	session.gameState["turns"] = _fresh_turns()
	session.gameState["transition"] = default_session.gameState.transition.duplicate(true)
	session["timer"] = {
		"durationSeconds": int(QuestionBank.as_number(session.games[index].get("durationSeconds"), 90)),
		"startedAt": null,
		"endsAt": null,
	}
	return session


func _replace_session(session: Dictionary) -> void:
	data = normalize_session(session)
	nonce += 1
	turn_serial += 1
	_commit()


# ---------------------------------------------------------------------------
# Eylemler
# ---------------------------------------------------------------------------

func start_session() -> void:
	map_trip = true
	_replace_session(_create_session_for_game())


func reset_progress() -> void:
	var keep_settings: Dictionary = data.get("settings", default_session.settings).duplicate(true)
	var session := normalize_session(default_session.duplicate(true))
	session["settings"] = normalize_settings(keep_settings)
	_replace_session(session)


func _assign_next_question(game_id: String, group_key: String) -> void:
	var turn: Dictionary = data.gameState.turns[group_key]
	var picked := QuestionBank.pick_random_without_repeat(questions_for(game_id, group_key), turn.askedQuestionIds)
	turn["askedQuestionIds"] = picked.askedQuestionIds
	var question: Variant = picked.question
	turn["currentQuestionId"] = question.get("id") if question is Dictionary else null


func start_turn() -> void:
	if data.phase != "playing" or data.roundStatus == "running":
		return
	var game := active_game()
	var duration := int(QuestionBank.as_number(game.get("durationSeconds"), 90))
	var turn := active_turn()
	turn["status"] = "running"
	turn["startScore"] = group_score(active_group())
	turn["questionIndex"] = 0
	turn["currentQuestionId"] = null
	turn["askedQuestionIds"] = []
	if game.get("id") == "balloon":
		_assign_next_question("balloon", active_group())
	elif game.get("id") == "bridge":
		_assign_next_question("bridge", active_group())
	data["roundStatus"] = "running"
	var now := Time.get_unix_time_from_system()
	data["timer"] = {"durationSeconds": duration, "startedAt": now, "endsAt": now + duration}
	turn_serial += 1
	_commit()


func finish_turn(reason: String = "done") -> void:
	if data.phase != "playing":
		return
	var group_key := active_group()
	var turn := active_turn()
	var current_game := active_game()
	turn_ended.emit({
		"group": group_key,
		"game": String(current_game.get("id", "")),
		"reason": reason,
		"earned": group_score(group_key) - int(QuestionBank.as_number(turn.get("startScore"), group_score(group_key))),
		"total": group_score(group_key),
	})
	turn["status"] = "finished"
	data["roundStatus"] = "idle"
	data["timer"] = _timer_for(int(data.activeGameIndex))
	var completed: Array = data.groups[group_key].completedGames
	if current_game.has("id") and not completed.has(current_game.id):
		completed.append(current_game.id)
	if group_key == "A":
		data["activeGroup"] = "B"
	else:
		var next_index := int(data.activeGameIndex) + 1
		var games: Array = data.games
		if next_index < games.size() and games[next_index].get("id") == "puzzle":
			data["phase"] = "puzzleSetup"
			data["roundStatus"] = "transition"
			data["activeGameIndex"] = next_index
			data["activeGroup"] = "A"
			data.gameState.transition["puzzleDifficulty"] = "medium"
			data.gameState["turns"] = _fresh_turns()
			data["timer"] = _timer_for(next_index)
		elif next_index < games.size():
			data["phase"] = "playing"
			data["roundStatus"] = "idle"
			data["activeGameIndex"] = next_index
			data["activeGroup"] = "A"
			data["timer"] = _timer_for(next_index)
			data.gameState["turns"] = _fresh_turns()
		else:
			data["phase"] = "winner"
			data["roundStatus"] = "complete"
	turn_serial += 1
	_commit()


## Sahnelerin tur bitirme isteği: yalnızca aynı tur hâlâ sürüyorsa uygulanır.
func finish_turn_if(serial: int) -> void:
	if serial == turn_serial and data.phase == "playing" and data.roundStatus == "running":
		finish_turn()


func _apply_score(group_key: String, amount: int) -> void:
	var before := group_score(group_key)
	data.groups[group_key]["score"] = maxi(0, before + amount)
	if amount != 0:
		score_changed.emit(group_key, group_score(group_key) - before, group_score(group_key))


func add_score(amount: int, play_feedback: bool = true) -> void:
	if data.phase != "playing":
		return
	_apply_score(active_group(), amount)
	if amount != 0 and play_feedback:
		Sound.play_feedback(amount > 0)
	_commit()


func _wrong_penalty(game: Dictionary) -> int:
	var configured := QuestionBank.as_number(game.get("pointsPerWrong"), -10.0)
	return int(configured) if configured < 0.0 else -10


func answer_balloon(is_correct: bool) -> void:
	if data.phase != "playing" or not is_running() or active_game_id() != "balloon":
		return
	var game := active_game()
	var group_key := active_group()
	var turn := active_turn()
	turn["answered"] = int(turn.answered) + 1
	turn["questionIndex"] = int(turn.questionIndex) + 1
	if is_correct:
		turn["correct"] = int(turn.correct) + 1
		turn["balloonLevel"] = int(turn.balloonLevel) + 1
		_apply_score(group_key, int(QuestionBank.as_number(game.get("pointsPerCorrect"), 10)))
	else:
		_apply_score(group_key, _wrong_penalty(game))
		turn["balloonLevel"] = maxi(0, int(turn.balloonLevel) - 1)
	Sound.play_feedback(is_correct)
	_assign_next_question("balloon", group_key)
	_commit()


func answer_bridge(is_correct: bool) -> void:
	if data.phase != "playing" or not is_running() or active_game_id() != "bridge":
		return
	var game := active_game()
	var group_key := active_group()
	var turn := active_turn()
	turn["answered"] = int(turn.answered) + 1
	if is_correct:
		turn["correct"] = int(turn.correct) + 1
		turn["questionIndex"] = int(turn.questionIndex) + 1
		_apply_score(group_key, 10)
		if int(turn.questionIndex) < int(QuestionBank.as_number(game.get("targetSteps"), BRIDGE_TARGET_STEPS)):
			_assign_next_question("bridge", group_key)
		else:
			turn["currentQuestionId"] = null
	else:
		_apply_score(group_key, -10)
	Sound.play_feedback(is_correct)
	_commit()


## Bardak tahmini; güncel tur sayısını döndürür (-1: geçersiz).
func answer_cup(is_correct: bool) -> int:
	if data.phase != "playing" or not is_running() or active_game_id() != "cup":
		return -1
	var game := active_game()
	var group_key := active_group()
	var turn := active_turn()
	var rounds := maxi(1, int(QuestionBank.as_number(game.get("roundsPerGroup"), CUP_ROUNDS_PER_GROUP)))
	if int(turn.questionIndex) >= rounds:
		return int(turn.questionIndex)
	turn["answered"] = int(turn.answered) + 1
	turn["questionIndex"] = int(turn.questionIndex) + 1
	if is_correct:
		turn["correct"] = int(turn.correct) + 1
		_apply_score(group_key, int(QuestionBank.as_number(game.get("pointsPerCorrect"), 20)))
	else:
		_apply_score(group_key, _wrong_penalty(game))
	Sound.play_feedback(is_correct)
	_commit()
	return int(turn.questionIndex)


func set_puzzle_difficulty(key: String) -> void:
	if data.phase != "puzzleSetup":
		return
	data.gameState.transition["puzzleDifficulty"] = QuestionBank.puzzle_difficulty(key).key
	_commit()


func continue_to_puzzle() -> void:
	if data.phase != "puzzleSetup":
		return
	var difficulty := QuestionBank.puzzle_difficulty(String(data.gameState.transition.get("puzzleDifficulty", "medium")))
	for game in data.games:
		if game.get("id") == "puzzle":
			game["cols"] = difficulty.cols
			game["rows"] = difficulty.rows
	data["phase"] = "playing"
	data["roundStatus"] = "idle"
	data["activeGroup"] = "A"
	data.gameState["turns"] = _fresh_turns()
	data["timer"] = _timer_for(int(data.activeGameIndex))
	turn_serial += 1
	_commit()


func jump_to_scene(scene_key: String) -> void:
	map_trip = false
	var keep_settings: Dictionary = data.settings.duplicate(true)
	var keep_groups: Dictionary = data.groups.duplicate(true)
	var session: Dictionary
	match scene_key:
		"intro":
			session = normalize_session(default_session.duplicate(true))
		"balloon", "worm", "bridge", "cup", "match", "maze", "puzzle":
			session = _create_session_for_game(scene_key)
		"puzzleSetup":
			session = _create_session_for_game("puzzle")
			session["phase"] = "puzzleSetup"
			session["roundStatus"] = "transition"
			session.gameState.transition["puzzleDifficulty"] = "medium"
		"winner":
			session = _create_session_for_game("puzzle")
			session["phase"] = "winner"
			session["roundStatus"] = "complete"
		_:
			session = _create_session_for_game()
	session["settings"] = keep_settings
	session["groups"] = keep_groups
	_replace_session(session)


# ---------------------------------------------------------------------------
# Ayarlar
# ---------------------------------------------------------------------------

func set_developer_mode(enabled: bool) -> void:
	data.settings["developerMode"] = enabled
	_commit()


func add_custom_question(params: Dictionary) -> bool:
	var question_text := QuestionBank.as_text(params.get("questionText", "")).strip_edges()
	if question_text == "":
		return false
	var raw_game := String(params.get("gameId", "balloon"))
	var game_id := raw_game if raw_game == "worm" or raw_game == "bridge" else "balloon"
	var group_key := "B" if params.get("groupKey") == "B" else "A"
	var current_list: Array = data.settings.customQuestions[game_id][group_key]
	var next_index := current_list.size()
	var custom_id := "custom-%s-%s-%d-%d" % [game_id, group_key, int(Time.get_unix_time_from_system() * 1000.0), randi() % 10000]
	var normalized: Dictionary
	if game_id == "balloon":
		var correct_text := QuestionBank.as_text(params.get("correctOptionText", "")).strip_edges()
		if correct_text == "":
			return false
		var wrongs: Array = []
		for option in QuestionBank.as_array(params.get("wrongOptionTexts")):
			var text := QuestionBank.as_text(option).strip_edges()
			if text != "":
				wrongs.append(text)
		if wrongs.size() < 4:
			var pool_wrongs: Array = []
			for fallback in QuestionBank.fallback_questions("balloon", group_key):
				for option in QuestionBank.answer_choices(fallback):
					var text := QuestionBank.as_text(option.get("text", ""))
					if not option.get("isCorrect", false) and text != "" and text != correct_text and not wrongs.has(text) and not pool_wrongs.has(text):
						pool_wrongs.append(text)
			wrongs.append_array(pool_wrongs.slice(0, 4 - wrongs.size()))
		var options: Array = [{"text": correct_text, "isCorrect": true, "rationale": ""}]
		for text in wrongs.slice(0, 4):
			options.append({"text": text, "isCorrect": false, "rationale": ""})
		normalized = QuestionBank.normalize_question({
			"id": custom_id,
			"questionNumber": next_index + 1,
			"question": question_text,
			"imageUrl": "",
			"hint": "",
			"answerOptions": options,
		}, next_index, group_key, "balloon")
	elif game_id == "bridge":
		var correct_text := QuestionBank.as_text(params.get("correctOptionText", "")).strip_edges()
		if correct_text == "":
			return false
		var wrongs: Array = []
		for option in QuestionBank.as_array(params.get("wrongOptionTexts")):
			var text := QuestionBank.as_text(option).strip_edges()
			if text != "":
				wrongs.append(text)
		var base_question := QuestionBank.create_fill_blank_question(question_text, correct_text, wrongs, {"id": custom_id})
		normalized = QuestionBank.normalize_question(base_question, next_index, group_key, "bridge")
	else:
		var is_true: bool = params.get("correctAnswer", "Doğru") != "Yanlış"
		var base_question := QuestionBank.create_true_false_question(question_text, is_true, {"id": custom_id})
		var value := int(QuestionBank.as_number(params.get("pointValue"), 20))
		if not QuestionBank.WORM_VALUE_OPTIONS.has(value):
			value = 20
		base_question["pointValue"] = value
		base_question["difficulty"] = QuestionBank.difficulty_for_value(value)
		normalized = QuestionBank.normalize_question(base_question, next_index, group_key, "worm")
	current_list.append(normalized)
	_commit()
	return true


func remove_custom_question(game_id: String, group_key: String, question_id: String) -> bool:
	var safe_game := game_id if game_id == "worm" or game_id == "bridge" else "balloon"
	var safe_group := "B" if group_key == "B" else "A"
	var current_list: Array = data.settings.customQuestions[safe_game][safe_group]
	for index in current_list.size():
		if current_list[index].get("id") == question_id:
			current_list.remove_at(index)
			_commit()
			return true
	return false


## Seçilen görseli kopyalayıp özel puzzle listesine ekler.
func add_custom_puzzle_from_file(source_path: String) -> bool:
	var image := Image.load_from_file(source_path)
	if image == null or image.is_empty():
		return false
	var longest := maxi(image.get_width(), image.get_height())
	if longest > 1600:
		var scale := 1600.0 / float(longest)
		image.resize(int(image.get_width() * scale), int(image.get_height() * scale), Image.INTERPOLATE_LANCZOS)
	DirAccess.make_dir_recursive_absolute(CUSTOM_PUZZLE_DIR)
	var puzzle_id := "custom-puzzle-%d-%d" % [int(Time.get_unix_time_from_system() * 1000.0), randi() % 10000]
	var target := "%s/%s.png" % [CUSTOM_PUZZLE_DIR, puzzle_id]
	if image.save_png(target) != OK:
		return false
	data.settings.customPuzzles.append({"id": puzzle_id, "imageUrl": target})
	_commit()
	return true


func remove_custom_puzzle(puzzle_id: String) -> bool:
	var puzzles: Array = data.settings.customPuzzles
	for index in puzzles.size():
		if puzzles[index].get("id") == puzzle_id:
			var path := String(puzzles[index].get("imageUrl", ""))
			if path.begins_with("user://") and FileAccess.file_exists(path):
				DirAccess.remove_absolute(path)
			puzzles.remove_at(index)
			_commit()
			return true
	return false


# ---------------------------------------------------------------------------
# Müzik
# ---------------------------------------------------------------------------

func _update_music() -> void:
	var track := "none"
	match "intro" if on_title else String(data.get("phase", "intro")):
		"winner":
			track = "winner"
		"playing":
			var time_left := get_time_left()
			var tension := is_running() and time_left > 0 and time_left <= TENSION_THRESHOLD_SECONDS
			track = "tension" if tension else "gameplay"
		"puzzleSetup", "intro":
			track = "gameplay"
	Sound.set_track(track)
