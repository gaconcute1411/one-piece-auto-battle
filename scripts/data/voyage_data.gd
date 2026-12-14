class_name VoyageData
extends RefCounted
## Đại Hải Trình: 6 chương × 10 ải. Nguồn duy nhất của đội địch, thời tiết, mục tiêu và boss chiến dịch.
##
## Mỗi ải: {"enemies": [...], "goal": {...}, "weather": "" (có thể bỏ), "elite": true (có thể bỏ)}.
## Ải thứ 10 của mỗi chương là trận boss; boss luôn đứng đầu danh sách "enemies".
## Sức mạnh địch vẫn theo GameState.campaign_enemy_scale(), không đặt ở đây.
##
## Ba sao của một ải là ba mục tiêu độc lập, cộng dồn qua nhiều lần chơi:
##   bit 0 = thắng · bit 1 = mất tối đa 1 nhân vật · bit 2 = mục tiêu riêng của ải ("goal").
## Loại goal:
##   {"type": "no_loss"}                                  không ai gục
##   {"type": "rounds", "value": 8}                       thắng trong tối đa 8 lượt
##   {"type": "max_ur", "value": 3}                       ra trận với tối đa 3 nhân vật UR
##   {"type": "group", "group": "straw_hat", "value": 2}  có ít nhất 2 thành viên nhóm cộng hưởng
##   {"type": "role_max", "role": "healer", "value": 0}   tối đa N nhân vật có vai trò đó
##   {"type": "role_min", "role": "warrior", "value": 1}  tối thiểu N nhân vật có vai trò đó

const STAGES_PER_CHAPTER := 10
const STAR_WIN := 1
const STAR_ALIVE := 2
const STAR_GOAL := 4

