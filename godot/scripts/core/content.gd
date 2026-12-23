class_name Content
## data/*.json içeriği: anlatıcı cümleleri, öğütler, sorular, kelime listeleri.
## Metinleri değiştirmek için yalnızca JSON dosyalarını düzenlemek yeterlidir.

static var _files := {}


static func file(name: String) -> Variant:
	if not _files.has(name):
		var reader := JSON.new()
		var path := "res://data/%s.json" % name
		if reader.parse(FileAccess.get_file_as_string(path)) != OK:
			push_error("İçerik okunamadı: %s (%s)" % [path, reader.get_error_message()])
			_files[name] = {}
		else:
			_files[name] = reader.data
	return _files[name]


static func line(key: String) -> String:
	return String((file("lines") as Dictionary).get(key, ""))


static func words(group: String) -> Array:
	return (file("words") as Dictionary).get(group, [])


static func questions() -> Array:
	return file("questions") as Array


static func tips() -> Array:
	return file("tips") as Array


static func tips_of(game_id: String) -> Array:
	return tips().filter(func(item: Dictionary) -> bool: return item.game == game_id)


static func tip(id: String) -> Dictionary:
	for item: Dictionary in tips():
		if item.id == id:
			return item
	return {}


static func shuffled(list: Array) -> Array:
	var copy := list.duplicate()
	copy.shuffle()
	return copy


## Seçenek yazısından ses dosyası adı (art_src/build_voice.py ile aynı kural).
static func slug(text: String) -> String:
	const FROM := "çğıöşüâîÇĞİÖŞÜI"
	const TO := "cgiosuaicgiosui"
	var plain := ""
	for letter in text:
		var at := FROM.find(letter)
		plain += TO[at] if at >= 0 else letter
	var out := ""
	for letter in plain.to_lower():
		if (letter >= "a" and letter <= "z") or (letter >= "0" and letter <= "9"):
			out += letter
		elif not out.ends_with("_"):
			out += "_"
	return out.trim_prefix("_").trim_suffix("_")
