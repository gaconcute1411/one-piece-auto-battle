# Review kỹ năng & cân bằng v4 (bản nháp để duyệt)

Ngày đo: 12/12/2026 · Công cụ: `tools/balance_report.tscn` (6.168 trận, chỉ số gốc cấp 1, không trang bị, không sao).
Tỉ lệ thắng 3v3 = tỉ lệ thắng của các đội ngẫu nhiên có nhân vật đó. 50% là trung bình.

## 1. Hiện trạng theo bậc

| Bậc | Nhân vật (thắng 3v3) |
|---|---|
| **UR** | Akainu **93%**, Kaido **84%**, Whitebeard 73%, Big Mom 64%, Sengoku 61%, Garp 59%, Shanks 58%, Rayleigh 56%, Oden 55%, Marco 54%, Mihawk 53%, Buggy 49%, Dragon 46%, Mansherry 40%, Shirahoshi **35%** |
| **SP** | Zoro **74%**, Sabo 68%, Boa Hancock 50%, Magellan 49%, Enel 46%, Ace 45%, Aokiji 40%, Kizaru 39%, Law 39%, Blackbeard 37%, Ivankov 33%, Chopper 33%, Vivi **29%** |
| **SSR** | Kuma 47%, Jinbei 39%, Doflamingo 39%, Jozu 37%, Reiju **30%** |

Hai vấn đề lớn nhất:
- Các bậc chồng lên nhau: một số SP (Zoro, Sabo) mạnh hơn hầu hết UR, còn 2 UR (Mansherry, Shirahoshi) yếu hơn gần hết SSR.
- **Cả 7 healer đều nằm ở nửa dưới**, chỉ trừ Marco. Ở bảng 1v1, healer thắng 4–11%.

## 2. Lỗi hệ thống (sửa trước, rồi đo lại)

Các lỗi này làm méo mọi con số phía sau. Chỉnh từng nhân vật trước khi sửa chúng là vô ích.

| # | Vấn đề | Ảnh hưởng | Đề xuất |
|---|---|---|---|
| H1 | **Burn và Dung nham = 30% HP tối đa của mục tiêu mỗi lượt, không giới hạn**, khi kỹ năng không ghi `dmg_pct` (`apply_status` trong `battle.gd`). Chú thích `BURN_PCT` lại ghi "30% chỉ số chính". | Akainu 93%, Kaido 84%, Sabo 68%. Kaido Ultimate đốt toàn đội địch: mỗi kẻ địch mất 60% HP chỉ từ Burn. | **Đã chốt:** Burn = **4% HP tối đa/lượt, tối đa 60% chỉ số chính của người gây** (giống Bleed/Burn của Big Mom). Dung nham = **5%, tối đa 70% MAG**, vẫn giữ DEF-15%. |
| H2 | Trần hồi máu: mỗi hiệp, một đội chỉ được hồi tối đa **50% lượng sát thương đội địch gây ra** (`remaining_sustain_budget`). | Healer bị cắt phần lớn lượng hồi, mà gần như không gây sát thương (Shirahoshi 28 ST/trận). | **Đã chốt:** nâng trần lên **75%**, không tính Lá Chắn vào trần. Mỗi healer có ít nhất một đòn gây 60–90% MAG. |
| H3 | Thứ tự lượt dùng SPD gốc (`u["spd"]`), không tính buff/debuff. | Mọi hiệu ứng ±SPD (Dragon, Vivi, Kuma, Big Mom, Dragon nội tại) **không đổi thứ tự lượt**, nên gần như vô dụng. | **Đã chốt:** tính thứ tự lượt bằng `get_stat(u, "spd")` ở đầu mỗi hiệp. |
| H4 | Hệ số sát thương theo bậc: SSR 1.00 · SP 1.08 · UR Tier 2 1.16 · UR Tier 1 1.24. Mọi UR cũ không ghi biến thể nên mặc định là Tier 1. | Khó đoán, chồng thêm lên chênh lệch chỉ số gốc vốn đã lớn. | Gộp UR về một mức **1.22** (bỏ Tier 1/Tier 2), SP 1.08, SSR 1.00. Khoảng cách bậc dốc nên giữ hệ số UR cao. |
| H5 | Mô tả của 24 nhân vật cũ lệch số liệu thật (ví dụ Zoro Ultimate ghi 6 × 110% ATK, thực tế 6 × 50%; Marco ghi hồi 380% MAG, thực tế 190%). | Người chơi đọc sai. | Viết lại toàn bộ mô tả sau khi chốt số. |