const CHAPTERS := [
	{
		"id": "east_blue", "name": "Biển Đông", "subtitle": "Khởi đầu của một huyền thoại", "color": "3f9bd8",
		"intro": "Con tàu nhỏ vừa rời bến. Tin về một băng hải tặc mới đã lọt đến tai tên hề Buggy.",
		"outro": "Buggy tháo chạy, tờ truy nã đầu tiên của bạn được dán khắp Biển Đông.",
		"boss": "buggy", "boss_rule": "buggy_split",
		"stages": [
			{"enemies": ["zoro", "chopper", "reiju"], "goal": {"type": "no_loss"}},
			{"enemies": ["zoro", "jinbei", "chopper", "reiju"], "goal": {"type": "rounds", "value": 10}},
			{"enemies": ["jinbei", "zoro", "vivi", "chopper", "reiju"], "goal": {"type": "group", "group": "straw_hat", "value": 2}},
			{"enemies": ["jinbei", "zoro", "sabo", "vivi", "reiju"], "goal": {"type": "role_min", "role": "healer", "value": 1}},
			{"enemies": ["mihawk", "zoro", "jinbei", "vivi", "chopper", "reiju"], "elite": true, "goal": {"type": "no_loss"}},
			{"enemies": ["jinbei", "zoro", "ace", "sabo", "chopper", "vivi"], "goal": {"type": "max_ur", "value": 4}},
			{"enemies": ["jozu", "zoro", "law", "reiju", "vivi", "chopper"], "goal": {"type": "role_min", "role": "mage", "value": 2}},
			{"enemies": ["jinbei", "jozu", "sabo", "ace", "reiju", "chopper"], "weather": "fog", "goal": {"type": "rounds", "value": 10}},
			{"enemies": ["zoro", "jinbei", "mihawk", "ace", "vivi", "chopper"], "elite": true, "goal": {"type": "role_max", "role": "assassin", "value": 1}},
			{"enemies": ["buggy", "jinbei", "zoro", "mihawk", "reiju", "vivi"], "goal": {"type": "no_loss"}},
		],
	},
	{
		"id": "alabasta", "name": "Alabasta", "subtitle": "Âm mưu giữa biển cát", "color": "e0a54a",
		"intro": "Vương quốc cát đang khô kiệt. Những sợi tơ vô hình của Doflamingo giật dây cả hai phe.",
		"outro": "Mưa trở lại trên Alabasta. Vivi tiễn con tàu bằng một cánh tay giơ cao.",
		"boss": "doflamingo", "boss_rule": "doflamingo_strings",
		"stages": [
			{"enemies": ["kuma", "zoro", "vivi", "reiju", "law", "chopper"], "weather": "heat", "goal": {"type": "role_max", "role": "healer", "value": 0}},
			{"enemies": ["jinbei", "zoro", "boa_hancock", "vivi", "ace", "reiju"], "goal": {"type": "rounds", "value": 10}},
			{"enemies": ["kuma", "jozu", "law", "boa_hancock", "vivi", "sabo"], "goal": {"type": "max_ur", "value": 3}},
			{"enemies": ["jinbei", "kuma", "ace", "sabo", "vivi", "chopper"], "weather": "heat", "goal": {"type": "role_min", "role": "warrior", "value": 2}},
			{"enemies": ["boa_hancock", "kuma", "jinbei", "law", "mihawk", "reiju"], "elite": true, "goal": {"type": "no_loss"}},
			{"enemies": ["jozu", "zoro", "boa_hancock", "reiju", "ivankov", "ace"], "goal": {"type": "group", "group": "warlords", "value": 1}},
			{"enemies": ["kuma", "jinbei", "teach", "law", "vivi", "reiju"], "weather": "heat", "goal": {"type": "rounds", "value": 9}},
			{"enemies": ["jozu", "kuma", "sabo", "boa_hancock", "ivankov", "chopper"], "goal": {"type": "group", "group": "logia", "value": 2}},
			{"enemies": ["teach", "kuma", "jinbei", "boa_hancock", "law", "mihawk"], "elite": true, "goal": {"type": "role_min", "role": "vanguard", "value": 2}},
			{"enemies": ["doflamingo", "kuma", "jinbei", "boa_hancock", "law", "vivi"], "weather": "heat", "goal": {"type": "no_loss"}},
		],
	},
	{
		"id": "skypiea", "name": "Skypiea", "subtitle": "Cơn thịnh nộ của thần sấm", "color": "7fd0ff",
		"intro": "Dòng hải lưu hất con tàu lên biển mây. Trên đó có kẻ tự xưng là Thần.",
		"outro": "Chuông vàng ngân vang. Biển mây thôi nổ tiếng sấm.",
		"boss": "enel", "boss_rule": "enel_thunder",
		"stages": [
			{"enemies": ["jozu", "zoro", "ace", "sabo", "marco", "vivi"], "goal": {"type": "role_min", "role": "support", "value": 1}},
			{"enemies": ["kuma", "jinbei", "kizaru", "ace", "chopper", "reiju"], "weather": "storm", "goal": {"type": "rounds", "value": 9}},
			{"enemies": ["jozu", "zoro", "aokiji", "sabo", "marco", "law"], "goal": {"type": "max_ur", "value": 3}},
			{"enemies": ["jinbei", "kuma", "rayleigh", "ace", "shirahoshi", "vivi"], "weather": "fog", "goal": {"type": "group", "group": "martial", "value": 2}},
			{"enemies": ["rayleigh", "jozu", "zoro", "kizaru", "marco", "sabo"], "elite": true, "weather": "storm", "goal": {"type": "no_loss"}},
			{"enemies": ["kuma", "jinbei", "boa_hancock", "ace", "mansherry", "reiju"], "goal": {"type": "role_max", "role": "healer", "value": 1}},
			{"enemies": ["jozu", "zoro", "kizaru", "aokiji", "vivi", "chopper"], "weather": "storm", "goal": {"type": "group", "group": "logia", "value": 2}},
			{"enemies": ["jozu", "kuma", "teach", "sabo", "marco", "ivankov"], "weather": "fog", "goal": {"type": "role_min", "role": "assassin", "value": 1}},
			{"enemies": ["rayleigh", "jinbei", "jozu", "kizaru", "ace", "marco"], "elite": true, "goal": {"type": "rounds", "value": 9}},
			{"enemies": ["enel", "jozu", "kuma", "kizaru", "sabo", "marco"], "weather": "storm", "goal": {"type": "no_loss"}},
		],
	},
	{
		"id": "impel_down", "name": "Impel Down", "subtitle": "Cuộc vượt ngục tuyệt vọng", "color": "b25ad6",
		"intro": "Sáu tầng ngục dưới đáy biển. Muốn cứu đồng đội, chỉ còn cách đi xuống.",
		"outro": "Cánh cổng công lý mở ra trong vài giây. Vừa đủ cho một con tàu.",
		"boss": "magellan", "boss_rule": "magellan_venom",
		"stages": [
			{"enemies": ["kuma", "jinbei", "buggy", "reiju", "ivankov", "sabo"], "goal": {"type": "role_min", "role": "healer", "value": 1}},
			{"enemies": ["jozu", "zoro", "buggy", "reiju", "vivi", "law"], "weather": "heat", "goal": {"type": "max_ur", "value": 3}},
			{"enemies": ["kuma", "jinbei", "ivankov", "shirahoshi", "ace", "boa_hancock"], "goal": {"type": "rounds", "value": 10}},
			{"enemies": ["jozu", "kuma", "doflamingo", "reiju", "ivankov", "buggy"], "weather": "fog", "goal": {"type": "role_min", "role": "vanguard", "value": 2}},
			{"enemies": ["teach", "kuma", "jinbei", "buggy", "ivankov", "boa_hancock"], "elite": true, "goal": {"type": "no_loss"}},
			{"enemies": ["jinbei", "zoro", "aokiji", "reiju", "law", "ivankov"], "weather": "heat", "goal": {"type": "role_max", "role": "healer", "value": 0}},
			{"enemies": ["jozu", "jinbei", "doflamingo", "teach", "shirahoshi", "vivi"], "goal": {"type": "group", "group": "warlords", "value": 2}},
			{"enemies": ["kuma", "garp", "buggy", "reiju", "ivankov", "marco"], "weather": "storm", "goal": {"type": "rounds", "value": 9}},
			{"enemies": ["teach", "garp", "kuma", "doflamingo", "ivankov", "reiju"], "elite": true, "weather": "heat", "goal": {"type": "role_min", "role": "support", "value": 2}},
			{"enemies": ["magellan", "kuma", "jinbei", "doflamingo", "reiju", "ivankov"], "goal": {"type": "no_loss"}},
		],
	},
	{
		"id": "marineford", "name": "Marineford", "subtitle": "Cuộc chiến thay đổi thời đại", "color": "dfe6f2",
		"intro": "Toàn bộ sức mạnh Hải quân dàn trận trước vịnh băng. Không còn đường vòng.",
		"outro": "Khói tan trên quảng trường. Thời đại cũ khép lại, tên bạn được nhắc đến ở Tân Thế Giới.",
		"boss": "sengoku", "boss_rule": "sengoku_buddha",
		"stages": [
			{"enemies": ["garp", "jozu", "kizaru", "aokiji", "law", "reiju"], "goal": {"type": "max_ur", "value": 4}},
			{"enemies": ["jozu", "zoro", "akainu", "kizaru", "vivi", "chopper"], "weather": "fog", "goal": {"type": "rounds", "value": 9}},
			{"enemies": ["garp", "kuma", "aokiji", "boa_hancock", "mihawk", "marco"], "goal": {"type": "group", "group": "whitebeard_crew", "value": 1}},
			{"enemies": ["garp", "jinbei", "akainu", "aokiji", "doflamingo", "reiju"], "weather": "heat", "goal": {"type": "role_min", "role": "mage", "value": 2}},
			{"enemies": ["akainu", "garp", "kuma", "kizaru", "aokiji", "law"], "elite": true, "goal": {"type": "no_loss"}},
			{"enemies": ["garp", "jozu", "mihawk", "doflamingo", "boa_hancock", "marco"], "goal": {"type": "role_max", "role": "assassin", "value": 0}},
			{"enemies": ["garp", "kuma", "akainu", "kizaru", "teach", "reiju"], "weather": "storm", "goal": {"type": "group", "group": "martial", "value": 3}},
			{"enemies": ["jozu", "garp", "aokiji", "magellan", "mihawk", "vivi"], "weather": "fog", "goal": {"type": "max_ur", "value": 2}},
			{"enemies": ["akainu", "garp", "jozu", "aokiji", "kizaru", "mihawk"], "elite": true, "goal": {"type": "rounds", "value": 9}},
			{"enemies": ["sengoku", "garp", "akainu", "aokiji", "kizaru", "mihawk"], "goal": {"type": "no_loss"}},
		],
	},
	{
		"id": "wano", "name": "Wano", "subtitle": "Thách thức Hoàng đế biển cả", "color": "ef5a5a",
		"intro": "Hoa anh đào rơi trên đảo quỷ. Kaido đang chờ một kẻ đủ sức khiến hắn gục ngã.",
		"outro": "Rồng xanh rơi khỏi bầu trời. Từ hôm nay, cả biển cả biết tên thuyền trưởng của bạn.",
		"boss": "kaido", "boss_rule": "kaido_rage",
		"stages": [
			{"enemies": ["oden", "zoro", "mihawk", "law", "marco", "vivi"], "goal": {"type": "role_min", "role": "warrior", "value": 2}},
			{"enemies": ["jozu", "oden", "big_mom", "sabo", "reiju", "chopper"], "weather": "heat", "goal": {"type": "max_ur", "value": 3}},
			{"enemies": ["whitebeard", "jozu", "ace", "marco", "law", "shirahoshi"], "goal": {"type": "rounds", "value": 10}},
			{"enemies": ["oden", "garp", "shanks", "rayleigh", "mansherry", "dragon"], "weather": "fog", "goal": {"type": "group", "group": "straw_hat", "value": 2}},
			{"enemies": ["big_mom", "oden", "jinbei", "teach", "doflamingo", "marco"], "elite": true, "goal": {"type": "no_loss"}},
			{"enemies": ["whitebeard", "oden", "shanks", "ace", "marco", "ivankov"], "weather": "storm", "goal": {"type": "role_min", "role": "vanguard", "value": 2}},
			{"enemies": ["garp", "kuma", "big_mom", "teach", "dragon", "law"], "goal": {"type": "role_max", "role": "healer", "value": 1}},
			{"enemies": ["whitebeard", "jozu", "shanks", "mihawk", "marco", "mansherry"], "weather": "fog", "goal": {"type": "max_ur", "value": 2}},
			{"enemies": ["shanks", "whitebeard", "oden", "big_mom", "teach", "marco"], "elite": true, "weather": "storm", "goal": {"type": "rounds", "value": 10}},
			{"enemies": ["kaido", "oden", "whitebeard", "big_mom", "teach", "shanks"], "goal": {"type": "no_loss"}},
		],
	},
]


