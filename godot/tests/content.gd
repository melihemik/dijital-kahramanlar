extends SceneTree
## İçerik denetimi: her simge, ses ve metin yerinde mi?
## Çalıştır: godot --headless --path godot -s res://tests/content.gd

var problems: Array[String] = []
var voices := {}
var used := {}
# Oyunun sınıfları otomatik yüklenenlere bağlıdır; onlar hazır olunca yüklenir.
var toy: GDScript
var content: GDScript
var info: GDScript


func _initialize() -> void:
	await process_frame
	toy = load("res://scripts/ui/toy.gd")
	content = load("res://scripts/core/content.gd")
	info = load("res://scripts/core/game_info.gd")
	voices = JSON.parse_string(FileAccess.get_file_as_string("res://assets/voice/index.json"))
	_lines()
	_tips()
	_questions()
	_words()
	_scripts()
	for key: String in voices:
		if not used.has(key):
			problems.append("kullanılmayan ses: " + key)
	for text in problems:
		print("  ! ", text)
	print("içerik denetimi: %d ses, %d sorun" % [voices.size(), problems.size()])
	quit(0 if problems.is_empty() else 1)


func _voice(key: String, where: String) -> void:
	used[key] = true
	if not voices.has(key) or not ResourceLoader.exists("res://assets/voice/%s.ogg" % key):
		problems.append("ses yok: %s (%s)" % [key, where])


func _icon(name: String, where: String) -> void:
	if not name.ends_with("_") and root.get_node("Assets").picture(name) == null:
		problems.append("simge yok: %s (%s)" % [name, where])


func _lines() -> void:
	for key: String in content.file("lines"):
		_voice(key, "lines.json")


func _tips() -> void:
	var seen := {}
	for tip: Dictionary in content.tips():
		if seen.has(tip.id):
			problems.append("aynı öğüt iki kez: " + String(tip.id))
		seen[tip.id] = true
		if not info.INFO.has(tip.game):
			problems.append("öğüdün oyunu yok: " + String(tip.id))
		_icon(tip.icon, "öğüt " + String(tip.id))
		_voice("tip_" + String(tip.id), "tips.json")
	for id: String in info.ORDER:
		if content.tips_of(id).size() < 3:
			problems.append("öğüdü az oyun: " + id)


func _questions() -> void:
	for item: Dictionary in content.questions():
		var name := "soru %d" % int(item.id)
		_voice("q_%d" % int(item.id), name)
		_voice("why_%d" % int(item.id), name)
		if item.options.size() != 3:
			problems.append(name + ": üç seçenek olmalı")
		for option: Dictionary in item.options:
			_icon(option.icon, name)
			_voice("opt_" + content.slug(option.text), name)


func _words() -> void:
	for card: Dictionary in content.words("cards"):
		_icon(card.id, "kart")
		_voice("card_" + String(card.id), "kart")
	for group: String in ["private", "public"]:
		for card: Dictionary in content.words(group):
			_icon(card.id, group)
			_voice("secret_" + String(card.id), group)


## Oyun bilgileri ve betiklerde adı geçen simge ve cümleler.
func _scripts() -> void:
	for id: String in info.INFO:
		_icon("g_" + id, id)
		for rule: Array in info.INFO[id].rules:
			_icon(rule[0], id)
	var lines: Dictionary = content.file("lines")
	var how: GDScript = load("res://scripts/core/how_to.gd")
	for id: String in info.ORDER:
		var steps: Array = how.call("of", id)
		if steps.size() < 2:
			problems.append("öğreticisi eksik oyun: " + id)
		for i in steps.size():
			if not lines.has(how.call("line", id, i)):
				problems.append("öğretici cümlesi yok: %s" % how.call("line", id, i))
			for picture: Variant in steps[i][1]:
				if picture is String and not picture in ["hero", "watch", "find", "copy", "look"]:
					_icon(picture, "öğretici " + id)
	var call_icon := RegEx.create_from_string("Toy\\.icon\\(\"([a-z0-9_]+)\"|round_icon\\(\"([a-z0-9_]+)\"")
	var call_voice := RegEx.create_from_string("Voice\\.(?:say|then|chirp|random)\\(\"([a-z0-9_]+)\"|tell\\(\"([a-z0-9_]+)\"")
	for path in _files("res://scripts"):
		var text := FileAccess.get_file_as_string(path)
		for found in call_icon.search_all(text):
			_icon(found.get_string(1) + found.get_string(2), path.get_file())
		for found in call_voice.search_all(text):
			var key := found.get_string(1) + found.get_string(2)
			if not key.ends_with("_") and not lines.has(key):
				problems.append("cümle yok: %s (%s)" % [key, path.get_file()])


func _files(folder: String) -> Array[String]:
	var list: Array[String] = []
	for name in DirAccess.get_files_at(folder):
		if name.ends_with(".gd"):
			list.append(folder + "/" + name)
	for name in DirAccess.get_directories_at(folder):
		list.append_array(_files(folder + "/" + name))
	return list
