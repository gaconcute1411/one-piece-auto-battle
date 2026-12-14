class_name ExamData
extends RefCounted
## Kỳ thi Hải quân: 8 đề, mỗi đề 3 cấp. Hai đội cùng dùng chỉ số gốc (không tính cấp, sao, trang bị),
## nên đề thi đo cách xếp đội chứ không đo lực chiến.
##
## "rules": mọi điều kiện đội hình phải đạt. Dùng lại các loại của VoyageData.team_goal_met() và thêm:
##   {"type": "list_min", "list": "swordsmen", "value": 3}   có ít nhất N người trong LISTS
##   {"type": "group_max", "group": "marines", "value": 0}   tối đa N thành viên nhóm cộng hưởng
##   {"type": "roles_min", "roles": [...], "value": 3}       ít nhất N người thuộc các vai trò này
##   {"type": "distinct_roles", "value": 5}                  ít nhất N vai trò khác nhau

const MAX_LOANS := 2
const WEEKLY_EXAMS := 3
const MAX_TIER := 3

## Cấp 1..3. "first": thưởng lần đầu đạt huy chương. "weekly": thưởng mỗi tuần khi đề nằm trong tuần.
const TIERS := [
	{"name": "Hạ sĩ", "scale": 0.85, "first": {"coins": 60, "beri": 1000}, "weekly": {"coins": 30, "beri": 800}},
	{"name": "Đại tá", "scale": 1.00, "first": {"coins": 120, "beri": 2000}, "weekly": {"coins": 60, "beri": 1600}},
	{"name": "Đô đốc", "scale": 1.15, "first": {"coins": 240, "beri": 4000}, "weekly": {"coins": 120, "beri": 3000}},
]

const LISTS := {
	"swordsmen": {"name": "kiếm sĩ", "members": ["zoro", "mihawk", "shanks", "rayleigh", "oden"]},
	"no_fruit": {"name": "người không ăn trái ác quỷ", "members": ["zoro", "mihawk", "shanks", "rayleigh", "oden", "garp", "jinbei", "reiju", "shirahoshi", "vivi"]},
}

const EXAMS := [
	{
		"id": "iron_wall", "name": "Phá Tường Thép", "weather": "heat",
		"brief": "Ba lá chắn sống chặn cổng. Không có ai hồi máu cho bạn: phá nhanh hoặc gục.",
		"enemies": ["jozu", "kuma", "jinbei", "reiju", "law", "marco"],
		"rules": [{"type": "role_max", "role": "healer", "value": 0}],
	},
	{
		"id": "rescue", "name": "Đội Cứu Hộ", "weather": "",
		"brief": "Nhiệm vụ là đưa tất cả về nhà. Mang theo người biết cứu người.",
		"enemies": ["garp", "oden", "akainu", "kizaru", "shanks", "enel"],
		"rules": [{"type": "roles_min", "roles": ["healer", "support"], "value": 3}],
	},
	{
		"id": "swordsmen", "name": "Con Đường Kiếm Sĩ", "weather": "fog",
		"brief": "Trong sương mù, chỉ tiếng kiếm là thật.",
		"enemies": ["jozu", "zoro", "mihawk", "sabo", "boa_hancock", "chopper"],
		"rules": [{"type": "list_min", "list": "swordsmen", "value": 3}],
	},
	{
		"id": "elements", "name": "Sức Mạnh Tự Nhiên", "weather": "storm",
		"brief": "Lửa, băng, sét, ánh sáng. Hãy để thiên nhiên ra trận thay bạn.",
		"enemies": ["jinbei", "zoro", "mihawk", "law", "vivi", "chopper"],
		"rules": [{"type": "group", "group": "logia", "value": 3}],
	},
	{
		"id": "underdogs", "name": "Kẻ Yếu Thế", "weather": "",
		"brief": "Không một ngôi sao nào trong đội. Huyền thoại nào cũng từng bắt đầu như vậy.",
		"enemies": ["kuma", "jinbei", "shanks", "sabo", "chopper", "vivi"],
		"rules": [{"type": "max_ur", "value": 0}],
	},
	{
		"id": "no_fruit", "name": "Không Trái Ác Quỷ", "weather": "fog",
		"brief": "Nước biển dâng ngang ngực. Kẻ ăn trái ác quỷ chỉ là gánh nặng.",
		"enemies": ["kaido", "kuma", "teach", "doflamingo", "magellan", "marco"],
		"rules": [{"type": "list_min", "list": "no_fruit", "value": 4}],
	},
	{
		"id": "tribunal", "name": "Tòa Án Đô Đốc", "weather": "",
		"brief": "Năm trụ cột của công lý ngồi ghế giám khảo. Không được mời người của họ.",
		"enemies": ["sengoku", "garp", "aokiji", "kizaru", "akainu", "kuma"],
		"rules": [{"type": "group_max", "group": "marines", "value": 0}],
	},
	{
		"id": "all_round", "name": "Thủy Thủ Đoàn Toàn Diện", "weather": "storm",
		"brief": "Một con tàu cần đủ mọi vị trí. Ra khơi với năm vai trò khác nhau.",
		"enemies": ["kaido", "oden", "enel", "doflamingo", "dragon", "mansherry"],
		"rules": [{"type": "distinct_roles", "value": 5}],
	},
]


