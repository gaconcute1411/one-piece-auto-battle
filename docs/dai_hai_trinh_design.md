# Đại Hải Trình: thiết kế và lộ trình

Mục tiêu: người chơi luôn có một nơi để dùng đội hình khác đi, và một con số cho thấy hành trình đã đi được bao xa.

## Vấn đề cũ

- Chiến dịch chỉ có 10 ải, mọi ải xoay vòng cùng 8 kẻ địch, không có chương hay cốt truyện.
- Thử luyện, boss và phó bản là cùng một trận với hệ số khác.
- Có nhiều hệ thống tăng sức mạnh nhưng ít lý do để đổi đội hình.
- Nút "Bạn bè" và "Guild" không dẫn đến đâu.

## Ý tưởng lấy từ Haki: The Lost Treasure

Trang giới thiệu của game chỉ nêu tên tính năng, không có chi tiết luật chơi. Các luật dưới đây là thiết kế mới.

| Haki quảng bá | Bản của mình |
|---|---|
| 3 loại thời tiết trong trận | Nắng Thiêu Đốt, Bão Sấm, Sương Mù |
| Kỳ thi Hải quân | 8 đề thi đội hình (đợt 2) |
| Viễn chinh 1 đấu 10 | Log Pose: 10 trận, giữ HP giữa các trận (đợt 3) |
| Chiến tranh phe phái | 3 mặt trận, 12 nhân vật (đợt 4) |
| Đấu trường | 24 băng hải tặc do máy điều khiển (đợt 4) |

## Lộ trình

| Đợt | Nội dung | Trạng thái |
|---|---|---|
| 1 | Chiến dịch 6 chương 60 ải, thời tiết, luật boss, sao theo mục tiêu, truy nã | Đã xong, chưa commit |
| 2 | Kỳ thi Hải quân, Tháp Impel Down | Đã xong, chưa commit |
| 3 | Log Pose | Đã xong, chưa commit |
| 4 | Boss truy nã luân phiên, đấu trường, chiến tranh phe phái, lịch sự kiện 28 ngày | Chưa làm |

## Đợt 1

**Chiến dịch** (`scripts/data/voyage_data.gd`): Biển Đông → Alabasta → Skypiea → Impel Down → Marineford → Wano.
Mỗi chương có 10 ải với đội địch riêng; ải 5 và 9 là tinh anh, ải 10 là boss.
Hệ số sức mạnh địch và phần thưởng ải giữ nguyên công thức cũ.

**Ba sao** là ba mục tiêu độc lập, cộng dồn qua nhiều lần chơi: thắng; mất tối đa 1 nhân vật; mục tiêu riêng của ải.
Save cũ giữ nguyên số sao đã có.

**Thời tiết và boss** (`scripts/battle_rules.gd`): thời tiết tác động cả hai đội.
Luật boss thuộc về ải, không thuộc bộ kỹ năng nhân vật, nên không ảnh hưởng khi người chơi dùng nhân vật đó.

**Truy nã** (`scripts/data/bounty_data.gd`, `GameState.bounty()`): tính lại từ thành tích đã lưu, không lưu con số riêng.
Không cộng chỉ số chiến đấu. Có 5 mốc từ 50 đến 400 triệu; các đợt sau thêm nguồn và thêm mốc.

## Đợt 2

Cả hai mở sau khi hạ boss chương 1, vào từ thẻ trong mục HOẠT ĐỘNG. Không tốn năng lượng, thử lại thoải mái.

**Tháp Impel Down** (`scripts/data/tower_data.gd`, `scenes/impel_down.gd`): 100 tầng, 5 khu, mỗi khu một luật.
Mỗi 10 tầng có boss, mỗi 5 tầng có đội tinh anh. Chỉ thưởng lần đầu vượt tầng.

**Kỳ thi Hải quân** (`scripts/data/exam_data.gd`, `scenes/marine_exam.gd`): 8 đề × 3 cấp.
Hai đội dùng chỉ số gốc; được mượn tối đa 2 nhân vật chưa sở hữu. Mỗi tuần 3 đề trả thưởng thêm.

Vượt tầng và huy chương đều tăng tiền truy nã; thêm ba mốc 500, 625 và 750 triệu.

## Đợt 3

**Log Pose** (`scripts/data/log_pose_data.gd`: số liệu, `scripts/data/log_pose_run.gd`: luật, `scenes/log_pose.gd`: màn chơi).
Mang tối đa 12 người đi 14 chặng, trong đó 10 trận. Máu giữ nguyên giữa các trận, người gục không tự sống lại.

- Sau trận thắng: người ra sân hồi 5% HP, người dự bị hồi 10%.
- Bản đồ, đội địch, cổ vật và may rủi đều sinh từ một hạt giống của chuyến: tải lại game không đổi được kết quả. Thoát giữa trận rồi vào lại vẫn là đúng trận đó.
- 15 cổ vật, giữ tối đa 5, chỉ có tác dụng trong chuyến. Cổ vật đổi chỉ số gốc hoặc hệ số trong `BattleRules`, không dùng fx.
- Thua: 1 lượt tái chiến, và 1 lần về mốc sau boss phụ. Trận đã trả thưởng thì không trả lần hai.
- Mỗi tuần 2 chuyến đầu có thưởng. Lần đầu hoàn thành một cấp luôn có thưởng.
- Truy nã tính theo chuyến xa nhất của mỗi cấp; thêm mốc 825 triệu.

Đo độ khó: `"$GODOT" --headless --path . res://tools/log_pose_report.tscn -- --runs=16 --growth=1.5,2.2`.
Người chơi máy với đội ngẫu nhiên 12 người, mạnh đều gấp `growth` lần chỉ số gốc:

| Cấp | Sức đội | Hoàn thành |
|---|---|---|
| Tân Binh | ×0,7 | 88% |
| Hải Tặc | ×1,0 | 75% |
| Siêu Tân Tinh | ×1,5 | 63% |
| Thất Vũ Hải | ×2,2 | 44% |
| Tứ Hoàng | ×3,2 | 56% |

Mỗi dòng chỉ đo 12–16 chuyến nên sai số còn lớn.

## Chỗ khác với đề xuất của ChatGPT

| Đề xuất | Đã chọn | Lý do |
|---|---|---|
| Bão giảm 10% SPD mọi người | Bỏ, thay bằng Lá Chắn -20% | Giảm đều thì thứ tự lượt không đổi |
| Trần năng lượng 160 | Chưa đổi | Là số cân bằng, cần người dùng quyết định |
| Mốc truy nã đến 3 tỷ | Đến 400 triệu | Đợt 1 chỉ kiếm được tối đa 453 triệu |
| Sao 2: 80% sống sót | Mất tối đa 1 người | Rõ ràng với đội 3–6 người |
| Quay về mốc kèm lượt tái chiến mới | Lượt tái chiến đã dùng thì không trả lại | Tránh đi lại vô hạn |
| Độc của Magellan gây gục được | Luôn chừa 1 HP | Tránh gục ngoài lượt hành động |

## Thêm một ải hoặc một luật

- Ải: sửa `CHAPTERS`, rồi chạy `tests/voyage_test.tscn`.
- Luật: thêm vào `WEATHERS` hoặc `BOSS_RULES`, sửa luôn `description`.
- Đo trước độ khó bằng `BattleSimulator.simulate()` với `weather`, `boss_rule`, `enemy_scale`.
