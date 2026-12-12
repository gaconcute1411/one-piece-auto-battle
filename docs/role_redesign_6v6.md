# Định hướng lại vai trò, kỹ năng và kết hợp cho 6v6

Bản nháp để cùng chốt hướng. Số liệu đo trên dữ liệu hiện tại (sau `balance_review_v4.md` mục 10), 3.000 trận 6v6 ngẫu nhiên: mỗi đội 6 người, vị trí ngẫu nhiên (ô 0–2 hàng trước, 3–5 hàng sau). Chạy lại bằng:

```
godot --headless --path . res://tools/balance_report.tscn -- --team-size=6 --no-duel
```

## 1. Hiện trạng ở 6v6

| Bậc | Thắng 6v6 trung bình | Thắng 3v3 trung bình |
|---|---|---|
| UR | 56% (Kaido 40 → Shirahoshi 73) | 61% |
| SP | 48% (Enel 39 → Ivankov 57) | 45% |
| SSR | 39% (Kuma 35 → Jinbei 44) | 32% |

Trận trung bình 8,3 hiệp, 3,3% hòa.

**Theo vai trò hiện tại:**

| Vai trò | Số người | Thắng 6v6 TB | Ghi chú |
|---|---|---|---|
| Healer | 8 | 57% | Shirahoshi 73, Marco 66, Mansherry 62 đứng đầu bảng |
| DPS | 19 | ~49% | |
| Tank | 6 | 42% | Kaido 40, Jozu 35, Kuma 35 nằm cuối bảng |

### Năm vấn đề chính

1. **Vị trí gần như không có ý nghĩa.** Tỉ lệ thắng khi đứng hàng trước và hàng sau chênh nhau chỉ 1–4 điểm với hầu hết nhân vật. Lý do: đánh thường chọn mục tiêu ngẫu nhiên, còn kỹ năng đơn mục tiêu luôn nhắm người ít HP nhất ở bất kỳ hàng nào. Hàng trước không che chắn được gì.
2. **Tank không "tank".** Jozu nhận khoảng 15.000 sát thương mỗi trận, gần bằng một DPS (13.000–15.000), vì kẻ địch không bị buộc phải đánh vào họ. Giảm sát thương nhận vào chỉ có ích khi bị đánh, nên vai trò Tank hiện là vai trò yếu nhất.
3. **Quá nhiều healer, và hồi diện rộng tăng giá trị theo số người.** 8/33 nhân vật là healer. Ở 6v6, một lần hồi toàn đội có tác dụng gấp đôi so với 3v3, và không còn trần hồi máu.
4. **Khoảng cách bậc co lại.** Mỗi nhân vật chỉ là 1/6 đội, nên UR hơn SSR khoảng 17 điểm (3v3 là 29 điểm). Đây là điều tự nhiên của 6v6, không phải lỗi.
5. **Gần như không có kết hợp có chủ đích.** Các tương tác hiện có phần lớn là tình cờ, ví dụ Sabo được thưởng khi mục tiêu có Burn từ bất kỳ ai, Doflamingo nhận tầng từ Bleed và Poison của mọi đồng đội, hay Law cho Lá Chắn khi đồng đội được giải hiệu ứng. Người chơi không có lý do rõ ràng để ghép nhân vật này với nhân vật kia.

## 2. Đề xuất khung cho 6v6

### 2.1 Quy tắc vị trí (hệ thống)

- **Hàng trước che chắn:** đánh thường và kỹ năng đơn mục tiêu kiểu "cận chiến" chỉ được nhắm hàng trước khi hàng trước còn người.
- **Ngoại lệ có chủ đích:** chỉ vai trò Sát thủ, cùng một số kỹ năng ghi rõ "xuyên hàng", mới được nhắm hàng sau hoặc người ít HP nhất.
- **Kỹ năng theo hàng/cột/diện rộng** giữ nguyên. Những kỹ năng này trở thành công cụ phá đội hình.
- **Tank có công cụ giữ đòn:** khiêu khích, hộ vệ đồng đội cùng cột, hoặc giảm sát thương cho người đứng sau.

### 2.2 Bảy vai trò

| Vai trò | Hàng | Nhiệm vụ |
|---|---|---|
| Tiên phong (Tank) | Trước | Nhận đòn, khiêu khích, hộ vệ, giảm sát thương cho đồng đội |
| Đấu sĩ | Trước | Vừa gây sát thương vừa chống chịu, mạnh lên khi bị đánh |
| Sát thủ | Sau | Xuyên hàng, kết liễu mục tiêu yếu ở hàng sau |
| Pháp sư | Sau | Sát thương diện rộng, theo hàng/cột, gây hiệu ứng theo thời gian |
| Khống chế | Sau | Choáng, Hóa đá, Đóng băng, Câm lặng, cắt nộ |
| Hỗ trợ | Sau | Tăng chỉ số, truyền nộ, tăng tốc, giải hiệu ứng |
| Hồi phục | Sau | Hồi máu và Lá Chắn; giới hạn còn khoảng 4 người |

### 2.3 Phân vai đề xuất cho 33 nhân vật