## 3. Khung cân bằng đề xuất

**Mục tiêu tỉ lệ thắng 3v3 (cùng cấp) — đã chốt "dốc":** UR 62–68% · SP 48–52% · SSR 32–38%. Không nhân vật nào vượt 72% hoặc dưới 28%.

**Ngân sách hệ số sát thương** (trước hệ số bậc; dùng ATK hoặc MAG tùy chỉ số chính):

| Kỹ năng | Đơn mục tiêu | Một hàng / 2 mục tiêu | Toàn bộ địch |
|---|---|---|---|
| Đánh thường | 0.8–1.0 | — | — |
| S1 (hồi 2) | 1.6–2.0 | 1.1–1.3 | 0.8–1.0 |
| S2 (hồi 3) | 2.0–2.4 | 1.4–1.6 | 1.0–1.2 |
| Ultimate | 3.2–3.8 | 2.0–2.4 | 1.6–1.9 |

Mỗi hiệu ứng phụ mạnh (khống chế cứng, xuyên giáp ≥25%, DoT) trừ khoảng 10–15% hệ số. Healer: hồi bằng 60–75% ngân sách trên, kèm một đòn gây sát thương nhỏ.

**Vai trò (mỗi nhân vật một vai trò chính):**
- **Đỡ đòn:** Kaido, Sengoku, Big Mom, Jinbei, Jozu, Kuma
- **Sát thủ (đơn mục tiêu):** Zoro, Mihawk, Shanks, Kizaru
- **Đấu sĩ (bền + sát thương):** Garp, Rayleigh, Whitebeard, Oden, Buggy
- **Pháp sư (diện rộng / DoT):** Akainu, Ace, Sabo, Magellan, Doflamingo, Blackbeard
- **Khống chế:** Aokiji, Enel, Boa Hancock
- **Hồi máu:** Marco, Mansherry, Shirahoshi, Chopper, Ivankov
- **Hỗ trợ (nạp nộ / tăng chỉ số):** Dragon, Law, Vivi, Reiju

## 4. Đề xuất từng nhân vật

Số % là tỉ lệ thắng 3v3 hiện tại. Phần "Đề xuất" là hướng và con số khởi điểm. Con số cuối cùng sẽ chốt sau khi sửa H1–H4 và đo lại.

### UR

| Nhân vật | % | Vấn đề | Đề xuất |
|---|---|---|---|
| Akainu | 93 | Dung nham không giới hạn trên mọi đòn, kèm kết liễu dưới 12% HP. | Sau H1: đánh thường chỉ 50% tỷ lệ gây Dung nham. Giữ cơ chế kết liễu. Vai trò: pháp sư kết liễu. |
| Kaido | 84 | Burn không giới hạn trên S1 và Ultimate, giảm 15% sát thương nhận, hồi sinh tại chỗ 22% HP. | Sau H1: giữ bộ chống chịu. Ultimate 0.6 + 4% HP → 1.2 + 3% HP (tối đa 50% ATK) để sát thương ổn định hơn. |
| Whitebeard | 73 | Ultimate +1.8% sát thương cho mỗi 1% HP đã mất (mất 50% HP → ×1.9), S1 1.15 toàn bộ địch mà chỉ hồi 2 lượt. | Thưởng theo HP đã mất 0.018 → **0.012** (tối đa +90% khi mất 75% HP). S1 1.15 → **1.05**. |
| Big Mom | 64 | 17.200 HP +15%, hút máu 45%, hồi 8% sát thương gây ra, Lá Chắn 20%. | Trong mục tiêu UR. Giữ nguyên, đo lại sau H1–H4. |
| Sengoku | 61 | Sát mục tiêu (62–68%). | Sau H1 nhiều khả năng tự lên mục tiêu (bớt bị Burn đè). Nếu chưa đủ: HP +5%. |
| Garp | 59 | Dưới mục tiêu. | Đo lại sau H1/H4. Nếu chưa đủ: S2 Blue Hole choáng 40% → **50%**. |
| Shanks | 58 | Dưới mục tiêu. | Đo lại sau H1/H4. Nếu chưa đủ: S1 2.1 → **2.3**. |
| Rayleigh | 56 | Dưới mục tiêu. Ultimate 4.9 đơn mục tiêu là đòn kết liễu, phù hợp UR. | Giữ Ultimate. S2 tỷ lệ choáng 50% → **65%**. |
| Oden | 55 | Dưới mục tiêu. | Nội tại ATK+10% → **+15%**. |
| Marco | 54 | Healer duy nhất hoạt động tốt, nhưng dưới mục tiêu UR. | Đo lại sau H2 (trần hồi 75% sẽ tăng Marco nhiều nhất). |
| Mihawk | 53 | Dưới mục tiêu khá xa. | S1 lan 0.7 → **0.9**. Ultimate 3.2 → **3.6**. |
| Buggy | 49 | Né tránh và phản kích ngẫu nhiên, sát thương thấp; thấp hơn nhiều SP. | Ultimate 1.9 → **2.4** (một cột). Phản kích khi né 0.9 → **1.2** ATK. HP 11.200 → 12.000. |
| Dragon | 46 | Bộ kỹ năng xoay quanh SPD, nhưng SPD không đổi thứ tự lượt (H3). cp_role đang là Healer dù không hồi máu. | Sau H3 đo lại. Đổi cp_role → **DPS** hoặc thêm vai trò "Hỗ trợ" vào công thức lực chiến. |
| Mansherry | 40 | Bị trần hồi máu (H2). Ultimate tự gây Kiệt sức 2 lần (`self_fx` + `energy_exhaust_self`). | Sau H2 đo lại. Bỏ một trong hai Kiệt sức. |
| Shirahoshi | 35 | UR Tier 1 nhưng thấp nhất UR. Hồi nhiều nhưng không gây sát thương. | Sau H2: S2 Sea King's Roar thêm sát thương **1.0 MAG** toàn bộ địch (hiện chỉ giảm ATK). |