static func stage_count() -> int:
	return CHAPTERS.size() * STAGES_PER_CHAPTER


static func has_stage(stage: int) -> bool:
	return stage >= 1 and stage <= stage_count()


## Chỉ số chương (0..5) của ải `stage` (1..60).
static func chapter_index(stage: int) -> int:
	return clampi(floori(float(stage - 1) / STAGES_PER_CHAPTER), 0, CHAPTERS.size() - 1)


static func chapter(index: int) -> Dictionary:
	return CHAPTERS[clampi(index, 0, CHAPTERS.size() - 1)]


## Số ải đầu tiên của chương (0 -> 1, 1 -> 11, ...).
static func first_stage(index: int) -> int:
	return index * STAGES_PER_CHAPTER + 1


## Thông tin đầy đủ của một ải; rỗng nếu ải không tồn tại.
static func stage(stage_number: int) -> Dictionary:
	if not has_stage(stage_number):
		return {}
	var index := chapter_index(stage_number)
	var data: Dictionary = CHAPTERS[index]
	var number := (stage_number - 1) % STAGES_PER_CHAPTER
	var entry: Dictionary = data["stages"][number]
	var is_boss := number == STAGES_PER_CHAPTER - 1
	return {
		"stage": stage_number, "chapter": index, "number": number + 1,
		"label": "%d-%d" % [index + 1, number + 1],
		"enemies": entry["enemies"].duplicate(),
		"weather": String(entry.get("weather", "")),
		"goal": entry["goal"].duplicate(),
		"elite": bool(entry.get("elite", false)),
		"boss": is_boss,
		"boss_rule": String(data["boss_rule"]) if is_boss else "",
	}