| Nhân vật | Bậc | Hiện tại | Đề xuất | Hướng chỉnh chính |
|---|---|---|---|---|
| Kaido | UR | Tank | Tiên phong | Thêm khiêu khích toàn bộ địch; giữ hồi sinh |
| Sengoku | UR | Tank | Tiên phong | Hộ vệ hàng sau, Lá Chắn theo cột |
| Big Mom | UR | Tank | Đấu sĩ | Hút máu, mạnh lên khi HP thấp |
| Whitebeard | UR | DPS | Đấu sĩ | Diện rộng, mạnh khi mất HP |
| Garp | UR | DPS | Đấu sĩ | Phá Lá Chắn, choáng hàng trước |
| Oden | UR | DPS | Đấu sĩ | Tự mất HP để tăng sát thương |
| Shanks | UR | DPS | Sát thủ | Xuyên hàng, áp chế đầu trận |
| Mihawk | UR | DPS | Sát thủ | Nhắm HP cao nhất, xuyên hàng |
| Rayleigh | UR | DPS | Sát thủ / Khống chế | Choáng người có ATK cao nhất |
| Akainu | UR | DPS | Pháp sư | Dung nham, kết liễu, phá Lá Chắn |
| Buggy | UR | DPS | Pháp sư (cột) | Đánh theo cột, né tránh |
| Dragon | UR | Healer* | Hỗ trợ | Truyền nộ, tăng tốc toàn đội (*đang ghi nhầm là Healer) |
| Marco | UR | Healer | Hồi phục | Hồi sinh, chặn đòn |
| Mansherry | UR | Healer | Hồi phục | Hồi theo thời gian, giải khống chế |
| Shirahoshi | UR | Healer | Hồi phục → Hỗ trợ/Khống chế | Vua Biển: Lá Chắn + giảm ATK địch, giảm bớt hồi máu |
| Zoro | SP | DPS | Đấu sĩ | Bất khuất, chém theo hàng |
| Kizaru | SP | DPS | Sát thủ | Vào thẳng hàng sau, tốc độ |
| Ace | SP | DPS | Pháp sư | Burn, kích nổ |
| Sabo | SP | DPS | Pháp sư | Ăn theo Burn của đồng đội |
| Enel | SP | DPS | Pháp sư / Khống chế | Shock, tê liệt |
| Aokiji | SP | DPS | Khống chế | Chill → Đóng băng, đánh hàng sau |
| Magellan | SP | DPS | Pháp sư | Poison, chống hồi máu |
| Blackbeard | SP | DPS | Pháp sư / Khắc chế | Phá Lá Chắn, chống hồi |
| Boa Hancock | SP | DPS | Khống chế | Hóa đá |
| Ivankov | SP | Healer | Hỗ trợ | Hormone tăng ATK, giảm hồi máu |
| Vivi | SP | Healer | Hỗ trợ | Truyền nộ, tăng tốc |
| Law | SP | Healer | Hỗ trợ / Khống chế | ROOM: hoán đổi, giải khống chế, đánh xuyên hàng |
| Chopper | SP | Healer | Hồi phục | Giải hiệu ứng, Guard Point |
| Jozu | SSR | Tank | Tiên phong | Hộ vệ, phản đòn |
| Jinbei | SSR | Tank | Tiên phong | Gánh sát thương cho đồng đội |
| Kuma | SSR | Tank | Tiên phong / Khống chế | Đẩy lùi, đổi hàng kẻ địch |
| Reiju | SSR | Healer | Hỗ trợ (độc) | Poison, miễn độc cho đồng đội |
| Doflamingo | SSR | DPS | Khống chế | Hỗn loạn, Bleed |

Kết quả: Hồi phục giảm từ 8 xuống 4 người (Marco, Mansherry, Chopper, và Shirahoshi nếu giữ), Tiên phong và Đấu sĩ có 12 người, đủ cho hai hàng trước.

### 2.4 Hệ thống kết hợp

**Phương án A: Kết hợp theo hiệu ứng (cơ chế).** Mỗi nhân vật có 1–2 nhãn; người gây hiệu ứng và người "ăn theo" hiệu ứng nằm ở hai nhân vật khác nhau.

| Nhãn | Gây hiệu ứng | Ăn theo |
|---|---|---|
| Thiêu đốt | Ace, Akainu, Kaido, Big Mom | Sabo, Ace (kích nổ) |
| Độc | Magellan, Reiju | Magellan, Doflamingo |
| Chảy máu | Zoro, Oden, Doflamingo | Zoro S2, Doflamingo S2 |
| Khống chế cứng | Boa, Rayleigh, Garp, Kuma, Aokiji, Enel | Boa (+sát thương lên mục tiêu bị khống chế), Sát thủ |
| Phá Lá Chắn | Teach, Akainu, Mihawk, Whitebeard | Garp (Heroic Haki) |
| Nộ | Dragon, Vivi, Shirahoshi, Chopper | Nhân vật có Ultimate mạnh |

**Phương án B: Kết hợp theo phe (bonus khi có 2/3/4 người cùng phe).** Ví dụ:

| Phe | Thành viên | Hướng bonus |
|---|---|---|
| Hải quân | Akainu, Aokiji, Kizaru, Sengoku, Garp | Kháng hiệu ứng, DEF |
| Băng Râu Trắng | Whitebeard, Marco, Ace, Jozu | HP, hồi nộ khi đồng đội gục |
| Tứ Hoàng | Shanks, Kaido, Big Mom, Whitebeard, Blackbeard | Sát thương Ultimate |
| Quân Cách Mạng | Dragon, Sabo, Ivankov, Kuma | Tốc độ, nộ |
| Thất Vũ Hải | Mihawk, Boa, Doflamingo, Kuma, Jinbei, Buggy, Law, Blackbeard | Chí mạng, Chính xác |
| Băng Roger | Rayleigh, Shanks, Buggy, Oden | ATK |

**Phương án C:** làm cả hai. Phe là bonus chỉ số nhỏ, hiệu ứng là chiều sâu chiến thuật.

## 3. Đã chốt

| Câu hỏi | Quyết định |
|---|---|
| Quy tắc vị trí | **Hàng trước che chắn.** Đánh thường và kỹ năng đơn chỉ nhắm hàng trước khi hàng trước còn người; Sát thủ và kỹ năng ghi "xuyên hàng" là ngoại lệ. |
| Kết hợp | **Cả phe và hiệu ứng.** Phe cho bonus chỉ số nhỏ (2/3/4 người); nhãn hiệu ứng tạo chiều sâu. |
| Healer | **Chuyển 4 người sang Hỗ trợ:** Ivankov, Vivi, Law, Reiju. Hồi phục còn Marco, Mansherry, Chopper, Shirahoshi. |
| Khoảng bậc 6v6 | **Giữ như 6v6 tự nhiên:** UR 55–60%, SP 45–50%, SSR 38–42%. |