### SP

| Nhân vật | % | Vấn đề | Đề xuất |
|---|---|---|---|
| Zoro | 74 | S2 cộng **+200% sát thương chí mạng** lên một hàng; thắng 88% trận 1v1. | S2 +200% → **+80%**. Giữ nguyên Ultimate 6 nhát. |
| Sabo | 68 | Phụ thuộc Burn không giới hạn (H1). | Sau H1 đo lại; nhiều khả năng cần **tăng** S2 0.85 → 1.0. |
| Boa Hancock | 50 | Trong mục tiêu. | Giữ nguyên. |
| Magellan | 49 | Trong mục tiêu. | Giữ nguyên. |
| Enel | 46 | Hơi thấp. | S2 tỷ lệ tê liệt 25% → **35%**. |
| Ace | 45 | Burn sẽ yếu đi sau H1, mà Ace sống bằng kích nổ Burn. | Sau H1: kích nổ Burn gây **150%** lượng Burn còn lại (thay vì 100%). |
| Aokiji | 40 | Lạnh cóng cộng dồn chậm, Ultimate chỉ đánh hàng sau. | Ultimate → **toàn bộ địch 1.7**, 30% đóng băng mục tiêu đang Lạnh cóng 3 tầng. |
| Kizaru | 39 | SPD 120 nhưng sát thương thấp, HP 8.800. | S2 1.05 × 2 → **1.2 × 2**. HP 8.800 → 9.400. |
| Law | 39 | S1 hồi chỉ 0.3 MAG. | S1 hồi 0.3 → **0.8 MAG**. Vai trò hỗ trợ: giải khống chế + tăng SPD (cần H3). |
| Blackbeard | 37 | Chỉ mạnh khi địch có Lá Chắn. | Ultimate 2.2 → **2.5**. Đánh thường khóa hồi phục 20% → 35%. |
| Ivankov | 33 | Bị trần hồi máu (H2). | Sau H2 đo lại. Hormone đã sửa ở commit `c28d6ae`. |
| Chopper | 33 | HP 8.800, DEF 380: chết đầu tiên (sống sót 13%). | HP → **9.800**, DEF → 430. Đổi tên trong trận về "Chopper". |
| Vivi | 29 | Phụ thuộc SPD (H3) và trần hồi máu (H2). | Sau H2/H3 đo lại. Lời Cầu Mưa: nạp 15 → **20** nộ. |

### SSR

