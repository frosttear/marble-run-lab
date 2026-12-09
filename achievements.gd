extends RefCounted

const SAVE_PATH := "user://yangyang_achievements.cfg"
const STAGE_IDS := ["garden", "workshop", "rainbow", "creek", "market", "snow", "lighthouse"]
const ENTRIES := {
	"garden": ["脚印搜查员", "通过积木花园"],
	"workshop": ["弹板实习生", "通过弹弹工坊"],
	"rainbow": ["追光的小爪", "通过彩虹坡道"],
	"creek": ["过桥轻一点", "通过溪谷木桥"],
	"market": ["屋顶赶集猫", "通过屋顶集市"],
	"snow": ["雪地肉垫", "通过雪坡驿站"],
	"lighthouse": ["灯塔捡铃员", "通过潮汐灯塔"],
	"adventure": ["铃铛回家了", "完成整场探险"],
	"first_s": ["爪尖一点光", "第一次获得 S 评价"],
	"all_s": ["七枚闪亮爪印", "同一场探险七关均获得 S 评价"],
	"podium": ["领奖台有爪印", "动物竞速获得前三名"],
	"silver": ["银铃响两声", "动物竞速获得第二名"],
	"gold": ["冠军要挠下巴", "动物竞速获得第一名"],
	"swap": ["今天换个肉垫", "在动物竞速操控另一只小动物出发"],
}
const GALLERY := [
	["羊羊的午睡", "garden", "res://art/gallery/yangyang-nap.webp"],
	["羊羊醒啦", "first_s", "res://art/gallery/yangyang-awake.webp"],
	["枫叶在书架上", "swap", "res://art/gallery/maple-books.webp"],
	["枫叶看过来", "podium", "res://art/gallery/maple-box.webp"],
	["羊羊的绿垫午睡", "workshop", "res://art/gallery/yangyang-green-cushion.webp"],
	["积木花园 · 赛后", "garden", "res://art/gallery/blocks-picnic.webp"],
	["溪谷木桥 · 赛后", "creek", "res://art/gallery/creek-play.webp"],
	["雪坡驿站 · 赛后", "snow", "res://art/gallery/snow-play.webp"],
	["积木花园 · 探险", "garden", "res://art/adventure-results/01.webp"],
	["弹弹工坊 · 探险", "workshop", "res://art/adventure-results/02.webp"],
	["彩虹坡道 · 探险", "rainbow", "res://art/adventure-results/03.webp"],
	["溪谷木桥 · 探险", "creek", "res://art/adventure-results/04.webp"],
	["屋顶集市 · 探险", "market", "res://art/adventure-results/05.webp"],
	["雪坡驿站 · 探险", "snow", "res://art/adventure-results/06.webp"],
	["潮汐灯塔 · 探险", "lighthouse", "res://art/adventure-results/07.webp"],
	["羊羊在盆里", "adventure", "res://art/gallery/yangyang-scratcher.webp"],
]

var unlocked := ConfigFile.new()


func load_progress() -> void:
	unlocked.load(SAVE_PATH)


func has(id: String) -> bool:
	return bool(unlocked.get_value("achievements", id, false))


func earn(ids: Array[String]) -> PackedStringArray:
	var names := PackedStringArray()
	for id in ids:
		if has(id):
			continue
		unlocked.set_value("achievements", id, true)
		names.append(ENTRIES[id][0])
	if not names.is_empty() and unlocked.save(SAVE_PATH) != OK:
		push_warning("Could not save achievements")
	return names