## 4. Thứ tự làm

1. **Hệ thống chọn mục tiêu theo hàng.** Thêm thuộc tính "xuyên hàng" cho kỹ năng; đổi `pick_enemy` và các kiểu mục tiêu đơn để tôn trọng hàng trước. Đo lại 6v6 và 3v3.
2. **Gắn vai trò mới.** Cập nhật `cp_role` (thêm các vai trò mới), xếp vị trí đề xuất cho AI/đội địch (Tiên phong, Đấu sĩ ở hàng trước).
3. **Làm lại kỹ năng theo vai trò**, theo từng nhóm: Tiên phong, Sát thủ, Hỗ trợ (4 healer cũ), rồi các nhóm còn lại. Mỗi nhóm: đề xuất → bạn duyệt → làm → đo.
4. **Hệ thống phe:** dữ liệu phe trong `CharacterData`, bonus 2/3/4 người, hiển thị trong màn đội hình.
5. **Nhãn hiệu ứng:** rà lại để mỗi hiệu ứng có người gây và người ăn theo.
6. Cân lại toàn bộ ở 6v6, kiểm 3v3, viết lại mô tả.

## 5. Bước 1 đã làm: hàng trước che chắn

**Luật mới (`battle.gd`):**
- `frontline()`: đánh thường và kỹ năng đơn mục tiêu (`enemy`, `enemy_low`, `enemy_low_two`, `enemy_high_atk`, `enemy_high_hp`, `enemy_poisoned`, `enemy_poisoned_or_low`) chỉ nhắm được hàng trước (ô 0–2) khi hàng trước còn người. Khiêu khích vẫn ghi đè.
- Kỹ năng theo hàng/cột chọn hàng/cột của người ít HP nhất **trong số mục tiêu với tới được**, tức mặc định là hàng trước.
- `BACKROW_COVER = 0.20`: người ở hàng sau nhận ít hơn 20% sát thương khi hàng trước của đội còn người, kể cả từ đòn diện rộng.
- Cờ kỹ năng `"pierce": true` (xuyên hàng) bỏ qua cả hai luật trên. Mô tả các kỹ năng này có thêm nhãn "(Xuyên hàng)".
- Kỹ năng nhắm hàng sau có chủ đích (`enemy_back`, `enemy_high_atk_back`) giữ nguyên.

**Đã gắn xuyên hàng (21 kỹ năng):** toàn bộ kỹ năng của 4 Sát thủ (Shanks, Mihawk, Rayleigh, Kizaru), cùng Enel S1, Law Ultimate, Big Mom S1, Teach S1, Buggy S1 (các đòn tầm xa đánh người yếu nhất).

**Đo mức quan trọng của vị trí** (300 trận, hai đội cùng 6 nhân vật; một đội xếp 3 người trâu nhất ở hàng trước, đội kia xếp ngược lại):

| Luật | Đội xếp đúng thắng |
|---|---|
| Cũ | 57,8% |
| Chỉ luật chọn mục tiêu | 64,2% |
| + che chắn 20% (đang dùng) | 66,8% |
| + che chắn 35% | 69,8% |

Chỉ số "tỉ lệ sát thương hàng trước nhận" không dùng được để đo, vì đội thua luôn mất hết HP. Luật chọn mục tiêu một mình cũng chưa đủ, vì phần lớn sát thương trong game đến từ kỹ năng diện rộng.

**6v6 sau bước 1:** tỉ lệ thắng từng nhân vật thay đổi ít, nhưng chênh lệch giữa hàng trước và hàng sau đã rõ hơn, ví dụ Kaido 45%/35%, Whitebeard 56%/44%, Blackbeard 47%/59%, Doflamingo 30%/40%. 3v3 không đổi, vì khi chỉ có 3 người thì cả đội đứng hàng trước.

**Phát hiện cho bước 4:** game đã có sẵn hệ thống phe `RESONANCE_GROUPS` trong `game_data.gd` (Râu Trắng, Hải Quân, Tứ Hoàng, Thất Vũ Hải, Mũ Rơm, Cách Mạng, Logia, Zoan, Paramecia, Võ thuật), nhưng chưa có 9 nhân vật mới, và công cụ đo cân bằng chưa tính phần này. Bước 4 nên mở rộng hệ thống có sẵn thay vì làm mới.

## 6. Bước 2 đã làm: vai trò mới và tự xếp đội hình

**Sửa hướng hàng trước.** Trên màn hình, ô 3–5 là cột gần giữa sân, tức cột phải trong màn Đội hình, nên đó mới là hàng trước. Code cũ (`enemy_front`, `ally_front`) và bước 1 lại coi ô 0–2 là hàng trước. Giờ mọi chỗ dùng chung `is_front_slot(slot)` (ô ≥ 3). Đội 1–3 người không xếp chỗ thì đứng chung một hàng (ô 0–2), nên không ai che chắn ai; 3v3 không đổi.

**Vai trò chiến đấu.** Thêm trường `battle_role` vào `CharacterData`, có kiểm tra hợp lệ, với 7 giá trị: `vanguard`, `warrior`, `assassin`, `mage`, `controller`, `support`, `healer`. Chuỗi `role` hiển thị đổi phần đầu theo vai trò mới (ví dụ Zoro thành "Đấu sĩ / Kết liễu"). `cp_role` giữ nguyên và chỉ dùng cho công thức lực chiến, nên lực chiến không đổi.

| Vai trò | Nhân vật |
|---|---|
| Tiên phong | Kaido, Sengoku, Jozu, Jinbei, Kuma |
| Đấu sĩ | Whitebeard, Garp, Oden, Zoro |
| Sát thủ | Shanks, Mihawk, Rayleigh, Kizaru, Akainu, Buggy |
| Pháp sư | Big Mom, Ace, Sabo, Enel, Magellan, Blackbeard |
| Khống chế | Aokiji, Boa Hancock, Doflamingo |
| Hỗ trợ | Dragon, Ivankov, Vivi, Law, Reiju |
| Hồi phục | Marco, Mansherry, Chopper, Shirahoshi |