| Nhân vật | % | Vấn đề | Đề xuất |
|---|---|---|---|
| Kuma | 47 | Vượt mục tiêu SSR (32–38%) khá xa; 1v1 thắng 71%. | Ultimate 1.65 → **1.4**, choáng 30% → **20%**. |
| Jinbei | 39 | Sát trần mục tiêu. | Giữ nguyên; đo lại sau H1–H4. |
| Doflamingo | 39 | Sát trần mục tiêu. | Giữ nguyên; đo lại sau H1–H4. |
| Jozu | 37 | Trong mục tiêu, nhưng 1v1 chỉ 20%. | Giữ tỉ lệ thắng; đổi bớt sát thương lấy độ bền: đánh thường 0.65 → 0.55, S2 Lá Chắn 16% → **20%**. |
| Reiju | 30 | Dưới mục tiêu; healer SSR sống sót 8%. | HP 8.800 → **9.400**. Đo lại sau H2. |

## 5. Thứ tự thực hiện

1. Sửa H1 (Burn/Dung nham), H2 (trần hồi máu), H3 (thứ tự lượt theo SPD thực), H4 (hệ số bậc). Chạy 5 test và báo cáo cân bằng.
2. Áp các đề xuất ở mục 4 theo từng nhóm, mỗi nhóm đo lại một lần, cho tới khi mọi bậc nằm trong mục tiêu.
3. Viết lại mô tả cho cả 33 nhân vật theo số cuối cùng.
4. Cập nhật `battle_parity_test` (đổi lối chơi sẽ đổi kết quả của các seed cố định).

## 6. Kết quả sau khi sửa H1–H4

Đã sửa trong `battle.gd`:
- **H1:** Burn = 4% HP tối đa/lượt, trần 60% chỉ số chính của người gây (`BURN_PCT`, `BURN_CAP`); Dung nham = 5%, trần 70% MAG (`MAGMA_PCT`, `MAGMA_CAP`).
- **H2:** trần hồi máu 50% → 75% (`SUSTAIN_CAP`); Lá Chắn không còn tính vào trần. Shirahoshi S2 thêm sát thương 1.0 MAG lên toàn bộ địch; Mansherry đánh thường 0.5 → 0.7 MAG.
- **H3:** thứ tự lượt sắp theo `get_stat(u, "spd")` ở đầu mỗi hiệp.
- **H4:** hệ số sát thương kỹ năng: UR 1.22 · SP 1.08 · SSR 1.00 (bỏ Tier 1/Tier 2).

Đo lại (6.168 trận). Cột "Trước" là kết quả ở mục 1.

| Bậc (mục tiêu) | Nhân vật: sau (trước) |
|---|---|
| **UR (62–68%)** | Sengoku **80** (61) · Big Mom **77** (64) · Whitebeard **76** (73) · Marco 68 (54) · Kaido 66 (84) · Akainu 65 (93) · Garp 62 (59) · Rayleigh 61 (56) · Shanks 59 (58) · Mihawk 58 (53) · Oden 57 (55) · Dragon 54 (46) · Buggy 51 (49) · Mansherry **44** (40) · Shirahoshi **43** (35) |
| **SP (48–52%)** | Zoro **75** (74) · Magellan 49 (49) · Boa Hancock 47 (50) · Sabo 46 (68) · Aokiji 44 (40) · Enel 44 (46) · Law 39 (39) · Ace 38 (45) · Blackbeard 38 (37) · Kizaru 35 (39) · Chopper 35 (33) · Ivankov 31 (33) · Vivi **26** (29) |
| **SSR (32–38%)** | Kuma **46** (47) · Jinbei 37 (39) · Doflamingo 37 (39) · Jozu 37 (37) · Reiju 27 (30) |

Nhận xét:
- Akainu và Kaido về đúng mục tiêu UR nhờ H1.
- Bỏ trần cho Lá Chắn đẩy các nhân vật tạo khiên lớn lên quá cao: **Sengoku** (khiên 12% HP tối đa cho hàng trước) và **Big Mom** (khiên 20% HP tối đa + hút máu). Healer UR (Marco) đã vào mục tiêu; Mansherry, Shirahoshi vẫn thấp.
- Healer SP và SSR vẫn yếu nhất bảng.

**Ưu tiên cho bước 2 (chỉnh từng nhân vật):**
1. Giảm: Sengoku, Big Mom, Whitebeard (UR > 72%), Zoro (SP 75%), Kuma (SSR 46%).
2. Tăng: Mansherry, Shirahoshi, Buggy, Dragon (UR < 55%); Vivi, Ivankov, Chopper, Kizaru, Ace, Blackbeard, Law (SP < 40%); Reiju (SSR 27%).
3. Giữ, đo lại sau bước 1–2: các nhân vật còn lại.

