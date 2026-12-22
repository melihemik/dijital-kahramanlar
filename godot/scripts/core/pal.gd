class_name Pal
## Oyunun renk paleti. Arayüz ve dünyalar aynı canlı oyuncak renklerini paylaşır.

const INK := Color("#2b1c57")
const INK_SOFT := Color("#6a5c98")
const NIGHT := Color("#1b1140")
const CREAM := Color("#fff7e6")
const WHITE := Color("#ffffff")
const GOLD := Color("#ffcf33")
const GOLD_DARK := Color("#f08a0c")
const GREEN := Color("#37c95a")
const GREEN_DARK := Color("#12803c")
const RED := Color("#ff4a5f")
const RED_DARK := Color("#b01439")

## Takım renkleri: ana, açık, koyu, en koyu.
const TEAM := {
	"A": {"main": Color("#2f7dff"), "light": Color("#7cc4ff"), "dark": Color("#1c4fcf"), "deep": Color("#14307f")},
	"B": {"main": Color("#ff7d1f"), "light": Color("#ffc25c"), "dark": Color("#d64a10"), "deep": Color("#7c2609")},
}

## Panel/düğme boyaları: üst, alt, yan kalınlık, çerçeve, yazı, yazı konturu.
const PAINT := {
	"green": [Color("#6be36b"), Color("#22b14c"), Color("#0f7a35"), Color("#ffffff"), Color("#ffffff"), Color("#0c5c2a")],
	"red": [Color("#ff8a7a"), Color("#f0344f"), Color("#a81237"), Color("#ffffff"), Color("#ffffff"), Color("#850c2b")],
	"blue": [Color("#6fc0ff"), Color("#2f7dff"), Color("#1b49bd"), Color("#ffffff"), Color("#ffffff"), Color("#17378f")],
	"orange": [Color("#ffc25c"), Color("#ff7d1f"), Color("#c4410c"), Color("#ffffff"), Color("#ffffff"), Color("#8f2d08")],
	"yellow": [Color("#fff07a"), Color("#ffbf1f"), Color("#d4790a"), Color("#ffffff"), Color("#6b3300"), Color("#fff6cf")],
	"purple": [Color("#c79bff"), Color("#8147f0"), Color("#4f1fb3"), Color("#ffffff"), Color("#ffffff"), Color("#3d1691")],
	"pink": [Color("#ffb0d6"), Color("#ff5fa3"), Color("#bb2468"), Color("#ffffff"), Color("#ffffff"), Color("#8f164c")],
	"teal": [Color("#7df0dc"), Color("#17b8a6"), Color("#0b7a72"), Color("#ffffff"), Color("#ffffff"), Color("#07564f")],
	"white": [Color("#ffffff"), Color("#e9e4ff"), Color("#a99be0"), Color("#ffffff"), Color("#2b1c57"), Color("#ffffff")],
	"cream": [Color("#fffdf5"), Color("#ffeecb"), Color("#e0ab66"), Color("#ffffff"), Color("#2b1c57"), Color("#ffffff")],
	"night": [Color("#4a3a9c"), Color("#2c1f6b"), Color("#170f42"), Color("#ffffff"), Color("#ffffff"), Color("#170f42")],
	"grey": [Color("#d6d3ea"), Color("#a7a2c9"), Color("#756f9e"), Color("#ffffff"), Color("#ffffff"), Color("#5a5482")],
}

const CONFETTI := [
	Color("#ff4a5f"), Color("#ffcf33"), Color("#37c95a"), Color("#2f9dff"),
	Color("#a05bff"), Color("#ff7ab8"), Color("#ff8f2b"), Color("#38e0d0"),
]


static func team(group_key: String, shade: String = "main") -> Color:
	return TEAM["B" if group_key == "B" else "A"][shade]


static func team_paint(group_key: String) -> String:
	return "orange" if group_key == "B" else "blue"


static func with_alpha(color: Color, alpha: float) -> Color:
	return Color(color.r, color.g, color.b, alpha)
