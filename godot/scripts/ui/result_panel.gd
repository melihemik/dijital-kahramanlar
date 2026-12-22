class_name ResultPanel
extends Control
## Oyun sonu: yıldızlar, kazanılan öğüt çıkartması, sıradaki şapkaya kalan yol.
## Kazanan ya da kaybeden yoktur; çocuk ya tekrar oynar ya da başka oyun seçer.

signal chosen(action: String)

var _earned := 1
var _reward := {}
var _note := ""
var _done := false


static func create(earned: int, reward: Dictionary, note: String = "") -> ResultPanel:
	var panel := ResultPanel.new()
	panel._earned = earned
	panel._reward = reward
	panel._note = note
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return panel


func _ready() -> void:
	Safe.fit(self)
	_build.call_deferred()


func _build() -> void:
	# Fazladan satır varken her şey biraz sıkışır ki düğmeler ekranın kenarına dayanmasın.
	var tight := 0.8 if _note != "" else 1.0
	var column := Toy.vbox(26 * tight)
	add_child(column)
	column.anchor_left = 0.34
	column.anchor_right = 1.0
	column.anchor_bottom = 1.0
	var room := size.x * 0.66
	var word: String = ["GÜZEL OYNADIN!", "HARİKA!", "MUHTEŞEM!"][_earned - 1]
	var banner := PopText.rainbow(word, minf(140.0, 140.0 * room / maxf(1.0, Toy.widest_line(word, 150))))
	banner.wave = true
	banner.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	column.add_child(banner)
	var stars := Toy.hbox(6)
	var tray := _star_tray(stars, tight)
	column.add_child(tray)
	Toy.pop_in(tray, 0.2, 0.4)
	for i in 3:
		var star := Toy.icon("star" if i < _earned else "star_off", (190 if i == 1 else 158) * tight)
		star.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		stars.add_child(star)
		Toy.pop_in(star, 0.5 + 0.2 * i)
	if _note != "":
		var note := Toy.card(Toy.label(_note, 52, Color.WHITE), "purple", Vector2(40, 4), {"radius": 44.0})
		note.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		column.add_child(note)
		Toy.pop_in(note, 1.1)
	var tip: Dictionary = _reward.get("tip", {})
	var card: TipCard = null
	if not tip.is_empty():
		card = TipCard.create(tip, minf(room - 20.0, 1080.0), bool(_reward.get("new_tip", false)))
		card.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		column.add_child(card)
		Toy.conceal(card)
	var gift := _gift_row()
	if gift != null:
		column.add_child(gift)
		Toy.pop_in(gift, 1.75)
	var row := Toy.hbox(34)
	column.add_child(row)
	var again := ToyButton.create("TEKRAR", "blue", "restart", 62)
	var other := ToyButton.create("BAŞKA OYUN", "green", "planet", 62)
	for button: ToyButton in [again, other]:
		button.padding = Vector2(48, 20)
		row.add_child(button)
	again.pressed.connect(_choose.bind("again"))
	other.pressed.connect(_choose.bind("planet"))
	Toy.pop_in(again, 1.5)
	Toy.pop_in(other, 1.62)
	Voice.say("result_%d" % _earned)
	if not tip.is_empty():
		Voice.then(["tip_" + String(tip.id)])
	await get_tree().process_frame
	banner.pop_in(0.0)
	for i in _earned:
		get_tree().create_timer(0.55 + 0.2 * i, false).timeout.connect(Sound.play_sfx.bind("star", 1.0 + 0.12 * i))
	if card != null:
		card.modulate.a = 1.0
		Toy.pop_in(card, 1.0)
	await get_tree().create_timer(2.4, false).timeout
	if _done:
		return
	other.pulse = true
	var hat := String(_reward.get("hat", ""))
	if hat != "":
		_show_hat(hat)


## Yıldızlar, oyundaki yıldız yoluna benzeyen koyu bir yuvada durur; arkada ne olursa olsun seçilir.
func _star_tray(stars: Control, zoom: float) -> Control:
	var tray := Toy.margin(stars, 52 * zoom, 0, 52 * zoom, 0)
	tray.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	tray.draw.connect(func() -> void:
		var middle := tray.size.y * 0.5 + 4.0
		var end := 78.0 * zoom
		for layer: Array in [[156.0, Color(0.10, 0.05, 0.25, 0.28), 12.0], [156.0, Color.WHITE, 0.0], [138.0, Pal.INK, 0.0], [126.0, Color("#4a3a8f"), 4.0]]:
			var half: float = end - (156.0 - float(layer[0])) * 0.5
			var y: float = middle + float(layer[2])
			tray.draw_circle(Vector2(end, y), half, layer[1], true, -1.0, true)
			tray.draw_circle(Vector2(tray.size.x - end, y), half, layer[1], true, -1.0, true)
			tray.draw_rect(Rect2(end, y - half, tray.size.x - end * 2.0, half * 2.0), layer[1])
	)
	return tray


## Sıradaki şapkaya kaç yıldız kaldığını gösteren çubuk.
func _gift_row() -> Control:
	var next := Wardrobe.next(Progress.stars)
	if next.is_empty():
		return null
	var row := Toy.hbox(18)
	row.add_child(Toy.icon("gift", 74))
	var left := int(next.stars) - Progress.stars
	var text := Toy.title("Yeni şapkaya %d yıldız!" % left, 44, Color.WHITE, Pal.INK, 0.24)
	row.add_child(text)
	row.add_child(Toy.icon("star", 62))
	return row


func _show_hat(hat: String) -> void:
	var box := GiftBox.create(hat)
	get_parent().add_child(box)
	box.closed.connect(func(wear_now: bool) -> void:
		if wear_now:
			Progress.wear(hat)
			_choose("wardrobe")
	)


func _choose(action: String) -> void:
	if _done:
		return
	_done = true
	Voice.stop()
	chosen.emit(action)