## 7. Bước 2: chỉnh từng nhân vật (5 vòng đo)

### Kết quả cuối (thắng 3v3, 6.168 trận)

| Bậc | Nhân vật |
|---|---|
| **UR** (TB ≈ 62%) | Marco 68 · Whitebeard 67 · Akainu 66 · Rayleigh 65 · Big Mom 64 · Garp 64 · Shanks 63 · Sengoku 63 · Oden 60 · Dragon 60 · Mihawk 59 · Kaido 58 · Buggy 58 · Shirahoshi 57 · Mansherry 55 |
| **SP** (TB ≈ 44%) | Zoro 53 · Magellan 49 · Boa Hancock 48 · Aokiji 46 · Ace 45 · Enel 45 · Ivankov 43 · Blackbeard 43 · Sabo 43 · Law 39 · Chopper 38 · Vivi 38 · Kizaru 35 |
| **SSR** (TB ≈ 31%) | Kuma 35 · Jinbei 32 · Doflamingo 32 · Jozu 31 · Reiju 27 |

Các bậc không còn chồng lên nhau: UR thấp nhất (55%) cao hơn SP cao nhất (53%).

**Lưu ý về mục tiêu:** trong 3v3 ngẫu nhiên, trung bình của cả 33 nhân vật luôn là 50%. Với 15 UR quanh 62% và 5 SSR quanh 31%, trung bình 13 SP buộc phải vào khoảng 44%. Mục tiêu SP 48–52% ở mục 3 không thể đạt cùng lúc với mục tiêu UR và SSR; khoảng cách giữa các bậc (UR hơn SP ~18 điểm, SP hơn SSR ~13 điểm) mới là thước đo đúng.

**Bài học:** tăng hệ số hồi máu gần như không có tác dụng vì lượng hồi của cả đội bị trần 75%. Healer chỉ mạnh lên khi được thêm thứ nằm ngoài trần: Lá Chắn, độ bền, sát thương.

### Thay đổi theo nhân vật

**UR**
- **Whitebeard:** S1 1.15 → 0.9; Ultimate 2.6 → 1.9, thưởng theo HP đã mất 1.8% → 0.8% mỗi 1%; nội tại HP +15% → +8%, DEF +20% → +10%, Quake Counter ATK +10% → +8%/tầng; Bất Khuất Lá Chắn 20% → 10% HP, nộ cho đồng đội +20 → +10.
- **Big Mom:** HP 17.200 → 16.000; nội tại HP +15% → +8%, hồi 8% → 5% sát thương gây ra, Soul Rage MAG +25% → +15%, DEF +15% → +10%; S1 hút máu 45% → 30%; Ultimate Lá Chắn 20% → 12% HP.
- **Sengoku:** S1 Lá Chắn 12% → 7% HP; Ultimate trần thưởng theo HP mục tiêu 70% → 40% ATK, choáng 40% → 30%; Kim Thân giảm sát thương nhận 15% → 10%; Đại Phật Lá Chắn 40% → 25% HP.
- **Marco:** Ultimate hồi 1.9 → 1.5 MAG, hồi sinh 40% → 30% HP.
- **Kaido:** S2 Lá Chắn 10% → 15% HP.
- **Mihawk:** ATK 1.820 → 1.950; S1 lan 0.7 → 0.9; Ultimate 3.2 → 3.6.
- **Buggy:** HP 11.200 → 12.000; ATK 1.510 → 1.650; Ultimate 1.9 → 2.7; phản kích khi né 0.9 → 1.2 ATK.
- **Dragon:** đánh thường 0.8 → 1.0; S2 1.2 → 1.5; Ultimate 1.75 → 2.0.
- **Oden:** nội tại ATK +10% → +15%.
- **Shanks:** S1 2.1 → 2.3.
- **Rayleigh:** S2 tỷ lệ choáng 50% → 65%.
- **Mansherry:** HP 12.400 → 14.000; MAG 1.600 → 1.720; đánh thường 0.5 → 1.0; S1 hồi 0.95 → 1.2 MAG + Lá Chắn toàn đội 0.5 MAG; S2 Lá Chắn 0.4 → 0.9 MAG; Ultimate hồi 2.6 → 3.0 MAG + Lá Chắn toàn đội 0.8 MAG.
- **Shirahoshi:** HP 11.000 → 13.200; MAG 1.380 → 1.600; DEF 460 → 560; đánh thường hồi 0.55 → 0.75 MAG; S2 thêm sát thương 1.3 MAG toàn bộ địch, Lá Chắn toàn đội 0.85 → 1.2 MAG.
- Akainu, Garp: không đổi ở bước 2.