**Tự xếp đội hình** (`GameData.auto_formation`). Áp dụng cho đội địch và mọi đội không có vị trí lưu sẵn (kể cả mô phỏng), khi đội có từ 4 người trở lên:
- Tiên phong và Đấu sĩ đứng hàng trước, người trâu nhất (HP × (1 + DEF/1000)) đứng ô giữa.
- Hàng sau dư người, hoặc đội không có ai đứng trước được, thì người trâu nhất còn lại lên hàng trước.
- Hàm trả về ô đứng theo thứ tự trong danh sách, nên đội địch có nhân vật trùng (ví dụ hai Kaido) vẫn xếp đúng.
- Đội của người chơi vẫn dùng vị trí họ tự xếp.

**Màn Đội hình.** Mỗi ô có nhãn "HÀNG TRƯỚC"/"HÀNG SAU" và tên vai trò dưới chân dung; tiêu đề ghi "Trái: hàng sau · Phải: hàng trước". Đã nạp thử màn này không lỗi, nhưng chưa xem trực tiếp trong game.

**6v6 sau bước 2** (cả hai đội tự xếp):
- Tiên phong mạnh lên: Kaido 40 → 44%, Jozu 35 → 39%, Kuma 38 → 40%, Sengoku 57 → 61%.
- Hồi phục vẫn đứng đầu (Shirahoshi 74%, Marco 69%, Mansherry 62%). Phần này để bước 3 xử lý.
- Cột "Hàng trước" của nhân vật hàng sau giờ là tỉ lệ thắng khi đội thiếu người đứng trước và họ bị đẩy lên, và tỉ lệ này rất thấp (Ace 16%, Sabo 14%, Aokiji 18%). Thiếu hàng trước giờ là điểm yếu rõ ràng.

**Đổi vai trò theo yêu cầu (sau bước 2):**
- Big Mom chuyển sang Pháp sư, Buggy và Akainu chuyển sang Sát thủ.
- Hai Sát thủ mới được xuyên hàng như các Sát thủ khác:
  - Buggy: thêm xuyên hàng cho đánh thường, S2 và tuyệt kỹ (S1 vốn đã có).
  - Akainu: thêm xuyên hàng cho đánh thường, S2 và tuyệt kỹ. S1 vẫn chỉ đánh hàng trước theo thiết kế.
- 6v6 sau khi đổi: Buggy 56 → 60%, Akainu 53 → 54%, Big Mom 47% (không đổi).
- Big Mom vẫn hay đứng hàng trước (khoảng 85% số trận). Lý do: đội ngẫu nhiên thường thiếu Tiên phong/Đấu sĩ, khi đó người trâu nhất còn lại bị đẩy lên, và đó thường là bà vì HP rất cao.

## 7. Bước 3 – đề xuất nhóm Tiên phong (chờ duyệt)

**Vấn đề.** Ở 6v6, Kaido (UR) chỉ thắng 44%, thấp xa mức 55–60% của bậc UR. Ba SSR (Jinbei 44%, Kuma 40%, Jozu 39%) nằm đúng mức SSR, nhưng cả nhóm chủ yếu là "đánh + tự bảo vệ". Công cụ giữ đòn cho đồng đội còn ít và yếu:
- Khiêu khích chỉ có ở Jozu và Jinbei, đơn mục tiêu, 75% tỷ lệ.
- Khiêu khích chỉ ép được đòn kiểu "một kẻ địch". Các đòn "HP thấp nhất", "ATK cao nhất"… bỏ qua nó, nên Sát thủ vẫn với tới hàng sau.
- Sengoku tạo Lá Chắn cho hàng trước, tức là cho chính nhóm đang đứng chịu đòn, chứ không cho hàng sau.

**Sửa hệ thống (áp dụng cho mọi người):**
- Khiêu khích ép mọi đòn đơn mục tiêu của kẻ bị khiêu khích, kể cả đòn xuyên hàng và đòn chọn theo HP/ATK, đánh vào người khiêu khích.
- Hiệu ứng mới **Hộ vệ**: người được hộ vệ nhận ít hơn X% sát thương, phần đó chuyển sang người hộ vệ. Mọi loại đòn đều tính (diện rộng, theo hàng, theo cột), trừ sát thương theo thời gian và sát thương phụ.

**Từng nhân vật:**

| Nhân vật | Bản sắc | Thay đổi |
|---|---|---|
| Kaido (UR) | Thu hút toàn bộ hỏa lực | Tuyệt kỹ thêm: **khiêu khích toàn bộ kẻ địch 1 lượt** (chắc chắn). S2 (Vảy Rồng) thêm khiêu khích kẻ địch ATK cao nhất 1 lượt. Tăng nhẹ nếu vẫn dưới 55%. |
| Sengoku (UR) | Che chở hàng sau | S1 Lá Chắn chuyển từ hàng trước sang **hàng sau**, 8% HP Sengoku mỗi người. Nội tại giữ nguyên. Đang 59%, chỉ chỉnh lại nếu vượt 60%. |
| Jozu (SSR) | Vệ sĩ một người | S2 thành **Hộ vệ** đồng đội HP thấp nhất 2 lượt: Jozu gánh 50% sát thương người đó nhận, kèm Lá Chắn cho Jozu. S1 khiêu khích 100%. |
| Jinbei (SSR) | Vệ sĩ của hàng sau | Nội tại gánh 30% sát thương cho **đồng đội hàng sau**, mọi loại đòn, tối đa 3 lần mỗi hiệp (thay cho 40% đòn đơn, 2 lần). S1 khiêu khích 100%. |
| Kuma (SSR) | Phá đội hình (Tiên phong/Khống chế) | S1 thêm **Đẩy lùi**: kẻ địch hàng trước HP cao nhất bị đổi chỗ với người hàng sau cùng hàng ngang, làm lộ hàng sau của địch. Paw Pad giữ nguyên. |