static func goal_text(goal: Dictionary) -> String:
	var value := int(goal.get("value", 0))
	match String(goal.get("type", "")):
		"no_loss":
			return "Không nhân vật nào gục"
		"rounds":
			return "Thắng trong %d lượt" % value
		"max_ur":
			return "Không dùng nhân vật UR" if value == 0 else "Ra trận với tối đa %d nhân vật UR" % value
		"group":
			var group: Dictionary = GameData.RESONANCE_GROUPS.get(String(goal.get("group", "")), {})
			return "Có ít nhất %d thành viên %s" % [value, String(group.get("name", "?"))]
		"role_max":
			var role_name := String(CharacterData.BATTLE_ROLES.get(String(goal.get("role", "")), "?"))
			return "Không dùng %s" % role_name if value == 0 else "Dùng tối đa %d %s" % [value, role_name]
		"role_min":
			return "Dùng ít nhất %d %s" % [value, String(CharacterData.BATTLE_ROLES.get(String(goal.get("role", "")), "?"))]
	return ""


## Mục tiêu riêng đã đạt chưa, với trận thắng có đội `team_ids`, `fallen` người gục, kéo dài `rounds` lượt.
static func goal_met(goal: Dictionary, team_ids: Array, fallen: int, rounds: int) -> bool:
	var value := int(goal.get("value", 0))
	match String(goal.get("type", "")):
		"no_loss":
			return fallen == 0
		"rounds":
			return rounds > 0 and rounds <= value
		_:
			return team_goal_met(goal, team_ids)