**SP**
- **Zoro:** ATK 1.480 → 1.400; S1 3 × 0.75 → 3 × 0.65; S2 1.7 → 1.4, +200% → +80% sát thương chí mạng; Ultimate 6 × 0.5 → 6 × 0.42, nhát cuối +250% → +150% sát thương chí mạng.
- **Kizaru:** HP 8.800 → 10.400; ATK 1.240 → 1.450; DEF 400 → 460; đánh thường 0.85 → 1.1; S1 1.8 → 2.5; S2 2 × 1.05 → 2 × 1.4; Ultimate 1.9 → 2.6.
- **Ace:** HP 9.800 → 10.400; MAG 1.480 → 1.550; đánh thường 0.8 → 0.95; S1 1.8 → 2.0; S2 1.3 → 1.6; Ultimate 3.2 → 3.5.
- **Blackbeard:** MAG 1.480 → 1.560; đánh thường khóa hồi phục 20% → 35%; S1 1.65 → 1.9; S2 1.15 → 1.3; Ultimate 2.2 → 2.8.
- **Sabo:** MAG 1.460 → 1.530; S2 0.85 → 1.0; Ultimate 1.7 → 1.9.
- **Enel:** MAG 1.440 → 1.510; S2 tê liệt 25% → 35%; Ultimate 2.05 → 2.3.
- **Aokiji:** MAG 1.350 → 1.420; Ultimate 2.3 → 2.6.
- **Boa Hancock:** MAG 1.470 → 1.530; Ultimate 1.5 → 1.7.
- **Law:** MAG 1.340 → 1.420; đánh thường 0.75 → 1.0; S1 hồi 0.3 → 0.8 MAG; S2 1.4 → 1.8; Ultimate Lá Chắn toàn đội 0.6 → 1.0 MAG.
- **Ivankov:** HP 10.300 → 11.800; đánh thường 0.75 → 1.0; S1 hồi 1.1 → 1.4 MAG + Lá Chắn 1.2 MAG; S2 thêm Lá Chắn 0.8 MAG; Ultimate hồi 2.5 → 2.9 MAG.
- **Chopper:** HP 8.800 → 9.800; DEF 380 → 430; MAG 1.180 → 1.300; đánh thường 0.7 → 1.0; S2 Lá Chắn 0.8 → 1.2 MAG; Ultimate thêm Lá Chắn toàn đội 0.8 MAG.
- **Vivi:** HP 10.100 → 11.800; DEF 480 → 540; MAG 1.320 → 1.400; đánh thường 0.7 → 1.0; S1 hồi 1.0 → 1.3 MAG + Lá Chắn 1.2 MAG; S2 nạp nộ 15 → 30; Ultimate hồi 2.1 → 2.6 MAG + Lá Chắn toàn đội 1.0 MAG.
- Magellan: không đổi.

**SSR**
- **Kuma:** HP 12.000 → 11.000; S1 Lá Chắn 9% → 6% HP; Ultimate 1.65 → 1.4, choáng 30% → 20%.
- **Jozu:** DEF 700 → 760; S2 Lá Chắn 16% → 20% HP.
- **Reiju:** HP 8.800 → 10.800; DEF 400 → 460; MAG 1.220 → 1.320; đánh thường 0.7 → 0.9, hồi 0.4 → 0.6 MAG; S2 Lá Chắn 0.8 → 1.5 MAG; Ultimate hồi 1.9 → 2.3 MAG + Lá Chắn toàn đội 0.8 MAG.
- Jinbei, Doflamingo: không đổi.

**Test cập nhật theo số mới:** `combat_power_test` (lực chiến Zoro 3.974 → 3.927, Jozu 3.400 → 3.416), `skill_alignment_test` (Marco hồi sinh 30%).

### Còn lại
- Kizaru (35%) và Reiju (27%) vẫn thấp nhất bậc mình dù đã tăng nhiều; có thể cần đổi cơ chế chứ không chỉ tăng số.
- Mô tả kỹ năng của cả 33 nhân vật chưa cập nhật theo số mới (bước 3).

## 8. Bỏ trần hồi máu

