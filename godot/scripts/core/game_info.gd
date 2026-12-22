class_name GameInfo
## Oyunların vitrin bilgileri: simge, renk ve üç adımlık resimli kural.

const INFO := {
	"balloon": {
		"title": "Balon Oyunu", "icon": "g_balloon", "paint": "pink",
		"rules": [["question", "Soruyu oku"], ["g_balloon", "Doğru cevabı\ntaşıyan balonu patlat"], ["star", "Doğru +10\nYanlış -10"]],
	},
	"worm": {
		"title": "Solucan Oyunu", "icon": "g_worm", "paint": "green",
		"rules": [["keys", "Yön tuşlarıyla ya da\nsürükleyerek yönet"], ["strawberry", "Meyveyi ye,\nsoruyu cevapla"], ["star", "Büyük meyve\ndaha çok puan"]],
	},
	"bridge": {
		"title": "Boşluk Doldurma", "icon": "g_bridge", "paint": "blue",
		"rules": [["pencil", "Boşluğa uygun\nkelimeyi seç"], ["right", "Her doğruda bir\ntaş ileri zıpla"], ["g_bridge", "5 adımda\nhazineye ulaş"]],
	},
	"cup": {
		"title": "Bardak Oyunu", "icon": "g_cup", "paint": "purple",
		"rules": [["shield", "Nesnenin yerini\naklında tut"], ["g_cup", "Karışan bardağı\ngözünle takip et"], ["hand", "Doğru bardağı\nseç"]],
	},
	"match": {
		"title": "Eşleştirme", "icon": "g_match", "paint": "orange",
		"rules": [["g_match", "İki kart çevir"], ["heart", "Aynı olanları\neşleştir"], ["star", "Her çift +5"]],
	},
	"maze": {
		"title": "Virüs Avı", "icon": "g_maze", "paint": "red",
		"rules": [["keys", "Kahramanı\nşehirde yönet"], ["coin", "Veri parçalarını\ntopla"], ["shield", "Kalkanı al,\nvirüsleri yakala"]],
	},
	"puzzle": {
		"title": "Puzzle Oyunu", "icon": "g_puzzle", "paint": "teal",
		"rules": [["picture", "Resme iyi bak"], ["hand", "Parçayı yerine\nsürükle"], ["star", "Her parça +10"]],
	},
}


static func of(game_id: String) -> Dictionary:
	return INFO.get(game_id, INFO.balloon)


static func title(game: Dictionary) -> String:
	var info := of(String(game.get("id", "")))
	return String(game.get("title", info.title))


## Türkçe büyük harf (i -> İ, ı -> I).
static func upper(text: String) -> String:
	return text.replace("i", "İ").replace("ı", "I").to_upper()
