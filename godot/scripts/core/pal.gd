class_name Pal
## Renk paleti: web sürümündeki CSS değişkenlerinin birebir karşılıkları.

const INK := Color("#2b1613")
const FG := Color("#fff3df")
const BG := Color("#f0c39d")
const BG_SOFT := Color("#ffd9b7")
const SHADOW := Color("#6d3428")
const ACTIVE_SCORE := Color("#ffe07c")
const PANEL := Color("#fff8ec")
const INK_SHADOW := Color(0.169, 0.086, 0.075, 0.24)
const INK_SHADOW_SOFT := Color(0.169, 0.086, 0.075, 0.2)
const GRID_LINE := Color(0.169, 0.086, 0.075, 0.05)

const RED := Color("#d72d2d")
const RED_HOVER := Color("#ef3c35")
const RED_DARK := Color("#8f171b")
const GREEN := Color("#1f7a3a")
const GREEN_HOVER := Color("#259548")
const GREEN_DARK := Color("#0e4f25")
const BLUE := Color("#2d6fb7")
const BLUE_HOVER := Color("#3b81cd")
const BLUE_DARK := Color("#1f4f87")
const BLUE_CHIP_DARK := Color("#1b4b8e")
const GOLD := Color("#ffd166")

## Buton paletleri: [dolgu, üzerine gelince dolgu, gölge/koyu]
const BUTTONS := {
	"red": [Color("#d72d2d"), Color("#ef3c35"), Color("#8f171b")],
	"green": [Color("#1f7a3a"), Color("#259548"), Color("#0e4f25")],
	"bridge": [Color("#2d6fb7"), Color("#3b81cd"), Color("#1f4f87")],
	"settings": [Color("#3c74b7"), Color("#4f8ad0"), Color("#274d81")],
	"reset": [Color("#2563eb"), Color("#3b82f6"), Color("#1d4ed8")],
	"gold": [Color("#d99a1e"), Color("#eab03a"), Color("#8a5a0b")],
}

const CONFETTI := [
	Color("#42b8e7"), Color("#f7e06e"), Color("#7ccf88"), Color("#ff6b5d"),
	Color("#fff3df"), Color("#42b8e7"), Color("#7ccf88"), Color("#f7e06e"),
]


static func with_alpha(color: Color, alpha: float) -> Color:
	return Color(color.r, color.g, color.b, alpha)