Theo yêu cầu, đã bỏ hẳn trần hồi máu theo hiệp (`SUSTAIN_CAP`, `remaining_sustain_budget`, `forecast_team_damage_output` và các biến theo dõi trong `battle.gd`). Hồi HP và Lá Chắn giờ đều không bị giới hạn.

**Ảnh hưởng ngay khi bỏ trần (chưa chỉnh lại):** healer vọt lên đầu bảng: Marco 76%, Shirahoshi 71%, Mansherry 70%, Ivankov (SP) 60%. Tank và đấu sĩ tụt: Kaido 48%, Big Mom 51%. Trận dài gần gấp đôi: trung bình 10,9 hiệp so với 6,1, và **10% số trận hòa** vì chạm giới hạn 40 hiệp.

**Đã chỉnh lại (2 vòng):**
- Bỏ các mức tăng hồi máu ở bước 2 vốn chỉ để bù cho trần: Mansherry (MAG 1.720 → 1.600, S1 hồi 1.2 → 0.95, Ultimate 3.0 → 2.6, Lá Chắn toàn đội ở Ultimate 0.8 → 0.5 MAG), Shirahoshi (MAG 1.600 → 1.450, đánh thường hồi 0.75 → 0.55, Lá Chắn S2 1.2 → 0.9 MAG), Ivankov (S1 hồi 1.4 → 1.1, Lá Chắn 1.2 → 0.6 MAG, Ultimate 2.9 → 2.5), Vivi (S1 hồi 1.3 → 1.0, Ultimate 2.6 → 2.1).
- Marco: nội tại tăng hồi 25% → 15%, S1 hồi 1.3 → 1.0, đánh thường hồi 0.9 → 0.7, Lá Chắn S2 18% → 12% HP.
- Trả lại một phần những gì đã giảm: Kaido HP 15.500 → 16.500, Ultimate 0.6 → 0.9; Big Mom HP 16.000 → 17.200, hút máu 30% → 40%; Whitebeard Ultimate 1.9 → 2.2.
- Sabo S1 1.15 → 1.3; Magellan MAG 1.380 → 1.460; Enel S1 1.8 → 2.0; Doflamingo Ultimate 3 × 0.7 → 3 × 0.8.

**Kết quả (6.168 trận):**

| Bậc | Nhân vật |
|---|---|
| **UR** (TB ≈ 60%) | Marco 73 · Rayleigh 66 · Shirahoshi 66 · Mansherry 65 · Shanks 64 · Dragon 63 · Garp 60 · Whitebeard 59 · Mihawk 58 · Sengoku 57 · Akainu 57 · Oden 57 · Buggy 54 · Big Mom 53 · Kaido 52 |
| **SP** (TB ≈ 45%) | Ivankov 54 · Zoro 52 · Vivi 51 · Chopper 48 · Law 47 · Magellan 46 · Aokiji 45 · Ace 44 · Boa Hancock 44 · Blackbeard 43 · Enel 41 · Sabo 40 · Kizaru 34 |
| **SSR** (TB ≈ 32%) | Reiju 37 · Kuma 31 · Jinbei 31 · Jozu 31 · Doflamingo 29 |

Độ dài trận: trung bình 10,6 hiệp, **8,9% trận hòa** (trước khi bỏ trần: 6,1 hiệp, 1,9% hòa). **Đã chốt: giữ nguyên**, chấp nhận trận dài và tỉ lệ hòa này.

## 9. Viết lại mô tả (bước 3)

Đã viết lại mô tả của cả 33 nhân vật (165 đoạn: nội tại, đánh thường, S1, S2, Ultimate) theo số liệu và code hiện tại. Mô tả cũng bỏ các cơ chế không còn tồn tại (ví dụ Zoro không còn dùng lại Ultimate, Shanks S2 không còn thưởng khi mục tiêu trên 70% HP, Whitebeard S1 không còn choáng).