## Mục tiêu chỉ phụ thuộc đội hình, kiểm tra được trước trận (false với mục tiêu phụ thuộc diễn biến).
static func team_goal_met(goal: Dictionary, team_ids: Array) -> bool:
	var value := int(goal.get("value", 0))
	match String(goal.get("type", "")):
		"max_ur":
			return team_ids.filter(func(id): return GameData.char_tier(String(id)) == "UR").size() <= value
		"group":
			var members: Array = GameData.RESONANCE_GROUPS.get(String(goal.get("group", "")), {}).get("members", [])
			return team_ids.filter(func(id): return members.has(String(id))).size() >= value
		"role_max":
			return _role_count(team_ids, String(goal.get("role", ""))) <= value
		"role_min":
			return _role_count(team_ids, String(goal.get("role", ""))) >= value
	return false


static func is_team_goal(goal: Dictionary) -> bool:
	return String(goal.get("type", "")) in ["max_ur", "group", "role_max", "role_min"]


static func _role_count(team_ids: Array, role: String) -> int:
	var count := 0
	for id in team_ids:
		var data: CharacterData = GameData.character(String(id))
		if data != null and data.battle_role == role:
			count += 1
	return count


## Các sao (bit) đạt được của một trận thắng.
static func stars_mask(stage_number: int, team_ids: Array, fallen: int, rounds: int) -> int:
	var info := stage(stage_number)
	if info.is_empty():
		return 0
	var mask := STAR_WIN
	if fallen <= 1:
		mask |= STAR_ALIVE
	if goal_met(info["goal"], team_ids, fallen, rounds):
		mask |= STAR_GOAL
	return mask


static func star_count(mask: int) -> int:
	return (mask & 1) + ((mask >> 1) & 1) + ((mask >> 2) & 1)
