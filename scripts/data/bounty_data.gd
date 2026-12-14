class_name BountyData
extends RefCounted
## Tiền truy nã: thước đo hành trình của thuyền trưởng, không cộng chỉ số.
##
## Mức truy nã luôn được TÍNH LẠI từ thành tích đã lưu (ải, sao, chương, số nhân vật), không lưu con số
## riêng: không thể cộng trùng và save cũ tự có mức truy nã đúng. Chỉ các mốc đã nhận thưởng mới được lưu.

const BASE := 30_000_000
const PER_STAGE := 2_000_000
const PER_STAR := 500_000
const PER_CHAPTER_BOSS := 20_000_000
const PER_PERFECT_CHAPTER := 10_000_000
const PER_CHARACTER := 1_000_000
const PER_TOWER_FLOOR := 3_000_000
const PER_MEDAL := 2_000_000
## Log Pose: tính theo chuyến xa nhất của mỗi cấp, không cộng dồn qua các tuần.
const PER_LOG_BATTLE := 500_000
const PER_LOG_CLEAR := 5_000_000

## Mốc danh hiệu. Cột "reward" dùng cho GameState.grant_bundle().
## Mốc mới chỉ thêm vào CUỐI: save lưu mốc đã nhận theo số thứ tự.
const MILESTONES := [
	{"value": 50_000_000, "title": "Hải tặc mới nổi", "reward": {"coins": 160, "beri": 2000}},
	{"value": 100_000_000, "title": "Kẻ gây náo loạn", "reward": {"coins": 320, "beri": 5000}},
	{"value": 200_000_000, "title": "Hải tặc khét tiếng", "reward": {"coins": 800, "beri": 10000}},
	{"value": 300_000_000, "title": "Siêu tân tinh", "reward": {"coins": 1500, "beri": 20000}},
	{"value": 400_000_000, "title": "Mối đe dọa Tân Thế Giới", "reward": {"coins": 3000, "beri": 40000}},
	{"value": 500_000_000, "title": "Thuyền trưởng huyền thoại", "reward": {"coins": 3500, "beri": 50000}},
	{"value": 625_000_000, "title": "Đại hải tặc", "reward": {"coins": 4000, "beri": 60000}},
	{"value": 750_000_000, "title": "Kẻ thách thức Tứ Hoàng", "reward": {"coins": 5000, "beri": 80000}},
	{"value": 825_000_000, "title": "Người dẫn lối Grand Line", "reward": {"coins": 6000, "beri": 100000}},
]


## Danh hiệu cao nhất đã đạt.
static func title_for(value: int) -> String:
	var title := "Hải tặc vô danh"
	for milestone in MILESTONES:
		if value >= int(milestone["value"]):
			title = String(milestone["title"])
	return title


## Mốc kế tiếp chưa đạt; rỗng nếu đã qua hết.
static func next_milestone(value: int) -> Dictionary:
	for milestone in MILESTONES:
		if value < int(milestone["value"]):
			return milestone
	return {}


static func format(value: int) -> String:
	var text := str(value)
	var formatted := ""
	while text.length() > 3:
		formatted = "." + text.right(3) + formatted
		text = text.left(-3)
	return text + formatted
