class_name Wardrobe
## Kahramanın şapkaları ve kaç yıldızda açıldıkları. Modeller: assets/models/hat_<id>.glb

const HATS := [
	{"id": "party", "title": "Parti Külahı", "stars": 3},
	{"id": "cap", "title": "Kasket", "stars": 8},
	{"id": "flowers", "title": "Çiçek Tacı", "stars": 15},
	{"id": "chef", "title": "Aşçı Şapkası", "stars": 24},
	{"id": "bunny", "title": "Tavşan Kulakları", "stars": 35},
	{"id": "pirate", "title": "Korsan Şapkası", "stars": 48},
	{"id": "wizard", "title": "Sihirbaz Şapkası", "stars": 62},
	{"id": "propeller", "title": "Pervaneli Şapka", "stars": 78},
	{"id": "cowboy", "title": "Kovboy Şapkası", "stars": 95},
	{"id": "dino", "title": "Dinozor Başlığı", "stars": 115},
	{"id": "crown", "title": "Altın Taç", "stars": 140},
]


static func info(hat_id: String) -> Dictionary:
	for item: Dictionary in HATS:
		if item.id == hat_id:
			return item
	return {}


## Şapkayı açan yıldız sayısı; böyle bir şapka yoksa -1.
static func price(hat_id: String) -> int:
	return int(info(hat_id).get("stars", -1))


## Sıradaki kilitli şapka (hepsi açıldıysa boş).
static func next(stars: int) -> Dictionary:
	for item: Dictionary in HATS:
		if int(item.stars) > stars:
			return item
	return {}


## Bir önceki şapkadan sıradakine kadar ne kadar yol alındığı (0..1).
static func progress(stars: int) -> float:
	var from := 0
	for item: Dictionary in HATS:
		if int(item.stars) > stars:
			return float(stars - from) / float(int(item.stars) - from)
		from = int(item.stars)
	return 1.0
