class_name GameInfo
## Oyun kataloğu: başlık, simge, renk, müzik ve hazırlık kartındaki iki resimli kural.
## Sıra yalnızca gezegendeki dizilişi belirler; çocuk istediği oyunu istediği an açar.

const ORDER: Array[String] = [
	"balloon", "doctor", "maze", "secret", "worm", "door", "tower",
	"match", "trap", "bridge", "photo", "dance", "cup", "puzzle",
]

const INFO := {
	"balloon": {"title": "Nazik Balonlar", "icon": "g_balloon", "paint": "pink", "track": "party",
		"rules": [["tease", "Kötü sözü\npatlat"], ["love", "Güzel sözü\nuçur"]]},
	"worm": {"title": "Dengeli Solucan", "icon": "g_worm", "paint": "green", "track": "garden",
		"rules": [["tablet", "Az ekran"], ["activity", "Çok oyun"]]},
	"bridge": {"title": "Hazine Yolu", "icon": "g_bridge", "paint": "blue", "track": "sea",
		"rules": [["ask", "Soruyu\ndinle"], ["tap", "Doğru taşa\nbas"]]},
	"cup": {"title": "Anahtar Nerede?", "icon": "g_cup", "paint": "purple", "track": "sneaky",
		"rules": [["keyring", "Anahtara\niyi bak"], ["g_cup", "Bardağı\ntakip et"]]},
	"match": {"title": "Hafıza Kartları", "icon": "g_match", "paint": "orange", "track": "care",
		"rules": [["g_match", "İki kart\nçevir"], ["heart", "Aynı olanları\nbul"]]},
	"maze": {"title": "Virüs Avı", "icon": "g_maze", "paint": "red", "track": "action",
		"rules": [["coin", "Verileri\ntopla"], ["shield", "Kalkanla\nyakala"]]},
	"puzzle": {"title": "Yapboz", "icon": "g_puzzle", "paint": "teal", "track": "garden",
		"rules": [["photo", "Bir resim\nseç"], ["g_puzzle", "Parçayı\nsürükle"]]},
	"doctor": {"title": "Tablet Doktoru", "icon": "g_doctor", "paint": "teal", "track": "care",
		"rules": [["cloth", "Doğru aleti\nseç"], ["heart", "Cihazı\niyileştir"]]},
	"trap": {"title": "Tuzak Kapanı", "icon": "g_trap", "paint": "red", "track": "action",
		"rules": [["phishing", "Tuzağı\nkapat"], ["love", "Dosta\ndokunma"]]},
	"secret": {"title": "Sır Kasası", "icon": "g_secret", "paint": "yellow", "track": "sneaky",
		"rules": [["g_secret", "Sırrı\nkasaya at"], ["megaphone", "Ötekini\npanoya at"]]},
	"tower": {"title": "Şifre Kulesi", "icon": "g_tower", "paint": "blue", "track": "party",
		"rules": [["g_tower", "Harfe, sayıya\nbas"], ["birthday", "Kolay olana\nbasma"]]},
	"door": {"title": "Kapıdaki Kim?", "icon": "g_door", "paint": "orange", "track": "sneaky",
		"rules": [["multiplayer", "Arkadaşına\naç"], ["mask", "Yabancıya\naçma"]]},
	"dance": {"title": "Mola Dansı", "icon": "g_dance", "paint": "purple", "track": "dance",
		"rules": [["eye", "Hareketi\nizle"], ["shoe", "Aynısını\nyap"]]},
	"photo": {"title": "Foto Dedektifi", "icon": "g_photo", "paint": "green", "track": "sneaky",
		"rules": [["magnifier", "İki resme\niyi bak"], ["tap", "Farkı bul,\ndokun"]]},
}


static func of(game_id: String) -> Dictionary:
	return INFO.get(game_id, INFO.balloon)


static func title(game_id: String) -> String:
	return String(of(game_id).title)


static func color(game_id: String, shade: int = 1) -> Color:
	return Pal.PAINT[String(of(game_id).paint)][shade]


static func create(game_id: String) -> Level:
	var level: Level
	match game_id:
		"worm":
			level = WormGame.new()
		"bridge":
			level = BridgeGame.new()
		"cup":
			level = CupGame.new()
		"match":
			level = MatchGame.new()
		"maze":
			level = MazeGame.new()
		"puzzle":
			level = PuzzleGame.new()
		"doctor":
			level = DoctorGame.new()
		"trap":
			level = TrapGame.new()
		"secret":
			level = SecretGame.new()
		"tower":
			level = TowerGame.new()
		"door":
			level = DoorGame.new()
		"dance":
			level = DanceGame.new()
		"photo":
			level = PhotoGame.new()
		_:
			level = BalloonGame.new()
			game_id = "balloon"
	level.game_id = game_id
	return level


## Türkçe büyük harf (i -> İ, ı -> I).
static func upper(text: String) -> String:
	return text.replace("i", "İ").replace("ı", "I").to_upper()