**Lỗi tìm thấy khi đối chiếu code (chưa sửa; mô tả viết theo ý đồ thiết kế):**
1. **Sengoku S1 đánh chính đồng đội.** Kỹ năng nhắm hàng trước phe mình nhưng vẫn có `hits: [1.2]`, nên gây 120% ATK lên Sengoku và đồng đội hàng trước trước khi cho Lá Chắn (đã kiểm chứng: Zoro mất 1.645 HP).
2. **Ultimate Reiju không gây sát thương lên địch.** Nhắm phe mình (`ally_all`) với `hits: [1.7]`, nên 170% MAG đánh vào đồng đội rồi được hồi lại; kẻ địch không mất HP.
3. **Ultimate Teach đảo ngược.** Hiệu ứng hấp thụ 2 đòn được gắn lên kẻ địch, nên chính kẻ địch chặn 2 đòn tiếp theo của đội Teach và phản 25% sát thương về đội Teach.
4. **Kết liễu của Akainu gần như vô dụng.** Sát thương bị giới hạn thêm bởi 80% ATK, mà Akainu chỉ có 300 ATK (≈ 240 sát thương).
5. **Guard Point của Chopper kích hoạt hai lần.** Hai đoạn code riêng (`apply_damage` 110% MAG + DEF và `passive_checks` 90% MAG) đều chạy, tổng 200% MAG Lá Chắn.
6. Teach S2 phá toàn bộ Lá Chắn trước khi đánh, nên phần "+20% sát thương lên mục tiêu có Lá Chắn" và "giảm 20% Lá Chắn hiện có" không bao giờ có tác dụng.

## 10. Sửa 6 lỗi và cân lại

**Đã sửa (kiểm chứng bằng trận dựng sẵn):**
1. Sengoku S1: bỏ `hits`, giờ chỉ cho Lá Chắn hàng trước và DEF cho bản thân.
2. Kỹ năng hỗ trợ có sát thương (Ultimate Reiju): phần sát thương giờ đánh toàn bộ kẻ địch; hồi máu và Lá Chắn vẫn dành cho đồng đội (`cast()` trong `battle.gd`).
3. Ultimate Teach: hiệu ứng hấp thụ giờ kiểm tra trên kẻ ra đòn; 2 đòn tiếp theo của kẻ địch vào đội Teach bị chặn và phản 25%.
4. Akainu kết liễu: bỏ giới hạn 80% ATK, giờ là 12% HP tối đa (không quá 300% MAG).
5. Chopper Guard Point: bỏ bản trùng trong `passive_checks`, chỉ còn 110% MAG + DEF 15%.
6. Teach S2: bỏ `break_shield_all`; phần +20% sát thương lên mục tiêu có Lá Chắn và giảm 18% Lá Chắn hiện có giờ có tác dụng.

**Ảnh hưởng và chỉnh lại:** sau khi sửa, Reiju vọt từ 37% lên 54% và Sengoku lên 68%. Đã chỉnh:
- Reiju: HP 10.800 → 9.200, MAG 1.320 → 1.220, DEF 460 → 400 (bỏ các mức tăng bù trần hồi máu); đánh thường hồi 0.6 → 0.4 MAG; S2 Lá Chắn 1.5 → 0.8 MAG; Ultimate 0.5 MAG sát thương, hồi 2.3 → 1.4 MAG, Lá Chắn toàn đội 0.8 → 0.3 MAG.
- Sengoku S1 Lá Chắn 7% → 5% HP.
- Marco: đánh thường hồi 0.7 → 0.55, S1 1.0 → 0.85, S2 1.0 → 0.8, Ultimate 1.5 → 1.3 MAG.
- Tăng: Kaido HP 16.500 → 17.500, S1 1.1 → 1.25, Ultimate 0.9 → 1.05; Big Mom S2 1.5 → 1.7, Ultimate 1.7 → 1.9; Buggy S1 1.15 → 1.3; Sabo S2 1.0 → 1.15.

**Kết quả (6.168 trận):**

| Bậc | Nhân vật |
|---|---|
| **UR** (TB ≈ 61%) | Marco 67 · Sengoku 65 · Rayleigh 65 · Mansherry 65 · Shirahoshi 65 · Shanks 65 · Dragon 60 · Akainu 60 · Big Mom 59 · Whitebeard 57 · Buggy 57 · Garp 57 · Kaido 57 · Mihawk 57 · Oden 57 |
| **SP** (TB ≈ 45%) | Ivankov 53 · Zoro 51 · Vivi 48 · Blackbeard 48 · Law 46 · Chopper 45 · Boa Hancock 44 · Aokiji 43 · Magellan 43 · Ace 43 · Enel 40 · Sabo 39 · Kizaru 33 |
| **SSR** (TB ≈ 32%) | Reiju 34 · Kuma 32 · Jinbei 32 · Jozu 31 · Doflamingo 31 |

Mô tả của các nhân vật bị đổi số đã cập nhật theo.
