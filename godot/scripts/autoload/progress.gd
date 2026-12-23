extends Node
## Çocuğun ilerlemesi: oyun başına en iyi yıldız, toplanan yıldızlar, çıkartmalar, seçili kahraman ve şapka.
## Yalnızca cihazda saklanır; ad, yaş gibi hiçbir kişisel bilgi tutulmaz.

signal changed

const SAVE_PATH := "user://ilerleme.json"
const VERSION := 1
const LEVELS := 5

## Denemeler çocuğun kaydına dokunmasın diye değiştirilebilir.
var path := SAVE_PATH
var hero := "hero_a"
var hat := ""
## Bugüne kadar toplanan yıldızların toplamı; şapkaları bu açar.
var stars := 0
## oyun -> 0..3
var best := {}
## oyun -> kaç kez bitirildi
var plays := {}
## oyun -> 1..5; iyi oynadıkça artar, zorlandıkça azalır
var levels := {}
var stickers: Array[String] = []
## Öğreticisi görülen oyunlar
var learned: Array[String] = []
var last_game := "balloon"
## Kazanılıp henüz dolapta görülmeyen şapkalar ve albümde bakılmayan çıkartmalar.
var fresh: Array[String] = []

var _dirty := false
var _wait := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_load()


func _process(delta: float) -> void:
	if _dirty:
		_wait -= delta
		if _wait <= 0.0:
			save_now()


func _notification(what: int) -> void:
	if what in [NOTIFICATION_WM_CLOSE_REQUEST, NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_EXIT_TREE] and _dirty:
		save_now()


func level_of(game_id: String) -> int:
	return clampi(int(levels.get(game_id, 1)), 1, LEVELS)


func best_of(game_id: String) -> int:
	return clampi(int(best.get(game_id, 0)), 0, 3)


## Biten oyunu işler. Dönen sözlük: tip (öğüt), new_tip, hat (yeni açılan şapka ya da "").
func finish(game_id: String, earned: int) -> Dictionary:
	earned = clampi(earned, 1, 3)
	var before := stars
	stars += earned
	best[game_id] = maxi(best_of(game_id), earned)
	plays[game_id] = int(plays.get(game_id, 0)) + 1
	levels[game_id] = clampi(level_of(game_id) + (1 if earned == 3 else (-1 if earned == 1 else 0)), 1, LEVELS)
	last_game = game_id
	var tip := {}
	var is_new := false
	var own: Array = Content.tips_of(game_id)
	for item: Dictionary in own:
		if not stickers.has(String(item.id)):
			tip = item
			is_new = true
			stickers.append(String(item.id))
			fresh.append(String(item.id))
			break
	if tip.is_empty() and not own.is_empty():
		tip = own.pick_random()
	var opened := ""
	for item: Dictionary in Wardrobe.HATS:
		if int(item.stars) > before and int(item.stars) <= stars:
			opened = String(item.id)
			fresh.append("hat_" + opened)
	touch()
	return {"tip": tip, "new_tip": is_new, "hat": opened}


## Oyunun nasıl oynandığı gösterildi mi?
func knows(game_id: String) -> bool:
	return learned.has(game_id)


func learn(game_id: String) -> void:
	if not learned.has(game_id):
		learned.append(game_id)
		touch()


func has_hat(hat_id: String) -> bool:
	return hat_id == "" or stars >= Wardrobe.price(hat_id)


func wear(hat_id: String) -> void:
	if has_hat(hat_id):
		hat = hat_id
		touch()


func choose_hero(kind: String) -> void:
	hero = kind if kind in ["hero_a", "hero_b"] else "hero_a"
	touch()


func mark_seen(key: String) -> void:
	if fresh.has(key):
		fresh.erase(key)
		touch()


func reset() -> void:
	hat = ""
	stars = 0
	best = {}
	plays = {}
	levels = {}
	stickers = []
	learned = []
	fresh = []
	last_game = "balloon"
	touch()
	save_now()


## Değişikliği duyurur ve kısa süre sonra diske yazar.
func touch() -> void:
	_dirty = true
	_wait = 0.4
	changed.emit()


func save_now() -> void:
	_dirty = false
	var draft := path + ".tmp"
	var file := FileAccess.open(draft, FileAccess.WRITE)
	if file == null:
		return
	file.store_string(JSON.stringify({
		"version": VERSION, "hero": hero, "hat": hat, "stars": stars, "best": best, "plays": plays,
		"levels": levels, "stickers": stickers, "fresh": fresh, "learned": learned, "last_game": last_game,
	}, "\t"))
	file.close()
	# Yarım kalan yazma eski kaydı bozmasın.
	DirAccess.rename_absolute(draft, path)


func _load() -> void:
	if not FileAccess.file_exists(path):
		return
	var reader := JSON.new()
	if reader.parse(FileAccess.get_file_as_string(path)) != OK or not reader.data is Dictionary:
		return
	var data: Dictionary = reader.data
	if _whole(data.get("version")) != VERSION:
		return
	stars = maxi(0, _whole(data.get("stars")))
	hero = "hero_b" if str(data.get("hero")) == "hero_b" else "hero_a"
	for game_id: String in GameInfo.ORDER:
		best[game_id] = clampi(_whole(_part(data, "best").get(game_id)), 0, 3)
		plays[game_id] = maxi(0, _whole(_part(data, "plays").get(game_id)))
		levels[game_id] = clampi(_whole(_part(data, "levels").get(game_id)), 1, LEVELS)
	for id: Variant in _list(data, "stickers"):
		if not Content.tip(str(id)).is_empty() and not stickers.has(str(id)):
			stickers.append(str(id))
	for key: Variant in _list(data, "fresh"):
		fresh.append(str(key))
	for id: Variant in _list(data, "learned"):
		if GameInfo.ORDER.has(str(id)):
			learned.append(str(id))
	if GameInfo.ORDER.has(str(data.get("last_game"))):
		last_game = str(data.last_game)
	var wanted := str(data.get("hat"))
	hat = wanted if Wardrobe.price(wanted) >= 0 and has_hat(wanted) else ""


## Bozuk ya da elle değiştirilmiş kayıtta beklenmeyen türler sıfır sayılır.
func _whole(value: Variant) -> int:
	return int(value) if value is float or value is int else 0


func _part(data: Dictionary, key: String) -> Dictionary:
	return data[key] if data.get(key) is Dictionary else {}


func _list(data: Dictionary, key: String) -> Array:
	return data[key] if data.get(key) is Array else []