static func exam(id: String) -> Dictionary:
	for entry in EXAMS:
		if String(entry["id"]) == id:
			return entry
	return {}


## Ba đề của tuần `week`, xoay vòng qua cả 8 đề.
static func weekly_ids(week: int) -> Array:
	var ids: Array = []
	for i in range(WEEKLY_EXAMS):
		ids.append(String(EXAMS[posmod(week * WEEKLY_EXAMS + i, EXAMS.size())]["id"]))
	return ids


static func rule_text(rule: Dictionary) -> String:
	var value := int(rule.get("value", 0))
	match String(rule.get("type", "")):
		"list_min":
			return "Có ít nhất %d %s" % [value, String(LISTS[rule["list"]]["name"])]
		"group_max":
			var group_name := String(GameData.RESONANCE_GROUPS[rule["group"]]["name"])
			return "Không dùng thành viên %s" % group_name if value == 0 else "Tối đa %d thành viên %s" % [value, group_name]
		"roles_min":
			var names: Array[String] = []
			for role in rule["roles"]:
				names.append(String(CharacterData.BATTLE_ROLES[role]))
			return "Có ít nhất %d %s" % [value, " hoặc ".join(names)]
		"distinct_roles":
			return "Có ít nhất %d vai trò khác nhau" % value
	return VoyageData.goal_text(rule)


static func rule_met(rule: Dictionary, team_ids: Array) -> bool:
	var value := int(rule.get("value", 0))
	match String(rule.get("type", "")):
		"list_min":
			return _count_in(team_ids, LISTS[rule["list"]]["members"]) >= value
		"group_max":
			return _count_in(team_ids, GameData.RESONANCE_GROUPS[rule["group"]]["members"]) <= value
		"roles_min":
			return team_ids.filter(func(id): return GameData.character(String(id)).battle_role in rule["roles"]).size() >= value
		"distinct_roles":
			var roles := {}
			for id in team_ids:
				roles[GameData.character(String(id)).battle_role] = true
			return roles.size() >= value
	return VoyageData.team_goal_met(rule, team_ids)


static func team_allowed(exam_id: String, team_ids: Array) -> bool:
	var data := exam(exam_id)
	if data.is_empty() or team_ids.is_empty():
		return false
	for rule in data["rules"]:
		if not rule_met(rule, team_ids):
			return false
	return true


static func _count_in(team_ids: Array, members: Array) -> int:
	return team_ids.filter(func(id): return members.has(String(id))).size()