**Mục tiêu khi đo:** Kaido 55–60%, Sengoku ≤ 60%, ba SSR 38–44%. Trong thử nghiệm đội hình gương, đội xếp đúng (Tiên phong ở trước) phải thắng nhiều hơn mức 66,8% hiện tại. 3v3 kiểm lại để không lệch quá ±3 điểm.

## 8. Khung kỹ năng mới (đã làm)

Đề xuất ở mục 7 tạm dừng. Kỹ năng sẽ được viết lại theo [huong_dan_vai_tro_va_co_che.md](huong_dan_vai_tro_va_co_che.md), rồi nhập vào và cân chỉnh bằng mô phỏng. Khung dưới đây là chỗ để nhập.

**Hai tầng:**
1. **Số liệu và khối dùng chung**, khai báo trong `data/characters/<id>.tres` (`skills`). battle.gd tự xử lý các khối này.
2. **Cơ chế riêng**, viết trong `scripts/kits/<id>.gd`, kế thừa `CharacterKit` (`scripts/kits/character_kit.gd`). Nhân vật không có file riêng dùng bản mặc định.

**Các móc của kit:**

| Nhóm | Móc |
|---|---|
| Vòng đời | `setup_unit`, `on_battle_start`, `on_round_start`, `on_passive_check`, `on_death` |
| Chỉ số | `stat_bonus` (cộng % chỉ số), `taken_bonus` (cộng vào sát thương nhận) |
| Nhận đòn | `modify_incoming`, `after_hit_taken`, `before_hp_loss`, `after_hp_loss`, `on_hit_by` |
| Ra đòn | `on_cast` (cuối mỗi kỹ năng) |

Trạng thái riêng lưu trên dictionary của nhân vật, không lưu trong kit.

**Bốn khối gánh sát thương dùng chung:**

| Kiểu | Khai báo | Hoạt động |
|---|---|---|
| Khiêu khích | Hiệu ứng `{"t": "taunt", "turns": n}` trong `on_hit` hoặc `enemy_fx` (khiêu khích toàn bộ địch) | Mọi đòn đơn mục tiêu của kẻ bị khiêu khích (kể cả xuyên hàng, chọn theo HP/ATK) đánh vào người khiêu khích |
| Hộ vệ | Khối `"guard": {"to": "targets"/"back"/"allies"/"lowest", "pct", "turns", "per_round", "single_only"}` | Người hộ vệ nhận thay `pct` sát thương, quy đổi theo DEF và giảm sát thương của chính họ. Tổng không quá 60% một đòn |
| Chặn đòn | Khối `"block": {"charges", "turns", "scope": "back"/"allies", "single_only", "reduce"}` | Đỡ trọn cả đòn nhắm vào đồng đội, mỗi lần tốn 1 lượt chặn |
| Tích sát thương | Kit đặt `store_pct`, `store_cap_pct`; khối `"store_from_heal"`; khối `"release_store": {"to", "pct", "split", "label"}` | Dồn % sát thương nhận vào kho, xả thành sát thương chuẩn |

Thêm kiểu mục tiêu `ally_back` (đồng đội hàng sau). Hiệu ứng có `"undispellable": true` thì không bị xóa hiệu ứng có lợi.

**Đã chuyển sang kit:** Kaido, Sengoku, Jozu, Jinbei, Kuma, giữ nguyên cơ chế cũ:
- Jinbei dùng khối Hộ vệ: 40%, chỉ đòn đơn mục tiêu, 2 lần mỗi hiệp.
- Kuma dùng kho Tích sát thương cho Pain Bubble.

6v6 sau khi chuyển lệch không quá 0,6 điểm so với trước. Phần lệch đến từ việc Khiêu khích giờ ép được mọi đòn đơn mục tiêu. Cả 5 test qua.

**Thử riêng từng khối** (Mihawk đánh 200% ATK vào Ace ở hàng sau; khi không ai che, Ace nhận 2862):

| Khối | Kết quả |
|---|---|
| Hộ vệ 50% | Ace nhận 1426; phần còn lại sang Kuma (Paw Pad giảm nửa và dồn vào kho) |
| Chặn đòn | Lần 1 Ace nhận 0, Jozu nhận thay; lần 2 hết lượt chặn nên đòn trúng Ace bình thường (Jinbei gánh 40%) |
| Khiêu khích | S1 xuyên hàng của Mihawk bị kéo về Jozu |
| Tích sát thương | Kho đầy ở trần 30% HP (3300), xả ra 550 cho mỗi kẻ địch trong 6 người |

**Việc còn lại:** 28 nhân vật khác vẫn chạy code riêng trong battle.gd. Mỗi người sẽ được chuyển sang kit khi nhập bộ kỹ năng mới của họ.

## 9. Nhập bộ kỹ năng mới: Kaido (bản đầu, chỉ số mặc định)

Nhập đúng theo thiết kế, chưa cân chỉnh:
- Đánh thường 80% ATK + 2% HP tối đa, giảm 10% ATK/MAG.
- S1 đơn mục tiêu 140% ATK + Burn.
- S2 Lá Chắn Vảy Rồng 15% HP, Khiêu khích toàn bộ địch theo Lá Chắn.
- Tuyệt kỹ 125% ATK + 2% HP toàn bộ địch, 60% Burn, rồi Lá Chắn 15% HP trong 2 lượt.
- Nội tại: giảm 12% sát thương nhận, +30% Kháng; Túy Long tối đa 4 tầng đến hết trận (mỗi tầng +3% ATK, +3% DEF, −3% sát thương nhận); hồi sinh dưới 30% HP.

**Thêm vào engine:**
- Lá Chắn theo lớp (`add_shield_layer`): có thời hạn, có thứ tự hấp thụ, báo cho kit khi lớp vỡ, hết hạn, bị xóa hoặc bị thay.
- Kit có thêm hai móc: `on_turn_end` và `on_shield_layer_end`.
- Bỏ đoạn code cũ `kaido_ult_shield` (không còn dùng).

**Đã thử từng dòng trong bảng quy tắc xử lý, tất cả đúng:**

| Tình huống | Kết quả |
|---|---|
| S2 | Khiêu khích cả 6 kẻ địch |
| Lá Chắn vỡ vì đòn đánh | Hủy Khiêu khích, phản công kẻ phá (Garp mất 1551 HP) |
| Lá Chắn hết hạn | Hủy Khiêu khích, không phản công |
| Lá Chắn bị xóa bằng kỹ năng | Hủy Khiêu khích, không phản công |
| Còn Lá Chắn từ đồng đội | Không giữ được Khiêu khích |
| Đòn 3 hit trong một hành động | Chỉ 1 tầng Túy Long; tối đa 4 tầng |
| Tuyệt kỹ | Lá Chắn riêng, không Khiêu khích |
| Kaido gục | Hủy Khiêu khích |

**Đo thử với chỉ số mặc định:** 6v6 44% → 50%, 3v3 61%. Phần cân chỉnh để sau, khi đã nhập đủ cả đội hình mới.

**Lưu ý cho khâu cân chỉnh** (luật engine có sẵn, không ghi trong mô tả):
- Đòn toàn bộ địch khi còn từ 5 kẻ địch trở lên chỉ gây ×0,48 nếu kèm hiệu ứng, ×0,62 nếu không.
- Hệ số kỹ năng sau khi nhân bậc bị chặn trần: S1 1,5; S2 2,1; tuyệt kỹ 4,2. Vì vậy S1 140% của Kaido (UR ×1,22 = 1,71) thực tế bị chặn ở 1,5.
- Tỷ lệ "100%" của hiệu ứng có tỷ lệ thực tế tối đa 95%, rồi trừ Kháng hiệu ứng.

## 10. Nhập bộ kỹ năng mới: Sengoku (chỉ số mặc định)

**Nhập đúng thiết kế, chưa cân chỉnh:**
- Đánh thường 75% ATK + 2% HP, giảm 15% Chính xác.
- S1 Lá Chắn có thời hạn (10% HP Sengoku, 2 lượt của người nhận) cho đồng đội hàng trước kể cả bản thân, kèm DEF+15%.
- S2 hàng trước địch 120% ATK + 2% HP, 50% Câm lặng, không còn xóa buff.
- Tuyệt kỹ toàn bộ địch 130% ATK + 2% HP, 35% Choáng, tự hồi 10%.
- Nội tại: giảm 15% sát thương nhận; Fleet Command +10% DEF, +15% Kháng cho cả đội; Hộ vệ hàng sau 25%, 2 lần mỗi hiệp; Đại Phật dưới 35% HP: Lá Chắn 25% trong 2 lượt + xóa hiệu ứng bất lợi.

**Thêm vào engine:**
- Hai tùy chọn mới cho khối Hộ vệ:
  - `once_per_action`: một lần kích hoạt bảo vệ cả hành động (mọi hit) trên một mục tiêu.
  - `aoe_pick_lowest`: đòn nhiều mục tiêu chỉ bảo vệ người có tỷ lệ HP thấp nhất trong số bị trúng, chọn một lần ở hit đầu.
- Biến `action_targets` ghi mục tiêu của hành động đang diễn ra.
- Đại Phật kích hoạt ngay khi xuống dưới ngưỡng, thay vì chờ hết hành động như trước.

**Đã thử từng dòng trong bảng quy tắc, tất cả đúng:**

| Tình huống | Kết quả |
|---|---|
| Đòn đơn vào hàng sau | Sengoku nhận đúng 25% |
| Đòn xuyên hàng | Vẫn kích hoạt Hộ vệ |
| Hàng trước bị đánh | Không kích hoạt |
| Đòn 3 hit trong một hành động | Chỉ tốn 1 lượt, cả 3 hit được che |
| Đòn diện rộng | Chỉ che Marco (thấp máu nhất) |
| Hành động thứ 3 trong hiệp | Không còn Hộ vệ |
| Sát thương trực tiếp không qua đòn đánh | Không Hộ vệ |
| Sengoku có Lá Chắn | Lá Chắn hấp thụ phần nhận thay |
| Xuống dưới 35% HP | Lá Chắn 3750 có thời hạn, xóa Câm lặng |
| S1 | 1500 Lá Chắn cho 3 người hàng trước |
| Sengoku gục | Gỡ Hộ vệ và Fleet Command |

**Cách hiểu khi đội không chia hàng (3v3):** "hàng sau" là mọi đồng đội khác, nên Sengoku Hộ vệ cả đội, còn S1 phủ cả đội.

**Sự cố trong lúc làm, đã khắc phục:** một lệnh sed chèn nhầm một dòng sau mọi dòng của battle.gd. Đã gỡ chính xác các dòng thừa (toàn bộ dòng chẵn đều đúng là dòng chèn nhầm), sau đó chạy lại cả 5 test và đều qua.

## 11. Nhập bộ kỹ năng mới: Jozu (chỉ số mặc định)

**Nhập đúng thiết kế, chưa cân chỉnh:**
- Đánh thường 75% ATK + 20% DEF, tự tăng DEF+12% trong 1 lượt.
- S1 đánh kẻ địch có Công cao nhất (ATK hoặc MAG theo chỉ số chính), không bị hàng trước chặn nhưng vẫn chịu giảm 20% hàng sau. Gây 125% ATK + 25% DEF, 75% Khiêu khích.
- S2: Lá Chắn có thời hạn 12% HP Jozu cho bản thân và đồng đội thấp máu nhất. Diamond Protection: chặn đòn đơn mục tiêu cho mọi đồng đội, 1 lần mỗi hiệp, 2 lần mỗi lần thi triển.
- Nội tại: DEF+18%; tối đa 4 tầng Giáp Kim Cương. Mỗi tầng +4% DEF, giảm 3% sát thương vật lý và phản 6% sát thương vật lý; phản tối đa 80% DEF mỗi hành động.
- Tuyệt kỹ Glacier Toss (bản bổ sung): 130% ATK + 25% DEF lên toàn bộ địch, giảm 15% ATK và 15 điểm % Tỷ lệ chí mạng trong 2 lượt (tỷ lệ 100%, chịu Kháng hiệu ứng).

**Thêm vào engine:**
- Khối Chặn đòn có thêm các tùy chọn:
  - `once_per_action`: nhận trọn cả chuỗi hit của một hành động.
  - `per_round`: giới hạn số lần mỗi hiệp.
  - `no_hard_cc`: không chặn được khi bị Choáng, Đóng băng, Hóa đá hoặc Tê liệt.
  - `scope: "allies"`: chặn cho mọi đồng đội.
- Kiểu mục tiêu `enemy_high_power`, được tính là đòn đơn mục tiêu nên Khiêu khích vẫn ghi đè.
- `deal_damage` truyền `opts.stat` ("atk" hoặc "mag") để kit phân biệt sát thương vật lý và phép.

**Đã thử, tất cả đúng:**

| Tình huống | Kết quả |
|---|---|
| 3 hit trong một hành động | 1 tầng; lần đó chưa phản (dùng số tầng trước hành động) |
| 4 tầng | DEF 896 → 1018; phản đúng 24% (317), đòn lớn bị chặn trần đúng 80% DEF |
| Đòn phép | Không phản, vẫn tích tầng |
| Lá Chắn hấp thụ toàn bộ | Vẫn phản, vẫn tích tầng |
| Sát thương trực tiếp/DoT | Không tích tầng |
| Bị xóa buff | Giữ tầng và DEF+18% |
| S2 | 1464 Lá Chắn cho Jozu và Vivi (thấp máu nhất); 2 lượt chặn |
| Đòn đơn vào Marco | Jozu nhận trọn, Marco 0 |
| Đòn thứ hai cùng hiệp | Không chặn |
| Hiệp mới, Xuyên hàng 3 hit | Jozu nhận cả 3 hit, chỉ tốn 1 lượt |
| Đã dùng hết 2 lượt chặn | Không chặn |
| Đòn diện rộng | Không chặn |
| Jozu bị Choáng | Không chặn |
| Jozu bị Câm lặng | Vẫn chặn |
| Chặn đòn vật lý | Có giảm và phản sát thương |
| Diamond Protection bị xóa | Hủy Chặn đòn |
| Jozu gục | Hủy Chặn đòn |
| S1 | Chọn Oden (ATK 1954 > Mihawk 1950); Khiêu khích trúng 32/40 lần |
| S1 khi Jozu đang bị Kaido khiêu khích | Đánh vào Kaido |

**Bổ sung sau (bản thiết kế phần 2):**
- Hiệu ứng đi kèm của đòn bị Chặn đòn giờ áp lên người chặn thay cho đồng đội. Qua đòn thật: Kaido đánh thường bị chặn, Jozu nhận giảm ATK/MAG, đồng đội không dính gì.
- Người chặn gục giữa chuỗi hit thì các hit còn lại không chuyển về đồng đội. Thử: Jozu còn 2500 HP gặp 3 hit, đồng đội nhận 0 cả 3 hit.
- Đòn đã bị chặn không chuyển tiếp sang Hộ vệ hay Chặn đòn khác (engine vốn đã xử lý như vậy).
- Tuyệt kỹ: 5/6 kẻ địch dính giảm ATK (1 người kháng được), 6/6 dính giảm chí mạng; chí mạng của Shanks từ 16% còn 1%.

## 12. Nhập bộ kỹ năng mới: Jinbei (chỉ số mặc định)

**Nhập đúng thiết kế, chưa cân chỉnh:**
- Đánh thường 75% ATK, tự tạo Lá Chắn 5% HP trong 1 lượt.
- S1 135% ATK + Nhiễu Loạn Áp Lực (giảm 20% sát thương trực tiếp mục tiêu gây ra, 2 lượt, 100% chịu Kháng), tự DEF+15% trong 2 lượt. Bỏ Khiêu khích cũ.
- S2 Lá Chắn có thời hạn 7% HP Jinbei cho cả đội; đồng đội khác thấp máu nhất được gộp thành 12%; xóa 1 hiệu ứng bất lợi trên bản thân. Chỉ còn Jinbei thì 7% cho bản thân.
- Tuyệt kỹ 3 đợt sóng thật: 30% ATK + 0,5% HP, 40% ATK + 0,5% HP, 50% ATK + 1% HP; sau đợt 3 cả đội nhận Thủy Triều Hộ Thể (giảm 12% sát thương trực tiếp, 2 lượt, xóa được). Bỏ Choáng và tự hồi cũ.
- Nội tại: giảm 15% sát thương nhận. Hải Lưu Bảo Hộ (thay cho Hộ vệ 40% cũ): đồng đội dưới 40% HP bị tấn công thì hóa giải 30% sát thương cả hành động, Jinbei hồi 4% HP; 1 lần mỗi hiệp.

**Thêm vào engine:**
- Móc kit `modify_ally_incoming`: đồng đội còn sống được sửa phần sát thương trực tiếp một đồng đội khác sắp nhận (sau Hộ vệ/Chặn đòn, trước Lá Chắn).
- `bonus_stat.per_hit`: hệ số cộng thêm riêng cho từng hit.
- **Sửa lỗi cộng dồn:** engine không cộng dồn hai buff cùng chỉ số (chỉ lấy buff mạnh nhất). Vì vậy nội tại cố định viết bằng buff sẽ "nuốt" buff kỹ năng; ví dụ Thủy Triều −12% không có tác dụng gì với Jinbei đang có −15%. Đã chuyển các nội tại cố định sang kit để luôn cộng dồn:
  - Jinbei: −15% sát thương nhận.
  - Sengoku: −15% sát thương nhận.
  - Kaido: −12% sát thương nhận, +30% Kháng.
  - Jozu: +18% DEF; giờ cộng được với DEF+12% của đánh thường và Fleet Command của Sengoku.
- Kết quả: Jinbei dưới Thủy Triều được −27%, Kaido −24%, Kháng của Kaido 48%.

**Đã thử, tất cả đúng:**

| Tình huống | Kết quả |
|---|---|
| Đồng đội 35% HP bị đánh | Nhận ×0,67–0,70; Jinbei hồi 496 (4%) |
| Đồng đội 50% HP | Không kích hoạt |
| Đòn 3 hit | Cả 3 hit được hóa giải |
| Đòn diện rộng | Chỉ bảo hộ Vivi (thấp máu nhất) |
| Hành động thứ hai trong hiệp | Không kích hoạt |
| DoT hoặc sát thương trực tiếp không qua đòn | Không kích hoạt, không tốn lượt |
| Đồng đội có Lá Chắn | Hóa giải trước Lá Chắn |
| Jinbei bị Choáng | Vẫn hoạt động |
| Jinbei gục | Không kích hoạt |
| Đòn bị né | Không tốn lượt |
| S2 | 868 Lá Chắn mỗi người, Ace (thấp máu nhất) 1488; xóa 1 hiệu ứng bất lợi |
| Đánh thường | Lá Chắn 620 |
| S1 | Sát thương của Garp 1102 → 908 |
| Tuyệt kỹ | Thủy Triều 6/6; kẻ địch gục ở đợt 1 không nhận đợt sau |

**Lưu ý cho khâu cân chỉnh:** Tuyệt kỹ không có hiệu ứng đi kèm nên với từ 5 kẻ địch trở lên mỗi đợt chịu ×0,62 (luật AoE có sẵn).

## 13. Nhập bộ kỹ năng mới: Kuma (chỉ số mặc định)

**Nhập đúng thiết kế, chưa cân chỉnh:**
- Nội tại Paw-Paw Repulsion:
  - Bắt đầu trận 1 lớp Paw Pad, thêm 1 lớp sau mỗi 2 lượt của Kuma, tối đa 3 lớp.
  - Mỗi lớp triệt tiêu 50% sát thương của cả một hành động tấn công; phần triệt tiêu vào Pain Bubble, tối đa 30% HP.
- Đánh thường 80% ATK, giảm 15 điểm % Chính xác.
- S1 hàng trước 110% ATK, giảm 15% SPD trong 2 lượt; tự tạo Lá Chắn 8% HP trong 1 lượt.
- S2: đồng đội khác thấp máu nhất được xóa 2 hiệu ứng bất lợi theo thứ tự ưu tiên rồi hồi 10% HP của Kuma. Pain Bubble nhận 50% HP thực tế hồi được và 2% HP mỗi hiệu ứng xóa được.
- Tuyệt kỹ 125% ATK toàn bộ địch, cộng Pain Bubble chia đều theo số kẻ địch còn sống lúc bắt đầu, giảm 15 nộ mỗi mục tiêu. Bỏ Choáng cũ.

**Thêm vào engine:**
- `flat_bonus` (opts): sát thương cộng thêm cố định, không nhân chí mạng nhưng vẫn chịu DEF và tăng/giảm sát thương. Bị né thì mất.
- `store_bonus` (kỹ năng): chia kho tích trữ cho số mục tiêu còn sống, cộng vào hit đầu, rồi đưa kho về 0.
- Hiệu ứng `energy_down` (giảm nộ, có tỷ lệ, chịu Kháng); áp sau khi mục tiêu đã nhận +10 nộ từ đòn.
- `cleanse_ordered(t, n)`: thanh tẩy theo thứ tự ưu tiên, **kể cả khống chế cứng**. Hàm `cleanse` cũ bỏ qua Choáng/Đóng băng.
  - Nhân tiện sửa Đại Phật của Sengoku: thiết kế ghi "xóa toàn bộ hiệu ứng bất lợi", nhưng trước đây vẫn để lại Choáng.

**Đã thử, tất cả đúng:**

| Tình huống | Kết quả |
|---|---|
| Lớp Paw Pad theo lượt của Kuma | 1 → 2 (lượt 2) → 3 (lượt 4) → giữ 3 |
| Một hành động | Triệt tiêu đúng 50%, phần đó vào Pain Bubble |
| Đòn 3 hit | Chỉ tốn 1 lớp, cả 3 hit được triệt tiêu |
| Đòn phép | Vẫn kích hoạt |
| Đòn bị né | Không tốn lớp |
| DoT hoặc phản sát thương | Không kích hoạt |
| Kuma bị Choáng | Vẫn kích hoạt |
| Pain Bubble đầy | Dừng ở 3300, phần dư mất |
| Có Lá Chắn | Triệt tiêu trước, Lá Chắn hấp thụ phần còn lại |
| Bị xóa buff | Giữ lớp |
| Kuma gục | Mất hết lớp và Pain Bubble |
| S1 | Trúng 3 người hàng trước, giảm SPD (có người kháng được); Lá Chắn 880 |
| S2, Ace 30% HP có Choáng/Burn/ATK-10% | Xóa Choáng và Burn trước, giữ debuff ATK; hồi 1100; Pain +990 đúng như ví dụ |
| S2, đồng đội đầy máu không debuff | Pain +0 |
| Tuyệt kỹ với Pain 3300 | Mỗi mục tiêu chịu thêm khoảng 280–510 sau DEF; nộ 0/30/90/100 → 0/25/85/85 (một người kháng được); Pain về 0, giữ Paw Pad |

**Lưu ý cho khâu cân chỉnh:**
- Luật AoE ×0,48 (khi từ 5 kẻ địch trở lên, kỹ năng có hiệu ứng đi kèm) chỉ áp vào phần 125% ATK, không áp vào phần Pain Bubble.
- Phần Pain Bubble vẫn bị giảm 20% khi mục tiêu ở hàng sau.
