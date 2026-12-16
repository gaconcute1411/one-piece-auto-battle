# Khung cơ chế kỹ năng – 48 nhân vật (bản khung, chưa chốt số)

Mục đích: mô tả **cơ chế** của từng nhân vật mà chưa gắn số chính thức. Mọi người dùng chung bảng chỉ số chuẩn (mục 1) và thang mức (mục 2), rồi chạy nhiều ca test (mục 4) mới chốt số riêng.

- Bộ 15 người đã thiết kế (01–15) vẫn giữ số đề xuất trong tài liệu riêng (`role_redesign_6v6.md`, `thiet_ke_sat_thu_v1.md`); các số đó là **tham khảo**, khung này mới là đầu vào cho đợt test.
- Game đang chạy không bị ảnh hưởng bởi tài liệu này.
- 01–33 là nhân vật đã có trong game. 34–48 là nhân vật mới: đã có idle, **chưa có dữ liệu trong game**.
- id dùng chung cho ảnh và dữ liệu của người mới: `xebec`, `roger`, `yamato`, `bullet`, `gaban`, `luffy_gear5`, `sanji`, `shiki`, `beckman`, `nami`, `robin`, `uta`, `perona`, `katakuri`, `kid`.

## 1. Chỉ số quy chuẩn

Chỉ số = khuôn vai trò (mốc SP) × hệ số bậc. Suy từ trung bình 33 nhân vật hiện có, lưu ở `scripts/data/standard_stats.gd` (chỉ công cụ đo dùng).

| Hệ số bậc | HP | Công chính | DEF |
|---|---:|---:|---:|
| SSR | ×0,86 | ×0,86 | ×0,88 |
| SP | ×1 | ×1 | ×1 |
| UR | ×1,18 | ×1,15 | ×1,2 |

| Khuôn vai trò (SP) | HP | Công chính | DEF | SPD | Chí mạng | ST chí mạng | Chính xác | Né | Kháng |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| Tiên phong | 13800 | 1120 | 700 | 92 | 7% | 130% | 8% | 2% | 16% |
| Đấu sĩ | 11200 | 1380 | 560 | 100 | 13% | 150% | 10% | 4% | 13% |
| Sát thủ | 10000 | 1490 | 460 | 110 | 17% | 150% | 12% | 6% | 11% |
| Pháp sư | 10200 | 1520 | 470 | 102 | 14% | 150% | 10% | 5% | 12% |
| Khống chế | 10200 | 1460 | 470 | 104 | 12% | 145% | 13% | 6% | 11% |
| Hỗ trợ | 11000 | 1400 | 500 | 106 | 6% | 130% | 10% | 6% | 14% |
| Hồi phục | 11000 | 1360 | 470 | 102 | 5% | 130% | 8% | 5% | 17% |

SPD và chỉ số phụ chỉ phụ thuộc vai trò, không tăng theo bậc. Hệ số kỹ năng theo bậc của engine vẫn áp sau (UR ×1,22, SP ×1,08, SSR ×1).

UR có thêm biến thể **Tier 1** và **Tier 2** (trường `tier_variant` trong `.tres`). Hiện đây chỉ là nhãn: cả hai dùng chung hệ số UR ở trên và hệ số kỹ năng ×1,22. Nhân vật mới đã chốt (15/12/2026): `sanji`, `uta` là Tier 1; `gaban`, `shiki` là Tier 2. Gaban, Sanji trước là SP và Uta trước là SSR; bộ kỹ năng chưa đổi, chỉ số tự tăng theo bậc UR.

## 2. Thang mức

Mô tả chỉ ghi chữ; số quy đổi nằm ở đây. Khi test chỉ dời **mức**, không chế số lẻ.

### 2.1 Sát thương (% Công chính, mỗi mục tiêu, trước hệ số bậc)

| Ô kỹ năng | Đơn | Hai mục tiêu / cột | Một hàng | Toàn bộ địch |
|---|---:|---:|---:|---:|
| Đánh thường | 90 | – | – | – |
| S1 (hồi 2) | 120 | 110 | 110 | 100 |
| S2 (hồi 3) | 170 | 150 | 140 | 130 |
| Tuyệt kỹ (100 nộ) | 340 | 250 | 240 | 210 |

- Số trên là mức **vừa**. Mức **nhẹ** = ×0,75. Không có mức mạnh cho đòn đơn: trần của engine (S1 150%, S2 210%, Tuyệt kỹ 420% sau hệ số bậc) đã gần chạm với UR.
- Đòn nhiều hit: **chia** tổng trên cho số hit. Mục tiêu phụ nhận khoảng 1/3 mục tiêu chính.
- Kỹ năng vừa đánh vừa hỗ trợ thì mỗi phần tụt một mức.
- Engine tự nhân ×0,62 (hoặc ×0,48 nếu kèm hiệu ứng xấu) cho đòn toàn bộ địch từ 5 mục tiêu.

### 2.2 Hiệu ứng

| Loại | Nhẹ | Vừa | Mạnh |
|---|---|---|---|
| Tỉ lệ gây hiệu ứng | 30% | 60% | 85% |
| Tỉ lệ khống chế cứng, đơn | 20% | 40% | 65% |
| Tỉ lệ khống chế cứng, nhiều mục tiêu | 15% | 25% | 35% |
| Tăng/giảm chỉ số (ATK, MAG, DEF, SPD) | 8% | 15% | 20% |
| Chí mạng, Chính xác, Né, Kháng (điểm %) | 8 | 12 | 20 |
| Sát thương chí mạng (điểm %) | 10 | 20 | 30 |
| Bỏ qua DEF | 15% | 25% | 40% |
| Tăng sát thương có điều kiện | 10% | 20% | 30% |
| Giảm sát thương nhận thường trực | 10% | 15% | – |
| Giảm sát thương trực tiếp gây ra (Nhiễu Loạn Áp Lực, Negative) | 10% | 15% | 20% |
| Đỡ một hành động | 20% | 30% | 50% |
| Mỗi tầng cộng dồn | 3% | 5% | 8% |
| Nộ nhận hoặc truyền | 10 | 20 | 35 |
| Lá Chắn theo HP tối đa bản thân | 8% | 12% | 15% |
| Lá Chắn theo MAG | 60% | 100% | 130% |
| Hồi máu đơn (% MAG) | 50% | 110% | 200% |
| Hồi máu toàn đội (% MAG) | 35% | 80% | 200% |
| Hồi phục theo thời gian, toàn đội (% MAG mỗi lượt) | 20% | 35% | 55% |
| Giảm hồi phục nhận vào | 20% | 30% | 40% |
| Giảm hiệu quả Lá Chắn nhận vào | 15% | 25% | 35% |
| Sát thương thêm riêng lên Lá Chắn | 20% | 35% | 50% |

Khống chế cứng và giảm Chính xác kéo dài 1 lượt; hiệu ứng khác 2 lượt. Sát thương theo thời gian dùng số có sẵn của engine: Burn 4% HP (trần 60% Công), Magma 5% (trần 70%), Bleed 30% Công, Poison 4% HP mỗi tầng (trần 60%), Shock 25% MAG.

### 2.3 Nhãn dùng trong mô tả

`[Đơn]` `[Hàng]` `[Cột]` `[Toàn địch]` `[Bản thân]` `[Đồng đội yếu nhất]` `[Toàn đội]` `[Xuyên hàng]` `[Tài nguyên]` `[Kết liễu]` `[Chống chí tử]` `[Gánh đòn]` `[Khống chế cứng]` `[DoT]` `[Nộ]` `[Thanh tẩy]`

## 3. Khung cơ chế từng nhân vật

### 3.0 Quy ước chung

- **Không phí lượt:** AI dùng Tuyệt kỹ > S2 > S1 ngay khi sẵn sàng. Kỹ năng không có đối tượng hợp lệ (không ai có hiệu ứng xấu, cả đội đầy nộ, không ai mất máu…) thì bị bỏ qua và **không** vào hồi chiêu.
- **Đồng đội yếu nhất** = tỉ lệ HP thấp nhất; bằng nhau thì ô nhỏ hơn.
- **Phá hòa khi chọn "cao nhất / thấp nhất"** = tỉ lệ HP thấp hơn, rồi ô nhỏ hơn (engine đang làm vậy).
- **"Nâng từ mức A lên mức B"** luôn là thay thế, không cộng A với B.
- **Kỹ năng không gây sát thương trực tiếp** không tính là hành động tấn công: không kích hoạt phản đòn, không tiêu hao lớp phòng thủ, không cấp nộ do bị đánh.
- **(MỚI)** = engine chưa có, phải viết thêm cơ chế.
- **(LỆCH: …)** = số cũ đã chốt nằm ngoài thang mục 2. Khi test lần đầu **giữ nguyên số cũ**, vì đó là bản sắc đã duyệt; chỉ dời khi T2 hoặc T5 cho thấy cần. Số sát thương LỆCH là số **trước** hệ số bậc; engine nhân hệ số bậc rồi mới chặn trần (S1 150%, S2 210%, Tuyệt kỹ 420%), nên S2 200% của Whitebeard ra 210%. **Garp và Oden được engine miễn trần này**: S2 220% của Garp ra khoảng 268%.
- **Thời hạn "N lượt"** tính theo lượt của người đang mang hiệu ứng; với địch là lượt của mục tiêu.
- **Lá Chắn và hồi máu theo MAG** dùng MAG của người thi triển, chốt lúc thi triển hoặc lúc cấp trạng thái.
- **Chọn hàng hoặc cột "đông nhất"** mà bằng nhau: tổng tỉ lệ HP thấp hơn, rồi hàng trước hoặc cột có số nhỏ hơn.
- **Kỹ năng không gây sát thương** chọn địch thì bỏ qua che chắn.
- **"Lần đầu xuống dưới X% HP"** xét ngay sau từng lần mất HP, kể cả giữa các hit (engine đang làm vậy cho Kaido và Sengoku).
- **"Giảm sát thương của một hành động"** và **"nhận thay sát thương"** dùng dòng *Đỡ một hành động*, không dùng dòng giảm sát thương thường trực.
- **"Mỗi tầng"** dùng dòng *Mỗi tầng cộng dồn*, trừ khi ghi khác.
- **Aura và nội tại cố định** cộng với buff tạm thời cùng chỉ số (viết bằng `stat_bonus`/`taken_bonus`); chỉ các buff tạm thời với nhau mới lấy mức cao nhất.
- **Bị khống chế cứng** không làm tắt nội tại thụ động, trừ khi ghi rõ.
- "Kết hợp" và "Yếu trước" là giả thuyết, được kiểm ở T3 và T4.

### 01. Kaido — UR — Tiên phong

Bản sắc: Tiên phong càng chịu đòn càng cứng cáp, thu hút sát thương bằng Lá Chắn Khiêu khích và phản công khi khiên bị phá. | Tài nguyên: Túy Long trên bản thân, tối đa 4 tầng. | Kết hợp: Marco, Jinbei. | Yếu trước: Garp, Blackbeard.

- **Đánh thường [Đơn] — Kanabo Smash:** Gây sát thương mức vừa, cộng sát thương theo HP tối đa bản thân (LỆCH: 2% HP tối đa). Giảm ATK và MAG mục tiêu mức nhẹ trong 1 lượt. Không Xuyên hàng.
- **Nội tại [Bản thân] [Tài nguyên] [Thanh tẩy] — Indestructible Dragon Scales:** Giảm sát thương nhận vào mức nhẹ, tăng Kháng mức mạnh (LỆCH: 30 điểm %). Mỗi hành động trực tiếp đánh trúng Kaido cấp 1 Túy Long, mỗi tầng tăng ATK, DEF và giảm sát thương nhận vào mức nhẹ theo thang cộng dồn. Lần đầu xuống dưới 30% HP và còn sống, hồi HP theo HP tối đa (LỆCH: 22% HP tối đa), xóa toàn bộ debuff có thể thanh tẩy và nhận nộ mức mạnh. (Giới hạn: 1 tầng/hành động, tối đa 4 tầng vĩnh viễn, hồi phục khẩn cấp 1 lần/trận).
- **S1 [Đơn] [DoT] — Bolo Breath:** Gây sát thương mức vừa (LỆCH: 140% ATK, vượt mốc hệ số UR trước khi chặn trần), tỷ lệ mạnh gây Burn trong 2 lượt (LỆCH: tỷ lệ cơ bản 100%). Không Xuyên hàng.
- **S2 [Bản thân] — Dragon Scales:** Tạo Lá Chắn theo HP tối đa mức mạnh trong 2 lượt bản thân, ưu tiên hấp thụ trước khiên khác. Khiêu khích toàn địch với tỷ lệ mạnh (LỆCH: tỷ lệ cơ bản 100%) cho đến khi khiên này mất. Nếu khiên bị đòn đánh phá vỡ, phản công người phá khiên bằng Kanabo Smash, tối đa 1 lần/thi triển.
- **Tuyệt kỹ [Toàn địch] [DoT] [Bản thân] — Flame Dragon Torch:** Gây sát thương mức nhẹ (LỆCH: 125% ATK), cộng sát thương theo HP tối đa (LỆCH: 2% HP tối đa/mục tiêu), tỷ lệ vừa gây Burn trong 2 lượt. Tạo Lá Chắn theo HP tối đa mức mạnh trong 2 lượt, không Khiêu khích hoặc phản công.
- **Ca cần test:** Combo nhiều hit bị khiên hấp thụ → chỉ nhận 1 Túy Long; đòn Xuyên hàng gặp Khiêu khích → vẫn đánh Kaido; khiên S2 bị phá nhưng khiên Ultimate còn → Khiêu khích kết thúc và phản công một lần; Kaido nhận đòn chí tử → nội tại hồi phục không cứu sống.

### 02. Sengoku — UR — Tiên phong

Bản sắc: Tiên phong chỉ huy, bảo vệ hàng sau bằng cách nhận thay sát thương và củng cố phòng thủ toàn đội. | Tài nguyên: Fleet Command trên toàn đội, không cộng tầng; quyền hóa Đại Phật trên bản thân, 1 lần/trận. | Kết hợp: Mihawk, Kizaru. | Yếu trước: Garp, Oden.

- **Đánh thường [Đơn] — Palm Thrust:** Gây sát thương nhẹ, cộng sát thương theo HP tối đa bản thân (LỆCH: 2% HP tối đa). Giảm Chính xác mức vừa trong 1 lượt. Không Xuyên hàng.
- **Nội tại [Toàn đội] [Gánh đòn] [Bản thân] — Golden Buddha Form:** Giảm sát thương nhận mức vừa; Fleet Command tăng DEF mức nhẹ và Kháng mức vừa cho toàn đội khi Sengoku còn sống. Nhận thay sát thương trực tiếp mức vừa của đồng đội hàng sau, tính theo cả hành động; AoE chỉ bảo vệ người bị trúng có tỷ lệ HP thấp nhất. Lần đầu xuống dưới 35% HP và còn sống, tạo Lá Chắn khẩn cấp (LỆCH: 25% HP tối đa) trong 2 lượt và xóa toàn bộ debuff có thể thanh tẩy. (Giới hạn: Hộ vệ 2 lần/hiệp, cứu nguy 1 lần/trận).
- **S1 [Hàng] [Bản thân] — Golden Guard:** Tạo Lá Chắn theo HP tối đa Sengoku mức vừa cho hàng trước đồng minh trong 2 lượt người nhận, kể cả bản thân nếu ở hàng trước. Tăng DEF bản thân mức vừa trong 1 lượt.
- **S2 [Hàng] — Buddha's Judgment:** Gây sát thương nhẹ lên hàng trước địch, cộng sát thương theo HP tối đa bản thân (LỆCH: 2% HP tối đa/mục tiêu). Tỷ lệ vừa gây Câm lặng trong 1 lượt. Nếu hàng trước trống, đánh hàng còn lại.
- **Tuyệt kỹ [Toàn địch] [Khống chế cứng] [Bản thân] — Infinite Shockwave:** Gây sát thương nhẹ (LỆCH: 130% ATK), cộng sát thương theo HP tối đa (LỆCH: 2% HP tối đa/mục tiêu), tỷ lệ khống chế nhiều mục tiêu mức mạnh gây Choáng trong 1 lượt. Hồi HP cho bản thân (LỆCH: 10% HP tối đa).
- **Ca cần test:** AoE đánh nhiều đồng đội hàng sau → chỉ hộ vệ một người; sát thương nhận thay → không tính DEF Sengoku lần nữa nhưng khiên vẫn hấp thụ; đòn đã bị Jozu Chặn → không tiếp tục Hộ vệ; Sengoku gục → Fleet Command biến mất.

### 03. Jozu — SSR — Tiên phong

Bản sắc: Tiên phong chống sát thương vật lý, chủ động nhận trọn đòn đơn mục tiêu thay đồng đội và tích giáp kim cương. | Tài nguyên: Giáp Kim Cương trên bản thân, tối đa 4 tầng; Diamond Protection, tối đa 2 lần Chặn đòn/thi triển. | Kết hợp: Mihawk, Marco. | Yếu trước: Akainu, Magellan.

- **Đánh thường [Đơn] [Bản thân] — Diamond Punch:** Gây sát thương nhẹ, cộng sát thương theo DEF bản thân (LỆCH: 20% DEF), tăng DEF bản thân mức vừa trong 1 lượt.
- **Nội tại [Bản thân] [Tài nguyên] — Brilliant Punk Wall:** Tăng DEF mức mạnh. Sau mỗi hành động trực tiếp gây sát thương lên Jozu, nhận 1 Giáp Kim Cương. Mỗi tầng tăng DEF mức nhẹ, giảm sát thương vật lý mức nhẹ và phản sát thương vật lý mức vừa theo thang cộng dồn. Phản sát thương tính theo tầng trước hành động, không Crit và có giới hạn (LỆCH: tối đa 80% DEF hiện tại/hành động). (Giới hạn: 4 tầng vĩnh viễn, không thể xóa, 1 tầng/hành động).
- **S1 [Đơn] — Brilliant Punk:** Chọn địch có Công chính cao nhất, gây sát thương mức vừa cộng sát thương theo DEF bản thân (LỆCH: 25% DEF), tỷ lệ mạnh Khiêu khích trong 1 lượt. Bỏ qua che chắn khi chọn mục tiêu nhưng vẫn chịu giảm sát thương hàng sau; không phải Xuyên hàng hoàn chỉnh.
- **S2 [Gánh đòn] [Bản thân] [Đồng đội yếu nhất] — Diamond Bastion:** Tạo Lá Chắn theo HP tối đa Jozu mức vừa cho bản thân và một đồng đội yếu nhất trong 2 lượt người nhận. Nhận Diamond Protection trong 2 lượt bản thân, Chặn toàn bộ hành động đơn mục tiêu nhắm vào đồng đội, nhận cả sát thương lẫn debuff thay họ. Tối đa 1 lần/hiệp và 2 lần/thi triển.
- **Tuyệt kỹ [Toàn địch] — Glacier Toss:** Gây sát thương nhẹ (LỆCH: 130% ATK), cộng sát thương theo DEF bản thân (LỆCH: 25% DEF/mục tiêu). Tỷ lệ mạnh giảm ATK và Crit Rate mức vừa trong 2 lượt (LỆCH: tỷ lệ cơ bản 100%). Không giảm MAG.
- **Ca cần test:** Jozu bị Choáng → không Chặn đòn, bị Câm lặng → vẫn Chặn; combo bị Chặn khiến Jozu chết giữa chừng → các hit còn lại không chuyển về đồng đội; sát thương MAG → tích Giáp Kim Cương nhưng không phản sát thương vật lý; phản sát thương vượt giới hạn → cắt đúng giới hạn, không tạo chuỗi phản công.

### 04. Jinbei — SSR — Tiên phong

Bản sắc: Tiên phong hóa giải sát thương trực tiếp, cứu nguy đồng đội trọng thương mà không cần nhận sát thương thay. | Tài nguyên: Không. | Kết hợp: Whitebeard, Zoro. | Yếu trước: Magellan, Blackbeard.

- **Đánh thường [Đơn] [Bản thân] — Five Thousand Tile True Punch:** Gây sát thương nhẹ, tạo Lá Chắn theo HP tối đa bản thân mức nhẹ trong 1 lượt (LỆCH: khiên cũ bằng 5% HP tối đa).
- **Nội tại [Bản thân] [Gánh đòn] — Helmsman's Resolve:** Giảm sát thương nhận vào mức vừa. Khi đồng đội khác đã dưới 40% HP trước hành động tấn công của địch, hóa giải sát thương trực tiếp mức vừa cho người đó trong cả hành động, trước Lá Chắn, không chuyển sát thương sang Jinbei. Sau đó Jinbei tự hồi HP (LỆCH: 4% HP tối đa). (Giới hạn: 1 lần/hiệp, ưu tiên đồng đội đủ điều kiện có tỷ lệ HP thấp nhất, vẫn hoạt động khi bị khống chế).
- **S1 [Đơn] [Bản thân] — Vagabond Drill:** Gây sát thương mức vừa, tỷ lệ mạnh áp dụng Nhiễu Loạn Áp Lực, giảm sát thương trực tiếp gây ra của mục tiêu mức vừa trong 2 lượt (LỆCH: tỷ lệ cơ bản 100%). Tăng DEF bản thân mức vừa trong 2 lượt.
- **S2 [Toàn đội] [Thanh tẩy] — Shark Brick Fist:** Tạo Lá Chắn theo HP tối đa Jinbei mức nhẹ cho toàn đội trong 2 lượt, riêng đồng đội khác yếu nhất nhận Lá Chắn mức vừa thay thế. Jinbei tự xóa 1 debuff.
- **Tuyệt kỹ [Toàn địch] [Toàn đội] — Ocean Current Shoulder Throw:** Gây sát thương nhẹ bằng 3 đợt sóng tăng dần sức mạnh, mỗi đợt xét né và Crit riêng (LỆCH: phân bổ ATK cũ 30%/40%/50%, cộng 0,5%/0,5%/1% HP tối đa). Sau đợt cuối, toàn đội nhận Thủy Triều Hộ Thể, giảm sát thương trực tiếp nhận vào mức nhẹ trong 2 lượt.
- **Ca cần test:** Đồng đội trên ngưỡng 40% HP bị một combo kéo xuống thấp → không kích hoạt Hải Lưu Bảo Hộ giữa combo; AoE đánh nhiều đồng đội trọng thương → chỉ bảo vệ một người; DoT và sát thương nhận thay → không kích hoạt; Thủy Triều Hộ Thể bị dispel → mất giảm sát thương ngay.

### 05. Kuma — SSR — Tiên phong

Bản sắc: Tiên phong tích trữ sát thương đã hóa giải và đau đớn đã tách khỏi đồng đội để giải phóng thành Ursus Shock. | Tài nguyên: Paw Pad trên bản thân, tối đa 3 lớp; Pain Bubble trên bản thân, giới hạn theo HP tối đa. | Kết hợp: Sengoku, Garp. | Yếu trước: Magellan, đội hình nhiều hành động tấn công riêng biệt.

- **Đánh thường [Đơn] — Pad Cannon:** Gây sát thương mức vừa, tỷ lệ mạnh giảm Chính xác mức vừa trong 1 lượt (LỆCH: tỷ lệ cơ bản 100%).
- **Nội tại [Bản thân] [Tài nguyên] — Paw-Paw Repulsion:** Bắt đầu với 1 Paw Pad, nhận thêm 1 lớp sau mỗi 2 lượt bản thân. Mỗi lớp hóa giải sát thương mức mạnh của một hành động trực tiếp nhắm vào Kuma, sau DEF và giảm sát thương nhưng trước Lá Chắn. Toàn bộ sát thương đã hóa giải được đưa vào Pain Bubble (LỆCH: dung lượng tối đa 30% HP tối đa Kuma). (Giới hạn: 3 Paw Pad, 1 lớp/hành động, không thể xóa buff, mất tài nguyên khi chết).
- **S1 [Hàng] [Bản thân] — Tsuppari Pad Cannon:** Gây sát thương mức vừa lên hàng trước địch, tỷ lệ mạnh giảm SPD mức vừa trong 2 lượt (LỆCH: tỷ lệ cơ bản 100%). Tạo Lá Chắn theo HP tối đa bản thân mức nhẹ trong 1 lượt. Nếu hàng trước trống, đánh hàng còn lại.
- **S2 [Đồng đội yếu nhất] [Thanh tẩy] [Tài nguyên] — Pain Extraction:** Chọn đồng đội khác yếu nhất, nếu không còn ai thì chọn bản thân. Xóa tối đa 2 debuff, ưu tiên khống chế, giảm hồi phục, DoT rồi giảm chỉ số. Hồi HP theo HP tối đa Kuma và chuyển hiệu quả cứu chữa vào Pain Bubble (LỆCH: hồi 10% HP tối đa Kuma; lưu 50% HP thực tế hồi được và 2% HP tối đa Kuma/debuff được xóa).
- **Tuyệt kỹ [Toàn địch] [Tài nguyên] [Nộ] — Ursus Shock:** Gây sát thương nhẹ (LỆCH: 125% ATK), cộng toàn bộ Pain Bubble chia đều theo số địch sống lúc bắt đầu thi triển. Phần cộng thêm không Crit nhưng chịu DEF và giảm sát thương. Mỗi mục tiêu trúng đòn bị giảm nộ mức vừa sau khi nhận nộ do bị đánh, tỷ lệ mạnh (LỆCH: tỷ lệ cơ bản 100%). Tiêu hao Pain Bubble, giữ nguyên Paw Pad.
- **Ca cần test:** Combo nhiều hit → chỉ tiêu hao 1 Paw Pad; Pain Bubble đầy → vẫn giảm sát thương, phần tích vượt giới hạn bị mất; Ultimate có mục tiêu né → mất phần Pain Bubble đã phân bổ cho mục tiêu đó; Pain Extraction hồi tràn HP → chỉ tích từ lượng HP thực tế hồi được và debuff thực sự được xóa.

### 06. Whitebeard — UR — Đấu sĩ

Bản sắc: Đấu sĩ chấn động càng mạnh khi trọng thương, có khả năng chống chí tử và lật ngược thế trận bằng Seaquake. | Tài nguyên: Ý Chí Bất Khuất trên bản thân, tối đa 2 tầng. | Kết hợp: Jozu, Jinbei. | Yếu trước: Akainu, Garp.

- **Đánh thường [Đơn] — Murakumogiri Slash:** Gây sát thương mức vừa lên mục tiêu chính, lan sát thương phụ theo quy tắc thang mức sang tối đa 2 địch liền kề cùng hàng. Không lan qua ô trống hoặc hàng sau.
- **Nội tại [Tài nguyên] [Chống chí tử] — Strongest Man in the World:** Tăng HP tối đa mức nhẹ và DEF mức vừa. Lần đầu chạm mỗi ngưỡng 70% và 35% HP, nhận 1 tầng Ý Chí Bất Khuất, tăng ATK theo tầng (LỆCH: 10% ATK/tầng) và phản kích toàn địch bằng Chấn Động (LỆCH: 35% ATK/mục tiêu, chưa có thang phản kích AoE). Lần đầu nhận sát thương chí tử, giữ 1 HP, tạo Lá Chắn theo HP tối đa mức mạnh trong 1 lượt và nhận nộ mức vừa. (Giới hạn: 2 tầng vĩnh viễn, 1 phản kích/hành động, chống chí tử 1 lần/trận).
- **S1 [Toàn địch] [Khống chế cứng] — Gekishin:** Gây sát thương mức vừa (LỆCH: 120% ATK), bỏ qua DEF mức vừa, tỷ lệ khống chế nhiều mục tiêu mức vừa gây Choáng trong 1 lượt.
- **S2 [Đơn] — Kabutowari:** Chọn địch hợp lệ có Lá Chắn lớn nhất, nếu không có khiên thì chọn DEF cao nhất. Gây sát thương mức vừa (LỆCH: 200% ATK, vượt mốc hệ số UR trước khi chặn trần), tăng sát thương tác động riêng lên Lá Chắn mức mạnh. Giảm DEF mức mạnh trong 2 lượt.
- **Tuyệt kỹ [Toàn địch] — Seaquake:** Gây sát thương cơ bản mức nhẹ. Cứ mỗi 3% HP tối đa đã mất, tăng sát thương gây ra mức nhẹ của dòng *Tăng sát thương có điều kiện* (10% mỗi bước, đúng số engine đang dùng), cộng tuyến tính ngoài trần hệ số kỹ năng, không giới hạn nhân tạo. Khi dưới 35% HP, bỏ qua DEF mức vừa. Chốt HP và ATK khi bắt đầu thi triển.
- **Ca cần test:** Một hành động vượt cả hai mốc HP → nhận 2 tầng nhưng chỉ phản kích một lần; chống chí tử kích hoạt ở hit đầu → hit sau vẫn có thể giết; S2 phá khiên → phần sát thương tăng thêm không chuyển sang HP; hồi máu sau khi bắt đầu Ultimate → không thay đổi sát thương đã chốt.

### 07. Garp — UR — Đấu sĩ

Bản sắc: Đấu sĩ phá phòng tuyến, càng phá được nhiều Lá Chắn và hạ gục đối phương càng phát huy sức mạnh Haki. | Tài nguyên: Haki Anh Hùng trên bản thân, tối đa 3 tầng. | Kết hợp: Mihawk, Whitebeard. | Yếu trước: Kuma, đội hình ít Lá Chắn.

- **Đánh thường [Đơn] — Iron Fist Smash:** Gây sát thương mức vừa, giảm DEF mục tiêu mức vừa trong 2 lượt sau hit.
- **Nội tại [Bản thân] [Tài nguyên] [Nộ] — Fist of Love & Iron:** Giảm sát thương trực tiếp nhận vào mức nhẹ, bỏ qua DEF mức vừa và tăng sát thương riêng lên Lá Chắn mức vừa. Mỗi hành động trực tiếp phá khiên hoặc hạ địch cấp 1 Haki Anh Hùng, tăng Crit Damage mức nhẹ (LỆCH: 12 điểm %/tầng) và nhận nộ mức vừa (LỆCH: 15 nộ/tầng). Đủ 3 tầng cường hóa Galaxy Impact, không tiêu hao tầng. (Giới hạn: 1 tầng/hành động, tối đa 3 tầng vĩnh viễn, đầy tầng không nhận thêm nộ).
- **S1 [Hàng] — Meteor Fist Shower:** Gây sát thương mức vừa lên hàng trước, chia đều 3 hit. Sau hit cuối, xóa 1 buff có thể xóa trên mỗi địch còn sống đã trúng ít nhất một hit, ưu tiên buff phòng thủ. Nếu hàng trước trống, đánh hàng còn lại.
- **S2 [Đơn] [Khống chế cứng] — Blue Hole:** Chọn địch hợp lệ có Lá Chắn lớn nhất, dự phòng DEF cao nhất. Gây sát thương mức vừa (LỆCH: 220% ATK, vượt mốc hệ số UR trước khi chặn trần), tỷ lệ khống chế đơn mức mạnh gây Choáng trong 1 lượt. Áp dụng Phá Thế trong 2 lượt, tăng sát thương trực tiếp mục tiêu nhận vào mức vừa (LỆCH: 15%).
- **Tuyệt kỹ [Toàn địch] — Galaxy Impact:** Chọn mục tiêu chính có Lá Chắn lớn nhất, dự phòng DEF cao nhất trong phạm vi hợp lệ. Gây sát thương chính mức nhẹ, bỏ qua DEF mức mạnh và chắc chắn Crit nếu trúng. Mục tiêu phụ nhận sát thương theo quy tắc thang mức, xuyên DEF từ nội tại. Đủ 3 Haki trước khi thi triển, tăng toàn bộ hệ số sát thương Ultimate (LỆCH: 25%, cơ chế cũ nhân hệ số kỹ năng chứ không phải kênh tăng sát thương ngoài trần).
- **Ca cần test:** Một đòn vừa phá khiên vừa hạ địch → chỉ nhận 1 Haki; S1 phá nhiều khiên → chỉ tích 1 tầng; đạt tầng thứ ba từ chính Ultimate → lần Ultimate đó chưa được cường hóa; dispel làm mất khiên nhưng không gây sát thương phá khiên → không tích Haki.

### 08. Oden — UR — Đấu sĩ

Bản sắc: Kiếm sĩ cuồng chiến chủ động đánh đổi sinh lực để tích sức mạnh, khai thác Bleed và tự hồi phục thông qua sát thương gây ra. | Tài nguyên: Kiên Cường trên bản thân, tối đa 5 tầng. | Kết hợp: Zoro, Marco. | Yếu trước: Akainu, Law.

- **Đánh thường [Đơn] [Bản thân] — Ame no Habakiri:** Gây sát thương mức vừa, hút máu từ lượng HP thực tế bào mòn, không tính Lá Chắn hoặc sát thương vượt HP còn lại (LỆCH: hút máu 20%, tối đa 3% HP tối đa bản thân).
- **Nội tại [Bản thân] [Tài nguyên] — Boiled Resolve:** Tăng ATK mức nhẹ đầu trận. Mỗi hành động trực tiếp của địch gây mất HP mà Oden sống sót, hoặc mỗi lần thực sự trả HP cho Enma, cấp 1 Kiên Cường. Mỗi tầng tăng ATK mức nhẹ theo thang cộng dồn và Crit Damage (LỆCH: 2 điểm % Crit Damage/tầng). (Giới hạn: 1 tầng/hành động, tối đa 5 tầng vĩnh viễn).
- **S1 [Đơn] [DoT] — Enma Slash:** Tiêu hao HP bản thân một lần trước khi tấn công (LỆCH: 4% HP tối đa), luôn giữ ít nhất 1 HP. Gây sát thương mức vừa chia đều 2 hit (LỆCH: tổng hệ số cũ 180% ATK, mỗi hit 90%). Hit cuối có tỷ lệ vừa gây Bleed trong 2 lượt.
- **S2 [Cột] — Nitoryu: Heaven and Hell:** Gây sát thương mức vừa lên một địch hàng trước, lan sát thương phụ sang đúng địch đứng phía sau cùng cột (LỆCH: sát thương phụ cũ 80% ATK). Mỗi mục tiêu đang Bleed nhận thêm sát thương mức vừa; mục tiêu trúng đòn giảm DEF mức nhẹ trong 2 lượt. Không Xuyên hàng hoàn chỉnh, đòn phụ vẫn chịu giảm sát thương hàng sau.
- **Tuyệt kỹ [Toàn địch] [Bản thân] — Togen Totsuka:** Chọn địch hợp lệ có tỷ lệ HP thấp nhất, gây sát thương chính mức nhẹ, các địch còn lại nhận sát thương phụ (LỆCH: 110% ATK/mục tiêu phụ). Nhát chính bỏ qua DEF mức vừa nếu địch đang Bleed và gây Vết Sẹo trong 3 lượt, giảm DEF mức mạnh và giảm hồi phục nhận vào mức vừa. Sau khi hoàn thành, hút máu từ tổng HP thực tế đã bào mòn (LỆCH: hút máu 15%, tối đa 12% HP tối đa bản thân).
- **Ca cần test:** Oden còn 1 HP dùng S1 → không mất thêm HP, không tích tầng từ chi phí; hit đầu giết địch → không chuyển hit cuối hoặc gây Bleed; ô ngay sau mục tiêu S2 trống → không tự tìm địch khác; Ultimate đánh khiên nhưng không làm mất HP → không hút máu từ phần sát thương đó.

### 09. Zoro — SP — Đấu sĩ

Bản sắc: Kiếm sĩ combo, tích Kiếm Ý bằng nhiều nhát chém rồi tiêu hao toàn bộ để kết liễu và truy kích bằng Ashura. | Tài nguyên: Kiếm Ý trên bản thân, tối đa 6 tầng. | Kết hợp: Dragon, Garp. | Yếu trước: Jozu, Kuma.

- **Đánh thường [Đơn] — Oni Giri:** Gây sát thương mức vừa bằng 1 hit. Tích 1 Kiếm Ý nếu gây sát thương lên HP hoặc Lá Chắn.
- **Nội tại [Tài nguyên] [Chống chí tử] [Thanh tẩy] [Nộ] — Unbreakable Will:** Bắt đầu với 1 Kiếm Ý. Mỗi hit hợp lệ từ đánh thường, S1 và S2 gây sát thương lên HP hoặc Lá Chắn cấp 1 tầng. Lần đầu nhận sát thương chí tử, giữ 1 HP, xóa toàn bộ debuff có thể thanh tẩy và nhận nộ mức mạnh. (Giới hạn: 6 tầng, tích tối đa 3 tầng/hành động, chống chí tử 1 lần/trận).
- **S1 [Đơn] [DoT] — Tatsu Maki:** Gây sát thương mức vừa chia đều 3 hit trên cùng mục tiêu (LỆCH: tổng hệ số cũ 180% ATK, mỗi hit 60%). Hit cuối có tỷ lệ nhẹ gây Bleed trong 2 lượt. Không chuyển mục tiêu giữa chuỗi.
- **S2 [Hàng] — Shishi Sonson:** Gây sát thương nhẹ lên hàng trước địch, bỏ qua DEF mức vừa, tăng riêng Crit Rate và Crit Damage của kỹ năng mức mạnh. Nếu hàng trước trống, đánh hàng còn lại.
- **Tuyệt kỹ [Đơn] [Tài nguyên] [Kết liễu] — Kyutoryu: Ashura:** Chọn địch hợp lệ có HP hiện tại thấp nhất, gây sát thương mức vừa bằng 6 hit, nhát cuối mạnh hơn và chắc chắn Crit nếu trúng, cộng Crit Damage mức mạnh (LỆCH: phân bổ cũ 5 hit × 45% ATK, hit cuối 85% ATK). Tiêu hao toàn bộ Kiếm Ý đầu lần thi triển, mỗi tầng tăng sát thương gây ra theo thang cộng dồn mức vừa. Nếu hạ địch, hủy các hit còn thừa và truy kích địch thấp HP nhất bằng chuỗi 6 hit mới (LỆCH: 30% sát thương chuỗi chính), tối đa 1 lần; không tốn thêm nộ hoặc Kiếm Ý.
- **Ca cần test:** Hit bị né → không tích Kiếm Ý; chống chí tử đã dùng rồi được hồi sinh → không tái tạo quyền chống chí tử; chuỗi Ashura chính hạ địch ở hit thứ ba → hủy hit thừa, thực hiện chuỗi truy kích mới; hai chuỗi Ashura → action ID riêng nhưng chỉ một lượt, truy kích dùng snapshot Kiếm Ý cũ và không tích thêm tầng.

### 10. Shanks — UR — Sát thủ

Bản sắc: Sát thủ áp chế tinh thần bằng Haki Bá Vương, gia tăng sát thương lên mục tiêu chịu Uy Áp và gây chấn động dây chuyền khi kết liễu. | Tài nguyên: Uy Áp trên địch, tối đa 1 trạng thái từ cùng Shanks. | Kết hợp: Whitebeard, Garp. | Yếu trước: Kaido, Shirahoshi.

- **Đánh thường [Đơn] [Bản thân] — Gryphon Slash:** Gây sát thương mức vừa lên địch hợp lệ có HP hiện tại thấp nhất, tăng Crit Rate bản thân mức vừa trong 1 lượt. Không Xuyên hàng.
- **Nội tại [Toàn địch] — Conqueror's Dominance:** Đầu trận, tỷ lệ mạnh áp dụng Uy Áp lên toàn địch, giảm ATK và MAG mức nhẹ trong 2 lượt. Tăng sát thương trực tiếp Shanks gây ra lên mục tiêu đang chịu Uy Áp mức nhẹ, ngoài trần hệ số kỹ năng. (Giới hạn: Áp chế đầu trận 1 lần/trận, Uy Áp cùng nguồn làm mới thay vì cộng tầng).
- **S1 [Đơn] [Xuyên hàng] — Conqueror's Pressure:** Gây sát thương mức vừa lên địch có Công chính cao nhất, tỷ lệ mạnh áp dụng Uy Áp trong 2 lượt.
- **S2 [Cột] [Xuyên hàng] — Haki Flash:** Chọn cột có nhiều địch chịu Uy Áp nhất, gây sát thương mức vừa với hệ số bằng nhau lên từng mục tiêu trong cột. Bằng nhau thì chọn cột đông địch hơn, rồi cột nhỏ hơn.
- **Tuyệt kỹ [Đơn] [Xuyên hàng] [Kết liễu] — Divine Departure:** Gây sát thương mức vừa lên địch có HP hiện tại thấp nhất, bỏ qua DEF mức vừa. Nếu trực tiếp hạ địch, tạo sóng xung kích gây sát thương phụ lên toàn bộ địch còn lại. Sóng phụ không Xuyên hàng, không kích hoạt thêm sóng.
- **Ca cần test:** Shanks bị Khiêu khích → S1 đổi sang người Khiêu khích và vẫn áp dụng Uy Áp; S2 chọn giữa các cột bằng số Uy Áp → phá hòa đúng quy tắc; Uy Áp bị thanh tẩy → mất tăng sát thương ngay; mục tiêu chống chí tử thành công → không tạo sóng kết liễu.

### 11. Mihawk — UR — Sát thủ

Bản sắc: Kiếm sĩ quyết đấu chuyên khóa một đối thủ, tăng dần sát thương và xuyên phá phòng thủ mà không cần gây debuff. | Tài nguyên: Đối Thủ trên địch; Quyết Đấu trên bản thân, tối đa 3 tầng. | Kết hợp: Garp, Jozu. | Yếu trước: Kaido, Rayleigh.

- **Đánh thường [Đơn] [Xuyên hàng] — Kokuto Yoru:** Gây sát thương mức vừa lên Đối Thủ.
- **Nội tại [Tài nguyên] [Nộ] — Greatest Swordsman:** Đầu trận chọn địch có Công chính cao nhất làm Đối Thủ. Mỗi hành động trực tiếp đánh trúng Đối Thủ cấp 1 tầng Quyết Đấu, mỗi tầng tăng sát thương trực tiếp gây ra lên riêng Đối Thủ mức mạnh theo thang cộng dồn, ngoài trần hệ số. Khi trực tiếp hạ Đối Thủ, giữ lại tối đa 1 tầng và nhận nộ mức vừa. (Giới hạn: 3 tầng, tích 1 tầng/hành động, hồi nộ khi kết liễu 1 lần/hiệp).
- **S1 [Đơn] [Xuyên hàng] — Yoru Slash:** Gây sát thương mức vừa lên Đối Thủ, tăng sát thương tác động riêng lên Lá Chắn mức mạnh.
- **S2 [Đơn] [Xuyên hàng] — Duelist's Focus:** Gây sát thương mức vừa lên Đối Thủ, bỏ qua DEF mức mạnh.
- **Tuyệt kỹ [Đơn] [Xuyên hàng] — Hawk Eye's Judgement:** Gây sát thương mức vừa lên Đối Thủ, bỏ qua DEF mức mạnh, chắc chắn Crit nếu trúng.
- **Ca cần test:** Khiêu khích hoặc Chặn đòn đổi mục tiêu thực tế → không tích tầng và không hưởng Quyết Đấu; Mihawk trực tiếp hạ Đối Thủ → chọn Đối Thủ mới, giữ tối đa 1 tầng và nhận nộ; đồng đội hạ Đối Thủ → chọn lại và mất toàn bộ tầng; tầng mới tích sau hành động → không cường hóa ngược sát thương vừa gây ra.

### 12. Rayleigh — UR — Sát thủ

Bản sắc: Bậc thầy Haki Quan Sát chuyên đọc trước đòn tấn công, giảm sát thương combo và phản kích Sát thủ đối phương. | Tài nguyên: Haki Quan Sát trên bản thân, tối đa 2 tầng. | Kết hợp: Jinbei, Garp. | Yếu trước: Whitebeard, Aokiji.

- **Đánh thường [Đơn] — Sword of the Dark King:** Gây sát thương mức vừa lên địch hợp lệ có HP hiện tại thấp nhất. Không Xuyên hàng.
- **Nội tại [Bản thân] [Tài nguyên] — Dark King's Haki:** Đòn trực tiếp và phản công bỏ qua DEF mức nhẹ. Bắt đầu với 1 Haki Quan Sát. Tiêu hao 1 tầng để giảm sát thương mức mạnh của toàn bộ một hành động tấn công đơn mục tiêu nhắm vào bản thân, sau đó phản công người tấn công bằng sát thương nhẹ theo mốc đánh thường, có Xuyên hàng. (Giới hạn: 2 tầng, phòng thủ và phản công 1 lần/hiệp).
- **S1 [Đơn] [Xuyên hàng] [Tài nguyên] — Advanced Armament Haki:** Gây sát thương mức vừa lên địch có Công chính cao nhất, nhận 1 Haki Quan Sát nếu đánh trúng.
- **S2 [Đơn] [Xuyên hàng] [Khống chế cứng] — Conqueror's Haki:** Gây sát thương mức vừa lên địch có Công chính cao nhất, tỷ lệ khống chế đơn mức mạnh gây Choáng trong 1 lượt.
- **Tuyệt kỹ [Đơn] [Xuyên hàng] — Dark King: Haki Severance:** Gây sát thương mức vừa lên địch có HP hiện tại thấp nhất, bỏ qua DEF mức vừa (thay cho mức nhẹ của nội tại, không cộng dồn). Chắc chắn Crit nếu mục tiêu dưới 40% HP trước hit.
- **Ca cần test:** Ashura nhiều hit nhắm Rayleigh → tiêu hao 1 tầng để giảm sát thương cả chuỗi chính; Rayleigh bị khống chế cứng → không kích hoạt Quan Sát hoặc phản công; đòn né hoàn toàn → không mất tầng; AoE hoặc DoT → không kích hoạt Quan Sát.

### 13. Buggy — UR — Sát thủ

Bản sắc: Sát thủ né tránh, phân tách cơ thể để chống đòn vật lý và gây nhiễu Chính xác của đối phương. | Tài nguyên: Không; bộ đếm Tách Rời và phản công theo hiệp. | Kết hợp: Enel, Kizaru. | Yếu trước: Akainu, Magellan.

- **Đánh thường [Đơn] [Xuyên hàng] — Bara Bara Hands:** Gây sát thương mức vừa lên địch có HP hiện tại thấp nhất.
- **Nội tại [Bản thân] — Bara Bara Body:** Tăng Né tránh thường trực mức mạnh. Giảm sát thương mức nhẹ của hành động đơn mục tiêu trực tiếp sử dụng ATK đầu tiên gây sát thương lên Buggy mỗi hiệp. Khi né thành công đòn trực tiếp của địch, phản công người tấn công bằng sát thương mức vừa theo mốc đánh thường, có Xuyên hàng, không hồi nộ cho bản thân. (Giới hạn: Tách Rời 1 lần/hiệp, phản công 1 lần/hiệp, hai bộ đếm độc lập).
- **S1 [Xuyên hàng] — Bara Bara Festival:** Chọn tối đa 2 địch khác nhau có HP hiện tại thấp nhất, gây sát thương mức vừa lên mỗi người. Tỷ lệ vừa giảm Chính xác mức vừa trong 1 lượt.
- **S2 [Đơn] — Bara Bara Cannon:** Gây sát thương mức vừa lên địch hợp lệ có HP hiện tại thấp nhất, lan sang tối đa 2 địch liền kề cùng hàng (LỆCH: sát thương phụ cũ 70% ATK, cao hơn tỷ lệ lan chuẩn). Không Xuyên hàng.
- **Tuyệt kỹ [Toàn địch] — Muggy Ball: Great Chaos:** Gây sát thương mức vừa lên toàn địch, tỷ lệ vừa giảm Chính xác mức vừa trong 1 lượt.
- **Ca cần test:** Đòn ATK bị né hoàn toàn → không tiêu hao Tách Rời nhưng có thể phản công; đòn MAG đánh trúng → không hưởng Tách Rời; Buggy né nhiều hit cùng hiệp → chỉ phản công một lần; S1 và Ultimate cùng giảm Chính xác → debuff cộng dồn theo engine.

### 14. Akainu — UR — Sát thủ

Bản sắc: Sát thủ dung nham, gieo Magma Scorch và hành quyết đối phương khi đã đẩy họ đến ngưỡng trọng thương. | Tài nguyên: Magma Scorch trên địch, tối đa 1 trạng thái/mục tiêu. | Kết hợp: Ace, Sabo. | Yếu trước: Reiju, Kaido.

- **Đánh thường [Đơn] [Xuyên hàng] [DoT] — Magma Fist:** Gây sát thương mức vừa lên địch có tỷ lệ HP thấp nhất, tỷ lệ vừa áp dụng Magma Scorch trong 2 lượt.
- **Nội tại [DoT] [Kết liễu] — Absolute Justice:** Magma Scorch gây DoT theo công thức chuẩn của engine. Sau một đòn trực tiếp đơn mục tiêu và xử lý Magma Scorch, nếu địch còn sống, đang chịu Magma Scorch và còn không quá 10% HP, kích hoạt Hành Quyết: gây sát thương đúng bằng HP hiện tại của mục tiêu, bỏ qua DEF và Lá Chắn, không Crit, nhưng vẫn bị Chống chí tử chặn. (Giới hạn: 1 lần/hành động, không áp dụng cho AoE, DoT hoặc phản công).
- **S1 [Hàng] [DoT] — Inugami Guren:** Gây sát thương mức vừa lên hàng trước địch, tỷ lệ mạnh áp dụng Magma Scorch trong 2 lượt. Nếu hàng trước trống, đánh hàng còn lại.
- **S2 [Đơn] [Xuyên hàng] — Meigo:** Ưu tiên địch đang chịu Magma Scorch hoặc Burn có tỷ lệ HP thấp nhất; nếu không có, chọn địch có tỷ lệ HP thấp nhất. Gây sát thương mức vừa, bỏ qua DEF mức vừa nếu mục tiêu đang chịu một trong hai trạng thái trên.
- **Tuyệt kỹ [Toàn địch] [DoT] — Ryusei Kazan:** Gây sát thương mức vừa lên toàn địch, tỷ lệ mạnh áp dụng Magma Scorch trong 2 lượt. Không kích hoạt Hành Quyết.
- **Ca cần test:** Mục tiêu dưới ngưỡng HP nhưng chỉ có Burn → không Hành Quyết; Hành Quyết gặp Whitebeard hoặc Zoro chưa dùng chống chí tử → vẫn kích hoạt chống chí tử; hit chính đã kích hoạt chống chí tử → không Hành Quyết tiếp trong hành động đó; Akainu bị Khiêu khích → vẫn áp dụng Magma Scorch và kiểm tra Hành Quyết trên người Khiêu khích.

### 15. Kizaru — SP — Sát thủ

Bản sắc: Sát thủ tốc độ ánh sáng, săn hàng sau từ đầu hiệp và chuyển hóa chênh lệch SPD thành sức mạnh chí mạng. | Tài nguyên: Mục tiêu săn đuổi trên địch, tối đa 1 người tại một thời điểm. | Kết hợp: Dragon, Aokiji. | Yếu trước: Jozu, Kaido.

- **Đánh thường [Đơn] [Xuyên hàng] — Laser Beam:** Gây sát thương mức vừa lên mục tiêu săn đuổi (LỆCH: hệ số cũ 110% ATK).
- **Nội tại [Bản thân] [Tài nguyên] [Nộ] — Speed is Weight:** Tăng SPD thường trực mức vừa. Đầu mỗi hiệp, chọn địch hàng sau có HP hiện tại thấp nhất làm mục tiêu săn đuổi, nếu không có thì chọn hàng trước. Tăng Crit Rate và Crit Damage theo chênh lệch SPD với từng mục tiêu (LỆCH: mỗi 10 điểm SPD cao hơn nhận 4 điểm % Crit Rate và 8 điểm % Crit Damage, tối đa 20 và 40 điểm %). Khi trực tiếp hạ địch, nhận nộ mức vừa. (Giới hạn: Hồi nộ 1 lần/hiệp, không tạo lượt bổ sung).
- **S1 [Đơn] [Xuyên hàng] — Yata no Kagami:** Gây sát thương mức vừa lên mục tiêu săn đuổi, bỏ qua DEF mức vừa.
- **S2 [Đơn] [Xuyên hàng] — Ama no Murakumo:** Gây sát thương mức vừa chia đều 2 hit lên mục tiêu săn đuổi (LỆCH: tổng hệ số cũ 276% ATK, mỗi hit 138%). Hit thứ hai tăng Crit Rate mức mạnh nếu địch dưới 50% HP trước hit (LỆCH: 35 điểm % Crit Rate).
- **Tuyệt kỹ [Hàng] [Xuyên hàng] — Yasakani no Magatama:** Gây sát thương chính mức vừa lên mục tiêu săn đuổi và sát thương phụ lên tối đa 2 địch khác cùng hàng.
- **Ca cần test:** Kizaru chậm hơn mục tiêu → không nhận phần thưởng Crit, không bị phạt; mục tiêu săn đuổi chết → chọn lại trước hành động tiếp theo; Khiêu khích ép đòn đơn mục tiêu → không xóa khóa săn đuổi; hạ nhiều địch bằng Ultimate → chỉ nhận nộ một lần/hiệp.

### 16. Big Mom — UR — Pháp sư

Bản sắc: Pháp sư hút sinh lực, càng giao tranh lâu càng khó bị tiêu diệt và trở nên nguy hiểm khi nổi giận. | Tài nguyên: Soul Rage, trên bản thân, tối đa 1 tầng. | Kết hợp: Sengoku, Jinbei. | Yếu trước: Akainu, Oden.

- **Đánh thường [Đơn] — Napoleon Slash:** Gây sát thương phép mức vừa lên một địch hợp lệ.
- **Nội tại [Bản thân] [Tài nguyên] — Soul Queen:** Lần đầu HP xuống dưới 40% và còn sống, kích hoạt Soul Rage, tăng MAG mức vừa đến hết trận và nâng mức hồi phục của Soul Pocus từ vừa lên mạnh. (Giới hạn: 1 lần/trận).
- **S1 [Đơn] — Soul Pocus:** Tấn công địch có tỷ lệ HP thấp nhất trong phạm vi hợp lệ, gây sát thương nhẹ và hồi máu đơn mức vừa cho bản thân nếu thực sự gây sát thương lên HP. Không Xuyên hàng.
- **S2 [Hàng] — Zeus: Thunder Bolt:** Gây sát thương nhẹ lên hàng địch đông nhất, tỷ lệ mạnh giảm SPD mức vừa trong 2 lượt.
- **Tuyệt kỹ [Toàn địch] [DoT] — Prometheus: Heavenly Fire:** Gây sát thương mức vừa lên toàn địch và áp dụng Burn với tỷ lệ mạnh trong 2 lượt. Không tạo thêm Lá Chắn.
- **Ca cần test:** S1 gặp địch có Lá Chắn hấp thụ toàn bộ → không hồi HP; HP vượt ngưỡng Soul Rage nhiều lần → chỉ kích hoạt lần đầu; bị giảm hồi phục → Soul Pocus hồi ít hơn; địch hàng sau thấp máu → S1 không vượt hàng trước.

### 17. Ace — SP — Pháp sư

Bản sắc: Pháp sư kích nổ lửa, chuyển sát thương Burn kéo dài thành sát thương bộc phát đúng thời điểm. | Tài nguyên: Flame Ember, trên bản thân, tối đa 2 tầng; Burn trên địch. | Kết hợp: Sabo, Akainu. | Yếu trước: Reiju, Shirahoshi.

- **Đánh thường [Đơn] [DoT] — Higan:** Gây sát thương nhẹ, tỷ lệ vừa áp dụng Burn trong 2 lượt.
- **Nội tại [Tài nguyên] — Logia Flame Body:** Miễn nhiễm Burn, bắt đầu trận với 1 Flame Ember. Sau hành động đánh trúng địch đã chịu Burn từ trước, nhận thêm 1 tầng. (Giới hạn: 1 tầng/hành động, tối đa 2 tầng).
- **S1 [Đơn] [DoT] — Hotarubi: Hidaruma:** Ưu tiên địch hợp lệ đang chịu Burn, gây sát thương mức vừa. Tiêu hao 1 Flame Ember để kích nổ ngay 1 lượt Burn còn lại trên mục tiêu (MỚI). Không Xuyên hàng.
- **S2 [Hàng] [DoT] — Cross Fire:** Gây sát thương nhẹ lên hàng địch có ít mục tiêu chịu Burn nhất, tỷ lệ mạnh áp dụng Burn trong 2 lượt.
- **Tuyệt kỹ [Toàn địch] [DoT] — Great Flame Commandment: Flame Emperor:** Gây sát thương mức vừa lên toàn địch. Sau khi đánh, tiêu hao 1 Flame Ember cho mỗi mục tiêu đang Burn để kích nổ ngay 1 lượt Burn còn lại theo sát thương đã chốt của Burn đó; tối đa 2 mục tiêu, ưu tiên địch có tỷ lệ HP thấp nhất (MỚI).
- **Ca cần test:** Không có Burn → không tiêu hao Flame Ember; kích nổ Burn còn 1 lượt → gây tick cuối rồi xóa Burn; địch có cả Burn và Magma Scorch → chỉ kích nổ Burn; nhiều mục tiêu cháy → không vượt giới hạn tích và tiêu hao tầng.

### 18. Sabo — SP — Pháp sư

Bản sắc: Pháp sư phá giáp diện rộng bằng Long Trảo và Hỏa Quyền, mở đường cho cả đội gây sát thương thay vì kích nổ lửa như Ace. | Tài nguyên: Burn trên địch, theo giới hạn DoT chung. | Kết hợp: Ace, Garp. | Yếu trước: Reiju, đội hình thanh tẩy nhanh.

- **Đánh thường [Đơn] [DoT] — Dragon Claw Fist:** Gây sát thương nhẹ, tỷ lệ vừa áp dụng Burn trong 2 lượt.
- **Nội tại [Bản thân] — Inheritor of Will:** Miễn nhiễm Burn. Khi trực tiếp tấn công địch đang chịu Burn hoặc Magma Scorch, bỏ qua DEF mức vừa. (Giới hạn: Không cộng dồn xuyên giáp từ nội tại với chính phần cường hóa của Ultimate).
- **S1 [Hàng] [DoT] — Hiken:** Gây sát thương nhẹ lên hàng địch đông nhất, tỷ lệ mạnh áp dụng Burn trong 2 lượt.
- **S2 [Toàn địch] — Dragon's Breath:** Gây sát thương nhẹ lên toàn địch. Với mục tiêu đã chịu Burn hoặc Magma Scorch trước hit, có tỷ lệ mạnh giảm DEF mức vừa trong 2 lượt.
- **Tuyệt kỹ [Toàn địch] — Flaming Dragon King:** Gây sát thương mức vừa lên toàn địch. Đối với mục tiêu đang chịu Burn hoặc Magma Scorch, mức bỏ qua DEF là mạnh (thay cho mức vừa của nội tại, không cộng dồn).
- **Ca cần test:** Địch chịu Magma Scorch nhưng không Burn → vẫn hưởng tương tác; địch thanh tẩy trước hit → mất phần thưởng xuyên giáp; cả sáu địch đang cháy → S2 kiểm tra giảm DEF riêng từng người; Ultimate không cộng xuyên DEF nội tại hai lần.

### 19. Enel — SP — Pháp sư

Bản sắc: Pháp sư điện giật, dùng Shock để dẫn truyền sét sang nhiều mục tiêu và tăng nhịp tung Tuyệt kỹ. | Tài nguyên: Shock trên địch, tối đa 1 trạng thái/mục tiêu. | Kết hợp: Dragon, Buggy. | Yếu trước: Reiju, Law.

- **Đánh thường [Đơn] [DoT] — 30 Million Volt: Hino:** Gây sát thương nhẹ, tỷ lệ mạnh áp dụng Shock trong 2 lượt.
- **Nội tại [Bản thân] [Nộ] — Mantra & Lightning Speed:** Tăng Né tránh mức vừa thường trực. Khi hành động trực tiếp đánh trúng ít nhất một địch đã chịu Shock, nhận nộ mức vừa. (Giới hạn: 1 lần/hiệp, không kích hoạt từ tick Shock).
- **S1 [Cột] [DoT] — El Thor:** Giáng sét xuống cột đông địch nhất, gây sát thương nhẹ lên từng mục tiêu và áp dụng Shock với tỷ lệ mạnh trong 2 lượt. Không phải đòn đơn Xuyên hàng.
- **S2 [Hàng] — 60 Million Volt: Jamboule:** Gây sát thương mức vừa lên hàng có nhiều địch chịu Shock nhất, tăng sát thương gây ra mức vừa riêng đối với mục tiêu đang chịu Shock.
- **Tuyệt kỹ [Toàn địch] [DoT] — 200 Million Volt: Amaru:** Gây sát thương mức vừa lên toàn địch, áp dụng Shock với tỷ lệ mạnh trong 2 lượt.
- **Ca cần test:** El Thor gặp cột đủ hai địch → đánh cả hai; tái áp dụng Shock → làm mới, không tạo thêm tick song song; đánh nhiều địch Shock → chỉ nhận nộ một lần/hiệp; địch Kháng cao khiến Shock thất bại → Enel vẫn gây sát thương trực tiếp nhưng không hưởng phần thưởng Shock ở lần sau.

### 20. Magellan — SP — Pháp sư

Bản sắc: Pháp sư tích độc diện rộng, gây áp lực liên tục lên đội hình đông người và ngăn đối phương duy trì hồi phục. | Tài nguyên: Poison trên địch, tối đa 3 tầng; Venom Core trên bản thân, tối đa 3 tầng. | Kết hợp: Reiju, Doflamingo. | Yếu trước: Law, Reiju đối phương.

- **Đánh thường [Đơn] [DoT] — Hydra:** Gây sát thương nhẹ, tỷ lệ mạnh áp dụng 1 tầng Poison trong 2 lượt.
- **Nội tại [Tài nguyên] — Poisonous Body:** Miễn nhiễm Poison. Sau khi Poison do Magellan tạo ra gây tick sát thương, nhận 1 Venom Core; mỗi tầng tăng sát thương Poison của bản thân mức vừa. (Giới hạn: 1 tầng/hiệp, tối đa 3 tầng, duy trì đến hết trận).
- **S1 [Hàng] [DoT] — Venom Road:** Gây sát thương nhẹ lên hàng địch đông nhất, tỷ lệ mạnh áp dụng 1 tầng Poison trên mỗi mục tiêu trong 2 lượt.
- **S2 [Hàng] [DoT] — Chloro Ball:** Ưu tiên hàng có tổng số tầng Poison cao nhất, gây sát thương nhẹ và áp dụng thêm 1 tầng Poison với tỷ lệ mạnh.
- **Tuyệt kỹ [Toàn địch] [DoT] — Venom Demon: Hydra's Wrath:** Không gây sát thương trực tiếp. Áp dụng 2 tầng Poison trong 2 lượt lên từng địch với tỷ lệ mạnh, kiểm tra Kháng một lần cho cả hai tầng. Sau đó, giảm hồi phục nhận vào mức mạnh trong 2 lượt trên địch đang chịu Poison, với phép kiểm tra hiệu ứng riêng ở tỷ lệ mạnh. Không vượt giới hạn 3 tầng Poison; áp dụng thành công thì làm mới thời hạn của mọi tầng.
- **Ca cần test:** Poison trên sáu địch cùng gây tick → chỉ tích 1 Venom Core/hiệp; Poison đã đủ 3 tầng → làm mới thời hạn, không thêm tầng; độc của Reiju → không tích Venom Core cho Magellan; địch thanh tẩy Poison → dừng DoT nhưng giảm hồi phục còn tồn tại đến khi hết hạn hoặc được thanh tẩy riêng.

### 21. Blackbeard — UR — Pháp sư

Bản sắc: Pháp sư thôn phệ phòng thủ, biến việc phá Lá Chắn và loại bỏ buff thành sức mạnh chấn động. | Tài nguyên: Darkness Core, trên bản thân, tối đa 2 tầng. | Kết hợp: Garp, Mihawk. | Yếu trước: Rayleigh, đội hình ít Lá Chắn và buff.

- **Đánh thường [Đơn] — Black Vortex:** Gây sát thương mức vừa lên một địch hợp lệ, ưu tiên mục tiêu có Lá Chắn lớn nhất.
- **Nội tại [Tài nguyên] — Yami Yami no Mi:** Bắt đầu với 1 Darkness Core. Mỗi hành động gây sát thương lên Lá Chắn hoặc thực sự xóa buff địch nhận thêm 1 tầng. (Giới hạn: 1 tầng/hành động, tối đa 2 tầng).
- **S1 [Đơn] — Kurouzu:** Gây sát thương nhẹ lên địch hợp lệ có nhiều buff có thể xóa nhất, tỷ lệ mạnh xóa 1 buff, ưu tiên buff phòng thủ. Không Xuyên hàng.
- **S2 [Toàn địch] — Black Hole:** Gây sát thương nhẹ lên toàn địch, tỷ lệ mạnh giảm hiệu quả Lá Chắn nhận vào mức vừa trong 2 lượt.
- **Tuyệt kỹ [Toàn địch] [Tài nguyên] — Gura Gura no Mi: Shima Yurashi:** Gây sát thương mức vừa lên toàn địch. Tiêu hao Darkness Core hiện có để tăng sát thương tác động riêng lên Lá Chắn ở mức vừa với 1 tầng hoặc mức mạnh với 2 tầng. Tuyệt kỹ không được tự tái tạo Darkness Core từ những Lá Chắn chính nó vừa phá.
- **Ca cần test:** Kurouzu xóa buff và gây sát thương lên khiên cùng lúc → chỉ tích 1 tầng; không có buff hợp lệ → không tích tầng từ dispel; Ultimate phá khiên Kaido → xử lý phản công và kết thúc Khiêu khích bình thường; phần tăng sát thương lên khiên không chuyển thành sát thương HP dư thừa.

### 22. Aokiji — SP — Khống chế

Bản sắc: Khống chế tích lũy, làm chậm đội hình địch rồi đồng loạt Đóng băng khi đạt ngưỡng Nhiễm Lạnh. | Tài nguyên: Chill trên địch, tối đa 3 tầng. | Kết hợp: Kizaru, Dragon. | Yếu trước: Shirahoshi, Law.

- **Đánh thường [Đơn] [Tài nguyên] — Ice Saber:** Gây sát thương nhẹ, tỷ lệ mạnh áp dụng 1 tầng Chill.
- **Nội tại [Tài nguyên] [Khống chế cứng] — Absolute Zero:** Miễn nhiễm Đóng băng. Mỗi tầng Chill giảm SPD mức nhẹ theo thang cộng dồn, tồn tại 2 lượt, tối đa 3 tầng. Khi áp dụng Chill thành công khiến mục tiêu đạt ngưỡng 3 tầng, tiêu hao toàn bộ để Đóng băng trong 1 lượt, không kiểm tra Kháng lần thứ hai. Giữ nguyên cơ chế miễn nhiễm Chill tạm thời sau Đóng băng đang có trong engine.
- **S1 [Hàng] [Tài nguyên] — Ice Block: Partisan:** Gây sát thương nhẹ lên hàng có tổng Chill cao nhất, tỷ lệ mạnh áp dụng 1 tầng; nếu đã có Chill từ trước, áp dụng 2 tầng thay thế.
- **S2 [Đơn] [Tài nguyên] — Ice Ball:** Chọn địch có nhiều Chill nhất, Xuyên hàng. Gây sát thương nhẹ và có tỷ lệ mạnh áp dụng 2 tầng Chill.
- **Tuyệt kỹ [Toàn địch] [Tài nguyên] — Ice Age:** Áp dụng 2 tầng Chill lên từng địch với tỷ lệ mạnh, ưu tiên người có nhiều Chill nhất, sau đó Công chính cao nhất. Tối đa 2 mục tiêu được chuyển thành Đóng băng trong một lần thi triển; những mục tiêu còn lại chỉ được tích đến 2 tầng. Không gây sát thương trực tiếp, không bỏ qua miễn nhiễm Chill.
- **Ca cần test:** Địch có 1 Chill nhận thêm 2 tầng thành công → Đóng băng ngay; Kháng khiến phép áp dụng Chill thất bại → không tăng tầng; địch đạt ngưỡng → không kiểm tra Kháng lần thứ hai khi chuyển thành Đóng băng (MỚI); địch đang Đóng băng nhận Ice Age → không kéo dài khống chế.

### 23. Boa Hancock — SP — Khống chế

Bản sắc: Khống chế chủ động, ưu tiên hóa đá đối thủ chưa hành động để ngăn những kỹ năng nguy hiểm trước khi chúng được sử dụng. | Tài nguyên: Petrification Mastery, trên bản thân, tối đa 2 tầng. | Kết hợp: Dragon, Mihawk. | Yếu trước: Shirahoshi, Sengoku.

- **Đánh thường [Đơn] [Khống chế cứng] — Mero Mero Mellow:** Gây sát thương nhẹ, tỷ lệ khống chế đơn mức nhẹ gây Hóa đá trong 1 lượt.
- **Nội tại [Tài nguyên] — Love-Love Fruit:** Chỉ tích 1 Petrification Mastery khi có ít nhất một phép kiểm tra Hóa đá hợp lệ nhưng tất cả đều thất bại. Đủ 2 tầng thì tiêu hao ở hành động Hóa đá hợp lệ tiếp theo, tăng Chính xác mức mạnh riêng cho phép kiểm tra Hóa đá. Đòn né hoặc mục tiêu miễn nhiễm hoàn toàn không được dùng để tích tầng. Tối đa 2 tầng.
- **S1 [Hàng] [Khống chế cứng] — Slave Arrow:** Gây sát thương nhẹ lên hàng có nhiều địch chưa hành động nhất trong hiệp, tỷ lệ khống chế nhiều mục tiêu mức vừa gây Hóa đá trong 1 lượt.
- **S2 [Đơn] [Xuyên hàng] [Khống chế cứng] — Perfume Femur:** Ưu tiên địch chưa hành động có Công chính cao nhất; nếu không có, chọn địch Công chính cao nhất. Gây sát thương nhẹ và Hóa đá với tỷ lệ khống chế đơn mức mạnh trong 1 lượt.
- **Tuyệt kỹ [Toàn địch] [Khống chế cứng] — Empress' Gaze:** Kiểm tra Hóa đá trên toàn bộ địch trong 1 lượt, tỷ lệ khống chế nhiều mục tiêu mức mạnh. Không gây sát thương trực tiếp.
- **Ca cần test:** Hai hành động Hóa đá liên tiếp thất bại → lần tiếp theo được cường hóa Chính xác; Ultimate hóa đá thành công nhiều địch → không tích tầng; S2 bị Khiêu khích → đánh người Khiêu khích; tăng Chính xác không được vượt giới hạn tỷ lệ hiệu ứng của engine.

### 24. Doflamingo — SSR — Khống chế

Bản sắc: Điều khiển kẻ địch như con rối, khai thác DoT và khống chế để buộc DPS đối phương tấn công sai mục tiêu hoặc không thể sử dụng kỹ năng. | Tài nguyên: Awakening Thread, trên bản thân, tối đa 2 tầng. | Kết hợp: Magellan, Oden. | Yếu trước: Law, Ivankov.

- **Đánh thường [Đơn] [DoT] — Five Color Strings:** Gây sát thương nhẹ, tỷ lệ nhẹ áp dụng Bleed trong 2 lượt theo công thức DoT chuẩn của engine.
- **Nội tại [Tài nguyên] — String Puppeteer:** Bắt đầu với 1 Awakening Thread. Khi địch chịu tick Bleed, Poison hoặc thực sự mất lượt vì khống chế cứng, nhận thêm 1 tầng. (Giới hạn: 1 tầng/hiệp, tối đa 2 tầng).
- **S1 [Đơn] [Xuyên hàng] [Khống chế cứng] — Parasite:** Chọn địch có Công chính cao nhất, gây sát thương nhẹ và Hỗn Loạn trong 1 lượt với tỷ lệ khống chế đơn mức vừa. Nếu có Awakening Thread, tiêu hao 1 tầng để nâng tỷ lệ lên mức mạnh.
- **S2 [Hàng] [DoT] — Overheat:** Gây sát thương nhẹ lên hàng đông địch nhất, tỷ lệ mạnh áp dụng Bleed trong 2 lượt.
- **Tuyệt kỹ [DoT] — Divine String Execution:** Chọn tối đa 2 địch khác nhau có nộ cao nhất, nếu bằng nộ thì ưu tiên Công chính cao nhất, sau đó tỷ lệ HP thấp nhất, cuối cùng ô nhỏ nhất. Bỏ qua che chắn khi chọn mục tiêu; tỷ lệ mạnh gây Câm lặng trong 1 lượt và tỷ lệ vừa gây Bleed trong 2 lượt. Không gây sát thương trực tiếp.
- **Ca cần test:** Nhiều tick độc cùng hiệp → chỉ nhận 1 Awakening Thread; Parasite bị Kháng → vẫn tiêu hao tầng đã sử dụng; địch đầy nộ bị Câm lặng → chỉ đánh thường, không mất nộ; Hỗn Loạn khiến địch đánh đồng đội → không được sử dụng Ultimate hoặc kích hoạt chuỗi điều khiển vô hạn.

### 25. Dragon — UR — Hỗ trợ

Bản sắc: Chỉ huy tốc độ và nộ, giúp DPS chủ lực hành động sớm hơn và sử dụng Tuyệt kỹ đúng nhịp. | Tài nguyên: Không. | Kết hợp: Kizaru, Zoro. | Yếu trước: Aokiji, Doflamingo.

- **Đánh thường [Đơn] [Nộ] — Wind Blade:** Gây sát thương nhẹ lên một địch hợp lệ, truyền nộ mức nhẹ cho đồng đội khác có Công chính cao nhất.
- **Nội tại [Toàn đội] [Nộ] — Revolutionary Army:** Khi Dragon còn sống, đồng đội khác nhận tăng SPD mức nhẹ dưới dạng aura. Đầu mỗi hiệp, kể cả khi đang bị khống chế cứng, truyền nộ mức vừa cho một đồng đội khác có Công chính cao nhất nhưng chưa đầy nộ. (Giới hạn: 1 lần/hiệp, aura mất khi Dragon gục).
- **S1 [Toàn đội] — Gale Command:** Tăng SPD mức mạnh cho toàn đội trong 2 lượt. Không truyền thêm nộ.
- **S2 [Hàng] — Storm Wall:** Gây sát thương nhẹ lên hàng địch có SPD trung bình cao nhất, tỷ lệ mạnh giảm SPD mức vừa trong 2 lượt.
- **Tuyệt kỹ [Toàn đội] [Nộ] — Storm of the Revolution:** Tăng Công chính mức vừa cho toàn đội trong 2 lượt, truyền nộ mức vừa cho tối đa 2 đồng đội khác có Công chính cao nhất nhưng chưa đầy nộ. Không truyền nộ cho toàn bộ đội hình, tránh cộng hưởng quá mạnh với nhóm Sát thủ.
- **Ca cần test:** Đồng đội Công cao nhất đã đầy nộ → chuyển nội tại sang người hợp lệ tiếp theo; Dragon gục → mất aura; nhận buff SPD từ Dragon và Vivi → chỉ dùng buff tạm thời mạnh nhất; Dragon bị Câm lặng → chỉ dùng Wind Blade, không được sử dụng Gale Command hoặc Ultimate.

### 26. Ivankov — SP — Hỗ trợ

Bản sắc: Hỗ trợ cường hóa tấn công bằng hormone, biến những DPS thông thường thành mũi nhọn bộc phát mà không trở thành Hồi phục thứ hai. | Tài nguyên: Hormone trên đồng đội, tối đa 2 tầng/người. | Kết hợp: Mihawk, Zoro. | Yếu trước: Blackbeard, Shanks.

- **Đánh thường [Đơn] — Hell Wink:** Gây sát thương nhẹ lên một địch hợp lệ và cấp 1 Hormone cho đồng đội khác có Công chính cao nhất.
- **Nội tại [Tài nguyên] — Hormone Master:** Mỗi tầng Hormone tăng Công chính mức vừa theo thang cộng dồn; Hormone tồn tại 2 lượt của người nhận. Cấp lại tầng làm mới thời hạn. (Giới hạn: 2 tầng/người, không tự kích hoạt từ hồi máu của nhân vật khác).
- **S1 [Tài nguyên] — Tension Hormone:** Cấp 1 tầng Hormone và tăng Crit Rate mức vừa trong 2 lượt cho 2 đồng đội khác có Công chính cao nhất.
- **S2 [Đồng đội yếu nhất] [Thanh tẩy] — Emporio Recovery:** Ưu tiên đồng đội chịu khống chế cứng có Công chính cao nhất; nếu không có, chọn đồng đội yếu nhất đang mang debuff có thể xóa hoặc đang thiếu HP. Thanh tẩy 1 hiệu ứng, ưu tiên khống chế cứng, rồi hồi máu đơn mức vừa. Nếu không ai đủ điều kiện, AI bỏ qua S2.
- **Tuyệt kỹ [Toàn đội] — Tension Hormone Max:** Tăng Công chính mức mạnh và Crit Damage mức vừa cho toàn đội trong 2 lượt. Phần tăng Công từ Hormone được tính chung nhóm buff tạm thời cùng chỉ số, không cộng chồng (MỚI).
- **Ca cần test:** Đồng đội dùng MAG nhận Hormone → tăng MAG, không tăng ATK vô ích; cấp Hormone khi đủ tầng → chỉ làm mới thời hạn; nhận Ultimate cùng buff Công của Dragon → lấy mức mạnh nhất; Hormone bị xóa buff → mất toàn bộ tầng tương ứng.

### 27. Vivi — SP — Hỗ trợ

Bản sắc: Hỗ trợ bảo vệ đội hình trước những đợt dồn sát thương, tăng Kháng và tạo cơ hội phục hồi cho đồng đội gặp nguy hiểm. | Tài nguyên: Không. | Kết hợp: Jozu, Oden. | Yếu trước: Blackbeard, Garp.

- **Đánh thường [Đơn] — Peacock Slashers:** Gây sát thương nhẹ lên một địch hợp lệ và hồi máu đơn mức nhẹ cho đồng đội yếu nhất.
- **Nội tại [Đồng đội yếu nhất] — Princess of Alabasta:** Khi một đồng đội khác sống sót sau hành động trực tiếp của địch và lần đầu vượt xuống dưới 40% HP trong hiệp, tạo Lá Chắn theo MAG mức nhẹ cho người đó trong 2 lượt. (Giới hạn: 1 lần/hiệp cho toàn đội).
- **S1 [Đồng đội yếu nhất] — Carue Dash:** Tạo Lá Chắn theo MAG mức vừa và tăng SPD mức nhẹ trong 2 lượt cho 2 đồng đội có tỷ lệ HP thấp nhất.
- **S2 [Nộ] — Rain Prayer:** Truyền nộ mức vừa cho tối đa 2 đồng đội khác có nộ cao nhất nhưng chưa đầy. Nếu tất cả đồng đội khác đã đầy nộ, AI bỏ qua S2, không kích hoạt hồi chiêu.
- **Tuyệt kỹ [Toàn đội] — Alabasta Peace Song:** Tạo Lá Chắn theo MAG mức vừa và tăng Kháng hiệu ứng mức mạnh cho toàn đội trong 2 lượt. Không hồi máu toàn đội hoặc thanh tẩy.
- **Ca cần test:** Nhiều đồng đội cùng xuống dưới ngưỡng HP trong AoE → chỉ bảo vệ người còn sống có tỷ lệ HP thấp nhất; địch hạ gục ngay → Vivi không tạo khiên cứu người đã chết; Rain Prayer gặp hai người đầy nộ → bỏ qua họ; buff Kháng không tự xóa khống chế đã tồn tại.

### 28. Law — SP — Hỗ trợ

Bản sắc: Hỗ trợ chiến thuật bằng ROOM, giải cứu đồng đội đang bị khống chế và chuyển bất lợi sang phía đối phương. | Tài nguyên: Không. | Kết hợp: Zoro, Garp. | Yếu trước: Doflamingo, đội hình dồn sát thương nhanh.

- **Đánh thường [Đơn] — Scalpel:** Gây sát thương nhẹ lên một địch hợp lệ và hồi máu đơn mức nhẹ cho đồng đội yếu nhất.
- **Nội tại [Thanh tẩy] — ROOM: Spatial Sovereignty:** Khi Law thực sự thanh tẩy hiệu ứng bất lợi cho đồng đội, tạo Lá Chắn theo MAG mức nhẹ cho người đó trong 2 lượt; một hành động thanh tẩy nhiều người thì chọn người có tỷ lệ HP thấp nhất. (Giới hạn: 1 lần/hiệp cho toàn đội, không kích hoạt từ thanh tẩy của nhân vật khác).
- **S1 [Thanh tẩy] — Shambles:** Xóa 1 debuff trên mỗi người trong số tối đa 2 đồng đội, ưu tiên khống chế cứng. Chuyển 1 debuff giảm chỉ số vừa xóa (xóa nhiều thì lấy của người có tỷ lệ HP thấp nhất), bỏ qua che chắn, sang địch có Công chính cao nhất với tỷ lệ vừa, giữ mức và thời hạn còn lại. Nếu không có đồng đội mang debuff có thể thanh tẩy, AI bỏ qua S1, không kích hoạt hồi chiêu.
- **S2 [Đơn] — Injection Shot:** Gây sát thương nhẹ lên địch hợp lệ có tỷ lệ HP thấp nhất, tỷ lệ mạnh giảm hồi phục nhận vào mức vừa trong 2 lượt.
- **Tuyệt kỹ [Xuyên hàng] — Gamma Knife & Curtain:** Gây sát thương nhẹ lên địch có tỷ lệ HP thấp nhất và tạo Lá Chắn theo MAG mức vừa cho 2 đồng đội yếu nhất trong 2 lượt.
- **Ca cần test:** Shambles không tìm thấy debuff → không kích khiên hoặc chuyển hiệu ứng; địch Kháng debuff được chuyển → đồng đội vẫn được thanh tẩy; xóa DoT hoặc khống chế cứng → không chuyển chúng sang địch; Law bị Câm lặng → không sử dụng Shambles.

### 29. Reiju — SSR — Hỗ trợ

Bản sắc: Hỗ trợ chống sát thương theo thời gian, hấp thụ độc và biến khả năng phòng vệ thành nguồn Poison cho đội hình. | Tài nguyên: Poison Absorption trên bản thân, tối đa 2 tầng. | Kết hợp: Magellan, Doflamingo. | Yếu trước: Mihawk, Shanks.

- **Đánh thường [Đơn] [DoT] — Pink Hornet:** Gây sát thương nhẹ, tỷ lệ vừa áp dụng 1 tầng Poison trong 2 lượt.
- **Nội tại [Tài nguyên] [Thanh tẩy] — Poison Absorption:** Miễn nhiễm Poison. Đầu mỗi hiệp, hấp thụ và xóa 1 DoT trên đồng đội khác, ưu tiên Poison rồi đến người có tỷ lệ HP thấp nhất. Hấp thụ thành công nhận 1 tầng Poison Absorption (MỚI). (Giới hạn: 1 lần/hiệp, tối đa 2 tầng).
- **S1 [Thanh tẩy] — Venom Breath:** Chọn tối đa 2 đồng đội, ưu tiên người chịu nhiều DoT nhất, sau đó đến tỷ lệ HP thấp nhất. Xóa 1 DoT và hồi máu đơn mức nhẹ cho mỗi người. Nếu không có DoT, vẫn hồi cho đồng đội đang thiếu HP; nếu không ai có DoT hoặc thiếu HP, AI bỏ qua S1.
- **S2 [DoT] — Toxic Sting:** Tạo Lá Chắn theo MAG mức vừa và Gương Độc trong 2 lượt cho đồng đội có Công chính cao nhất và đồng đội yếu nhất. Kẻ trực tiếp tấn công người có Gương Độc có tỷ lệ mạnh nhận 1 Poison, tối đa 1 lần kích hoạt/hiệp cho toàn bộ Gương Độc của Reiju.
- **Tuyệt kỹ [Toàn địch] [Thanh tẩy] — Vinsmoke Venom Storm:** Không gây sát thương trực tiếp. Áp dụng 1 tầng Poison trong 2 lượt lên toàn địch với tỷ lệ mạnh. Tiêu hao tối đa 2 tầng Poison Absorption, mỗi tầng xóa 1 DoT trên 1 đồng đội khác nhau, ưu tiên Poison rồi người có tỷ lệ HP thấp nhất.
- **Ca cần test:** Không có DoT trên đồng đội → không tích Poison Absorption; Gương Độc nhận combo nhiều hit → chỉ kiểm tra Poison một lần; hai tiêu chí chọn đồng đội trùng nhau → chỉ tạo một Lá Chắn và chọn người hợp lệ tiếp theo; không có tầng hấp thụ → Ultimate vẫn áp dụng Poison nhưng không thanh tẩy.

### 30. Marco — UR — Hồi phục

Bản sắc: Hồi phục chuyên cứu một đồng đội khỏi thất bại bằng khả năng tái sinh, thay vì liên tục cung cấp mọi loại bảo hộ cho toàn đội. | Tài nguyên: Phoenix Flame trên bản thân, tối đa 1 tầng. | Kết hợp: Whitebeard, Zoro. | Yếu trước: Oden, Akainu.

- **Đánh thường [Đơn] [Đồng đội yếu nhất] — Phoenix Brand:** Gây sát thương nhẹ lên một địch hợp lệ và hồi máu đơn mức nhẹ cho đồng đội yếu nhất.
- **Nội tại [Bản thân] [Tài nguyên] — Phoenix Regeneration:** Miễn nhiễm Burn. Bắt đầu trận với 1 Phoenix Flame, tiêu hao để giảm sát thương mức vừa của một hành động trực tiếp nhận vào. Không tự hồi HP từ sát thương đã chặn. (Giới hạn: 1 tầng, kích hoạt tối đa 1 lần/hiệp).
- **S1 [Toàn đội] — Blue Bird:** Hồi máu toàn đội mức vừa. Không tăng DEF, Kháng hoặc thanh tẩy.
- **S2 [Đồng đội yếu nhất] — Blue Flame Regeneration:** Hồi máu đơn mức mạnh cho đồng đội yếu nhất và khôi phục 1 Phoenix Flame cho Marco.
- **Tuyệt kỹ [Toàn đội] — Phoenix Rebirth:** Nếu còn quyền hồi sinh và có đồng đội đã gục, hồi sinh 1 người có Công chính cao nhất với lượng HP tương ứng hồi máu đơn mức mạnh; người đó có 0 nộ, giữ hồi chiêu, và không hành động lại nếu đã hành động trong hiệp. Nếu không thể hồi sinh, hồi máu toàn đội mức mạnh. Hai nhánh loại trừ nhau; hồi sinh tối đa 1 lần/trận.
- **Ca cần test:** Có đồng đội đã gục → Ultimate hồi sinh nhưng không đồng thời hồi toàn đội; hồi sinh Zoro đã dùng chống chí tử → không khôi phục nội tại đó; Marco bị đánh nhiều hit → một Phoenix Flame bảo vệ một hành động, không bảo vệ vô hạn; hai Phoenix Rebirth trong cùng trận → chỉ lần đầu được hồi sinh.

### 31. Shirahoshi — UR — Hồi phục

Bản sắc: Hồi phục chuyên chống khống chế, gọi Hải Vương bảo vệ khả năng hành động của đội hình trước các đội chuyên vô hiệu hóa đối thủ. | Tài nguyên: Sea King's Oath trên bản thân, tối đa 3 tầng. | Kết hợp: Garp, Zoro. | Yếu trước: Magellan, Oden.

- **Đánh thường [Đồng đội yếu nhất] — Tidal Blessing:** Hồi máu đơn mức nhẹ cho đồng đội yếu nhất. Không gây sát thương.
- **Nội tại [Tài nguyên] [Thanh tẩy] — Voice of Poseidon:** Bắt đầu với 1 Sea King's Oath. Khi một đồng đội khác thực sự chịu khống chế cứng, nhận thêm 1 tầng. Ngay khi đủ 3 tầng (hoặc khi Shirahoshi hết bị khống chế), tiêu hao toàn bộ để xóa 1 khống chế cứng trên đồng đội có Công chính cao nhất đang bị khống chế (MỚI). (Giới hạn: Tích 1 tầng/hiệp, thanh tẩy 1 lần/hiệp; không kích hoạt khi Shirahoshi bị khống chế cứng).
- **S1 [Toàn đội] — Ocean's Embrace:** Hồi máu toàn đội mức nhẹ. Không tạo hồi phục theo thời gian.
- **S2 [Hàng] — Sea King's Roar:** Áp chế hàng địch có tổng Công chính cao nhất, tỷ lệ mạnh giảm Công chính mức vừa trong 2 lượt. Không gây sát thương trực tiếp hoặc tạo Lá Chắn.
- **Tuyệt kỹ [Toàn đội] [Thanh tẩy] — Awakening of Poseidon:** Nếu có đồng đội chịu khống chế cứng có thể thanh tẩy, xóa 1 khống chế cứng trên mỗi người trong số tối đa 2 đồng đội, ưu tiên Công chính cao nhất, sau đó hồi máu toàn đội mức vừa. Nếu không có khống chế cứng cần thanh tẩy, hồi máu toàn đội mức mạnh.
- **Ca cần test:** Nhiều đồng đội chịu khống chế cùng hành động → chỉ tích 1 tầng/hiệp; đủ 3 tầng khi Shirahoshi bị Choáng → giữ tầng đến thời điểm có thể kích hoạt; không còn ai bị khống chế → không tiêu hao tầng; Ultimate không xóa Burn, Poison hoặc Vết Sẹo nếu chúng không thuộc khống chế cứng.

### 32. Mansherry — UR — Hồi phục

Bản sắc: Hồi phục theo thời gian, duy trì sinh lực hiệu quả trong giao tranh kéo dài nhưng khó cứu đồng đội khỏi một đợt dồn sát thương tức thời. | Tài nguyên: Giọt Lệ Tiên trên đồng đội, tối đa 1 trạng thái/người. | Kết hợp: Kaido, Oden. | Yếu trước: Shanks, Akainu.

- **Đánh thường [Đồng đội yếu nhất] — Watering Can:** Hồi máu đơn mức nhẹ cho đồng đội yếu nhất. Không gây sát thương.
- **Nội tại [Tài nguyên] — Healing Tears:** Khi hồi HP trực tiếp thành công, cấp Giọt Lệ Tiên cho người được hồi; trạng thái hồi máu đơn mức nhẹ một lần ở đầu lượt tiếp theo của người nhận rồi biến mất. (Giới hạn: 1 người/hành động, ưu tiên tỷ lệ HP thấp nhất, không tự kích hoạt từ hồi phục theo thời gian).
- **S1 [Toàn đội] — Dandelion Seeds:** Áp dụng hồi phục theo thời gian toàn đội mức nhẹ mỗi đầu lượt trong 2 lượt. Không hồi tức thời hoặc tạo Lá Chắn.
- **S2 [Đồng đội yếu nhất] [Thanh tẩy] — Tears of Healing:** Hồi máu đơn mức mạnh cho đồng đội yếu nhất và xóa 1 hiệu ứng bất lợi, ưu tiên khống chế cứng rồi đến giảm hồi phục.
- **Tuyệt kỹ [Toàn đội] — Garden of Hope:** Áp dụng hồi phục theo thời gian toàn đội mức vừa trong 2 lượt. Thay thế HoT yếu hơn của Dandelion Seeds, không cộng chồng. Sau khi thi triển, Mansherry chịu Kiệt sức trong 1 lượt, không nhận nộ truyền từ đồng đội nhưng vẫn nhận nộ theo quy tắc cơ bản của engine.
- **Ca cần test:** Được hồi trực tiếp khi đầy HP → không nhận Giọt Lệ Tiên; tick Giọt Lệ Tiên → không tạo Giọt Lệ Tiên mới; đang có Dandelion Seeds rồi nhận Ultimate → chỉ còn nguồn hồi theo thời gian mạnh hơn; đồng đội bị Hành Quyết trước lượt nhận hồi phục → không được tick cứu sống.

### 33. Chopper — SP — Hồi phục

Bản sắc: Bác sĩ chiến trường chuyên cấp cứu và tạo Lá Chắn cho những đồng đội nguy cấp, cân bằng giữa hồi HP hiện tại và ngăn sát thương tiếp theo. | Tài nguyên: Guard Point khẩn cấp trên bản thân, tối đa 1 lần sử dụng. | Kết hợp: Whitebeard, Jinbei. | Yếu trước: Blackbeard, Mihawk.

- **Đánh thường [Đơn] [Đồng đội yếu nhất] — Hoof Roseo:** Gây sát thương nhẹ lên một địch hợp lệ và hồi máu đơn mức nhẹ cho đồng đội yếu nhất.
- **Nội tại [Đồng đội yếu nhất] — Rumble Ball:** Khi đồng đội khác sống sót sau hành động trực tiếp của địch và lần đầu xuống dưới 40% HP, kích hoạt Guard Point khẩn cấp, tạo Lá Chắn theo MAG mức mạnh trong 2 lượt cho người đó. (Giới hạn: 1 lần/trận).
- **S1 [Thanh tẩy] — Injection Shot:** Hồi máu đơn mức vừa và xóa 1 hiệu ứng bất lợi cho mỗi người trong số 2 đồng đội có tỷ lệ HP thấp nhất. Không truyền nộ.
- **S2 [Đồng đội yếu nhất] — Guard Point:** Tạo Lá Chắn theo MAG mức mạnh trong 2 lượt cho 2 đồng đội yếu nhất. Không tạo Lá Chắn toàn đội hoặc tăng DEF.
- **Tuyệt kỹ [Toàn đội] — Cherry Blossom Miracle:** Hồi máu toàn đội mức vừa và tạo Lá Chắn theo MAG mức vừa cho đồng đội có tỷ lệ HP thấp nhất sau khi hồi máu. Không thanh tẩy toàn đội hoặc tạo hồi phục theo thời gian.
- **Ca cần test:** Nhiều người đồng thời xuống dưới ngưỡng HP → Guard Point khẩn cấp bảo vệ một người còn sống yếu nhất; địch gây chí tử → nội tại không hồi sinh; S2 được sử dụng khi khiên khẩn cấp còn tồn tại → xử lý theo luật Lá Chắn của engine, không tạo lớp vô hạn; Chopper được hồi sinh → không khôi phục quyền Guard Point khẩn cấp đã dùng.

### 34. Rocks D. Xebec — UR — Đấu sĩ

Bản sắc: Kẻ chinh phục duy trì sức ép khi quân số cân bằng và trở nên nguy hiểm hơn khi đội hình rơi vào thế bất lợi. | Tài nguyên: Không. | Kết hợp: Marco, Sengoku. | Yếu trước: Kuma, Jinbei.

- **Đánh thường [Đơn] — Tyrant's Blade:** Gây sát thương mức vừa lên địch hợp lệ có HP hiện tại cao nhất. Không Xuyên hàng.
- **Nội tại [Bản thân] — Ambition of the Conqueror:** Chốt quân số hai đội lúc bắt đầu hành động tấn công, tính cả bản thân. Nếu quân số bằng nhau, tăng sát thương trực tiếp gây ra mức nhẹ; nếu thua quân số, nâng lên mức mạnh; nếu hơn quân số, không nhận phần thưởng. Phần thưởng tính ngoài trần hệ số kỹ năng và áp dụng cho toàn bộ hành động đó (MỚI). (Giới hạn: Không cộng dồn theo độ chênh quân số, không tính lại giữa các hit).
- **S1 [Hàng] — Crimson Tempest:** Gây sát thương mức vừa lên toàn bộ địch hàng trước. Nếu hàng trước trống, đánh hàng còn lại.
- **S2 [Đơn] — Overlord's Execution:** Gây sát thương mức vừa lên địch hợp lệ có HP tối đa cao nhất, tỷ lệ mạnh giảm hồi phục nhận vào mức vừa trong 2 lượt của mục tiêu. Không Xuyên hàng.
- **Tuyệt kỹ [Toàn địch] — World Conqueror:** Gây sát thương mức vừa lên toàn địch, bỏ qua DEF mức nhẹ. Áp dụng phần thưởng Ambition of the Conqueror đã chốt trước hành động.
- **Ca cần test:** Hai đội đủ quân số đầu trận → nhận thưởng mức nhẹ; đồng đội gục khiến thua quân số → hành động tiếp theo nhận thưởng mức mạnh; Marco hồi sinh khiến quân số cân bằng → trở về mức nhẹ; Ultimate hạ nhiều địch giữa hành động → không thay đổi phần thưởng đã chốt.

### 35. Gol D. Roger — UR — Đấu sĩ

Bản sắc: Kiếm sĩ đỉnh cao chuyên đánh phủ đầu đối thủ còn sung sức bằng Haki áp đảo, không phụ thuộc tích tầng hoặc kết liễu. | Tài nguyên: Không. | Kết hợp: Dragon, Garp. | Yếu trước: Jozu, Kuma.

- **Đánh thường [Đơn] — Ace Slash:** Gây sát thương mức vừa lên địch hợp lệ có tỷ lệ HP cao nhất. Không Xuyên hàng.
- **Nội tại [Bản thân] — King of the Pirates:** Tăng sát thương trực tiếp gây ra mức mạnh khi mục tiêu thực tế còn từ 70% HP trở lên ngay trước hit. Phần thưởng tính ngoài trần hệ số kỹ năng. (Giới hạn: Kiểm tra riêng từng mục tiêu và từng hit, không tích tầng).
- **S1 [Đơn] — Supreme Haki Slash:** Gây sát thương mức vừa lên địch hợp lệ có tỷ lệ HP cao nhất, bỏ qua DEF mức nhẹ. Không Xuyên hàng.
- **S2 [Hàng] [Bản thân] — Conqueror's Clash:** Chọn hàng địch có tỷ lệ HP trung bình của các thành viên còn sống cao nhất, nếu bằng nhau ưu tiên hàng trước. Gây sát thương mức vừa lên hàng đó, sau hành động tăng Crit Rate bản thân mức vừa trong 2 lượt của Roger. Đây là cường hóa bản thân, không phải hỗ trợ đồng đội nên giữ nguyên mức sát thương.
- **Tuyệt kỹ [Đơn] — Divine Departure:** Gây sát thương mức vừa lên địch hợp lệ có tỷ lệ HP cao nhất, bỏ qua DEF mức mạnh. Không Xuyên hàng, không tạo sóng xung kích hoặc truy kích khi kết liễu.
- **Ca cần test:** Địch còn đúng 70% HP → hưởng nội tại; địch dưới ngưỡng → không hưởng; Jozu Chặn đòn → kiểm tra HP của Jozu thay vì mục tiêu ban đầu; hai hàng có tỷ lệ HP trung bình bằng nhau → S2 chọn hàng trước, buff Crit chỉ có hiệu lực sau hành động.

### 36. Yamato — UR — Khống chế (kit cũ, chờ thiết kế lại)

Bản sắc: Tiên phong sử dụng băng của Okuchi no Makami để giảm cả khả năng xảy ra chí mạng lẫn sức mạnh của đòn chí mạng lên tuyến đầu. | Tài nguyên: Không; aura phòng thủ chí mạng. | Kết hợp: Whitebeard, Oden. | Yếu trước: Mihawk, Blackbeard.

- **Đánh thường [Đơn] — Vajra Arrow:** Gây sát thương mức nhẹ lên một địch hợp lệ. Không Xuyên hàng.
- **Nội tại [Hàng] — Guardian Deity of Wano:** Khi Yamato còn sống ở hàng trước, mọi đòn trực tiếp nhắm vào đồng minh hàng trước, kể cả Yamato, bị giảm Crit Rate hiệu dụng mức vừa và giảm Crit Damage phải chịu mức vừa trong phép tính chí mạng (MỚI). Crit Rate không thấp hơn không; hệ số Crit Damage không thấp hơn sát thương đòn không Crit. (Giới hạn: Một aura, không vô hiệu hóa đòn chắc chắn Crit, mất ngay khi Yamato gục hoặc rời hàng trước).
- **S1 [Bản thân] — Kagamiyama:** Tạo Lá Chắn theo HP tối đa Yamato mức vừa và tăng DEF bản thân mức nhẹ trong 2 lượt của Yamato.
- **S2 [Đơn] — Thunder Bagua:** Gây sát thương mức nhẹ lên địch hợp lệ có Crit Rate hiện tại cao nhất, tỷ lệ mạnh giảm Crit Rate mục tiêu mức vừa trong 2 lượt của người nhận. Không Xuyên hàng.
- **Tuyệt kỹ [Hàng] — Namuji Glacier Fang:** Gây sát thương mức nhẹ lên hàng trước địch và tạo Lá Chắn theo HP tối đa Yamato mức vừa cho toàn bộ đồng minh hàng trước trong 2 lượt của từng người nhận. Nếu hàng trước địch trống, đánh hàng còn lại; nếu đồng minh không còn hàng trước, chỉ thực hiện phần tấn công.
- **Ca cần test:** Ultimate chắc chắn Crit của Mihawk → vẫn Crit nếu trúng nhưng Crit Damage bị giảm; địch đánh hàng sau → không chịu aura; Yamato bị đổi xuống hàng sau hoặc gục → aura mất ngay; Crit Rate hiệu dụng xuống dưới không → chặn tại sàn, không tạo xác suất âm.

### 37. Douglas Bullet — UR — Đấu sĩ (kit cũ, chờ thiết kế lại)

Bản sắc: Pháo đài chiến đấu chuyên chống các đợt oanh kích diện rộng và giữ cho tuyến đầu không bị sụp đổ đồng loạt. | Tài nguyên: Không; aura Fortress Formation. | Kết hợp: Oden, Whitebeard. | Yếu trước: Mihawk, Garp.

- **Đánh thường [Đơn] — Monster Fist:** Gây sát thương mức vừa lên một địch hợp lệ. Không Xuyên hàng.
- **Nội tại [Hàng] — Fortress Formation:** Khi Bullet còn sống ở hàng trước, đồng minh hàng trước, kể cả Bullet, nhận giảm sát thương trực tiếp mức vừa từ các hành động được phân loại nhiều mục tiêu, bao gồm đánh hàng, cột, toàn địch và đòn có sát thương lan (MỚI). (Giới hạn: Một aura, không áp dụng với đòn đơn nhiều hit, DoT, phản sát thương hoặc sát thương nhận thay; kiểm tra hiệu lực trước từng hit).
- **S1 [Hàng] [Bản thân] — Catapult:** Gây sát thương mức nhẹ lên hàng trước địch và tạo Lá Chắn theo HP tối đa Bullet mức nhẹ trong 2 lượt của bản thân. Nếu hàng trước địch trống, đánh hàng còn lại.
- **S2 [Bản thân] — Medium Bullet:** Tạo Lá Chắn theo HP tối đa Bullet mức mạnh trong 2 lượt bản thân. Đồng thời tỷ lệ mạnh Khiêu khích địch có Công chính cao nhất trong 1 lượt của mục tiêu. Bỏ qua che chắn khi chọn địch, không gây sát thương trực tiếp. Khiêu khích không phụ thuộc thời hạn Lá Chắn.
- **Tuyệt kỹ [Toàn địch] — Ultimate Fausto:** Gây sát thương mức nhẹ lên toàn địch và tăng DEF mức vừa cho đồng minh hàng trước trong 2 lượt của từng người nhận.
- **Ca cần test:** Đòn lan Whitebeard hoặc Buggy → hưởng giảm sát thương nếu đánh hàng trước; Ashura nhiều hit đơn mục tiêu → không hưởng aura; Bullet gục giữa hành động địch → các hit sau mất bảo vệ; Lá Chắn Medium Bullet bị phá → không phản công và không tự xóa Khiêu khích.

### 38. Scopper Gaban — UR Tier 2 — Đấu sĩ (kit cũ, chờ thiết kế lại)

Bản sắc: Chiến binh hai rìu hướng dẫn đồng đội đọc sơ hở, cải thiện khả năng đánh trúng và chuyển độ chính xác thành sát thương thực tế. | Tài nguyên: Không. | Kết hợp: Mihawk, Zoro. | Yếu trước: Doflamingo, Shanks.

- **Đánh thường [Đơn] — Twin Axe Slash:** Gây sát thương mức nhẹ lên một địch hợp lệ. Không Xuyên hàng.
- **Nội tại [Toàn đội] — Veteran's Guidance:** Khi hành động tấn công trực tiếp của một đồng đội khác có ít nhất một hit bị né, sau hành động tăng Chính xác mức mạnh cho người đó trong 2 lượt của người nhận. Đồng đội khác đang có buff Chính xác từ Gaban được tăng sát thương trực tiếp gây ra mức nhẹ đối với các hit đánh trúng, tính ngoài trần hệ số kỹ năng (MỚI). (Giới hạn: Cấp buff phản ứng 1 lần/hiệp cho toàn đội, không kích hoạt từ đòn phụ, phản công hoặc truy kích; phần thưởng sát thương không cộng dồn).
- **S1 [Toàn đội] — Battle Instinct:** Tăng Chính xác mức vừa cho tối đa 2 đồng đội khác có Công chính cao nhất trong 2 lượt của từng người nhận. Nếu không còn đối tượng có thể nhận buff hữu ích, AI bỏ qua S1.
- **S2 [Đơn] — Twin Axe Cyclone:** Gây sát thương mức nhẹ lên địch hợp lệ có Né tránh cao nhất, tỷ lệ mạnh xóa 1 buff có thể xóa, ưu tiên buff Né tránh. Không Xuyên hàng.
- **Tuyệt kỹ [Toàn đội] — Navigator of the Battlefield:** Tăng Chính xác mức mạnh và Crit Rate mức nhẹ cho toàn đội trong 2 lượt của từng người nhận. Nếu mọi người đã có cả hai buff tương đương hoặc mạnh hơn với thời hạn không ngắn hơn, AI bỏ qua Tuyệt kỹ.
- **Ca cần test:** Zoro bị né nhiều hit trong một hành động → chỉ cấp buff sau hành động một lần; đồng đội mang buff Chính xác của Gaban đánh trúng → hưởng tăng sát thương mức nhẹ; buff Chính xác từ nguồn khác mạnh hơn → dùng mức Chính xác mạnh nhất, phần thưởng sát thương của Gaban không cộng tầng; buff Chính xác của Gaban bị xóa hoặc hết hạn → mất phần thưởng sát thương.

### 39. Luffy Gear 5 — UR — Đấu sĩ

Bản sắc: Đấu sĩ tự do sử dụng sức mạnh Nika để biến những hiệu ứng bất lợi có thể thanh tẩy thành động lực chiến đấu. | Tài nguyên: Không. | Kết hợp: Marco, Ivankov. | Yếu trước: Boa Hancock, Mihawk.

- **Đánh thường [Đơn] — Gomu Gomu no Dawn Pistol:** Gây sát thương mức vừa lên một địch hợp lệ. Không Xuyên hàng.
- **Nội tại [Bản thân] [Thanh tẩy] — Warrior of Liberation:** Đầu hành động tấn công trực tiếp, nếu bản thân đang mang ít nhất 1 debuff có thể thanh tẩy, ngoại trừ khống chế cứng, tăng sát thương trực tiếp gây ra mức vừa cho toàn bộ hành động, tính ngoài trần hệ số kỹ năng. Sau hành động, nếu còn sống, xóa 1 debuff thuộc nhóm này, ưu tiên Câm lặng, Khiêu khích, giảm sát thương gây ra, giảm Công chính, DoT, giảm hồi phục rồi các debuff còn lại (MỚI). (Giới hạn: Thanh tẩy 1 lần/hiệp, không cộng phần thưởng theo số debuff, không kích hoạt từ phản công hoặc đòn phụ).
- **S1 [Đơn] — Gomu Gomu no Mogura Pistol:** Gây sát thương mức vừa lên địch hợp lệ có DEF thấp nhất, bỏ qua DEF mức nhẹ. Không Xuyên hàng.
- **S2 [Hàng] [Bản thân] — Gomu Gomu no Dawn Whip:** Gây sát thương mức vừa lên hàng trước địch, sau hành động tăng Né tránh bản thân mức vừa trong 2 lượt của Luffy. Nếu hàng trước địch trống, đánh hàng còn lại.
- **Tuyệt kỹ [Toàn địch] — Gomu Gomu no Bajrang Gun:** Gây sát thương mức vừa lên toàn địch, áp dụng phần thưởng Warrior of Liberation đã chốt trước hành động.
- **Ca cần test:** Luffy chịu Burn, Poison và Negative → hưởng một phần thưởng sát thương duy nhất, sau hành động chỉ xóa 1 debuff; bị Câm lặng → chỉ đánh thường nhưng vẫn có thể kích hoạt nội tại; bị Hóa đá → vẫn mất lượt, không tự thanh tẩy khống chế cứng; không có debuff hợp lệ đầu hành động nhưng nhận debuff giữa hành động → không cường hóa ngược sát thương.

### 40. Sanji — UR Tier 1 — Đấu sĩ (kit cũ, chờ thiết kế lại)

Bản sắc: Đầu bếp chiến đấu cung cấp dinh dưỡng để đồng đội tự phục hồi thông qua các hành động tấn công chủ động. | Tài nguyên: Attack Cuisine trên đồng minh, tối đa 1 trạng thái/người. | Kết hợp: Zoro, Kizaru. | Yếu trước: Boa Hancock, Magellan.

- **Đánh thường [Đơn] — Collier Strike:** Gây sát thương mức nhẹ lên một địch hợp lệ. Không Xuyên hàng.
- **Nội tại [Tài nguyên] — Attack Cuisine:** Trạng thái Attack Cuisine tồn tại 2 lượt của người nhận. Sau khi người mang trạng thái hoàn thành hành động tấn công trực tiếp gây sát thương lên HP hoặc Lá Chắn địch, nếu còn sống và thiếu HP, tiêu hao trạng thái để hồi máu đơn mức vừa theo MAG của Sanji tại thời điểm cấp trạng thái (MỚI). (Giới hạn: Một lần hồi phục/trạng thái, không kích hoạt từ DoT, phản công, truy kích hoặc hồi máu khác; không cộng dồn khi tái áp dụng).
- **S1 [Đồng đội yếu nhất] [Tài nguyên] — Energy Supplement:** Cấp Attack Cuisine trong 2 lượt của người nhận cho tối đa 2 đồng minh yếu nhất chưa mang trạng thái và có ít nhất một kỹ năng gây sát thương trực tiếp. Nếu không còn người đủ điều kiện, AI bỏ qua S1.
- **S2 [Đơn] [Đồng đội yếu nhất] — Ifrit Jambe: Bœuf Burst:** Gây sát thương mức nhẹ lên một địch hợp lệ và hồi máu đơn mức nhẹ theo MAG Sanji cho đồng minh yếu nhất đang thiếu HP. Không Xuyên hàng.
- **Tuyệt kỹ [Toàn đội] [Tài nguyên] — Attack Cuisine: Full Course:** Hồi máu toàn đội mức nhẹ theo MAG Sanji. Sau hồi máu, cấp Attack Cuisine trong 2 lượt cho tối đa 3 đồng minh yếu nhất có kỹ năng gây sát thương trực tiếp, ưu tiên người chưa có trạng thái. Nếu toàn đội đầy HP và không còn đối tượng có thể nhận Attack Cuisine hữu ích, AI bỏ qua Tuyệt kỹ.
- **Ca cần test:** Zoro sử dụng combo nhiều hit → chỉ tiêu hao một Attack Cuisine; Shirahoshi, Mansherry hoặc Uta không có kỹ năng gây sát thương → không được chọn cấp trạng thái; người nhận đánh trúng nhưng đang đầy HP → giữ trạng thái đến khi đủ điều kiện hoặc hết hạn; Sanji bị hạ gục sau khi cấp trạng thái → Attack Cuisine đã cấp vẫn hoạt động theo MAG đã chốt.

### 41. Shiki — UR Tier 2 — Đấu sĩ (kit cũ, chờ thiết kế lại)

Bản sắc: Pháp sư thao túng địa hình bằng năng lực phiêu nổi, trừng phạt những đội hình đối phương còn đầy đủ hai tuyến. | Tài nguyên: Không. | Kết hợp: Whitebeard, Sabo. | Yếu trước: Sengoku, Jinbei.

- **Đánh thường [Đơn] — Floating Blade:** Gây sát thương mức vừa lên một địch hợp lệ. Không Xuyên hàng.
- **Nội tại [Cột] — Fuwa Fuwa no Mi:** Đầu mỗi hành động tấn công trực tiếp, xác định các cột có đủ địch sống ở cả hàng trước và hàng sau. Tăng sát thương trực tiếp gây ra mức vừa lên các mục tiêu thuộc những cột này, tính ngoài trần hệ số kỹ năng (MỚI). (Giới hạn: Không cộng dồn theo số cột đủ điều kiện, giữ nguyên kết quả xác định trong suốt hành động).
- **S1 [Cột] — Zanpa:** Chọn cột có nhiều địch sống nhất, nếu bằng nhau ưu tiên cột có tổng tỷ lệ HP thấp hơn, sau đó cột có chỉ số nhỏ hơn. Gây sát thương mức vừa với hệ số bằng nhau lên từng mục tiêu trong cột. Không có thuộc tính Xuyên hàng.
- **S2 [Hàng] — Shishi Senjindani:** Gây sát thương mức nhẹ lên hàng địch đông nhất, tỷ lệ mạnh giảm Chính xác mức vừa trong 1 lượt của từng mục tiêu. Nếu hai hàng đông bằng nhau, ưu tiên hàng có tổng tỷ lệ HP thấp hơn, sau đó hàng trước.
- **Tuyệt kỹ [Toàn địch] — Shishi Odoshi: Chimaki:** Gây sát thương mức vừa lên toàn địch, áp dụng phần thưởng Fuwa Fuwa no Mi trên các mục tiêu đủ điều kiện đã xác định đầu hành động.
- **Ca cần test:** Ba cột có cùng số người → chọn theo tổng tỷ lệ HP rồi chỉ số cột; một địch trong cột chết giữa Ultimate → không thay đổi phần thưởng đã chốt của người còn lại; đội hình chỉ có một hàng → không hưởng nội tại nhưng vẫn gây sát thương cơ bản; giảm Chính xác từ S2 hết hạn sau 1 lượt mục tiêu, không kéo dài 2 lượt như giảm SPD của Big Mom.

### 42. Ben Beckman — SP — Hỗ trợ

Bản sắc: Xạ thủ kiểm soát nhịp giao tranh, tước nộ của đối phương và chuyển lợi thế đó cho đồng đội. | Tài nguyên: Không. | Kết hợp: Zoro, Mihawk. | Yếu trước: Kaido, Sengoku.

- **Đánh thường [Đơn] — Rifle Shot:** Gây sát thương mức nhẹ lên một địch hợp lệ. Không Xuyên hàng.
- **Nội tại [Nộ] — Tactical Supremacy:** Khi Beckman thực sự làm giảm nộ của địch, truyền lượng nộ tương ứng với phần đã giảm, tối đa mức vừa, cho một đồng đội khác có Công chính cao nhất nhưng chưa đầy nộ. Xử lý sau toàn bộ hành động, căn cứ tổng nộ thực tế đã giảm (MỚI). (Giới hạn: Truyền nộ 1 lần/hiệp, không truyền cho bản thân, không vượt nộ tối đa của người nhận, không lưu phần nộ dư).
- **S1 [Đơn] [Xuyên hàng] [Nộ] — Suppressing Fire:** Gây sát thương mức nhẹ lên địch có nộ cao nhất, tỷ lệ mạnh giảm nộ mức nhẹ sau khi xử lý nộ mục tiêu nhận từ đòn đánh. Nếu bằng nộ, ưu tiên Công chính cao nhất rồi phá hòa theo mục 3.0.
- **S2 [Đơn] [Xuyên hàng] — Threatening Aim:** Gây sát thương mức nhẹ lên địch có nộ cao nhất, tỷ lệ mạnh giảm Công chính mức vừa trong 2 lượt của mục tiêu. Dùng cùng quy tắc phá hòa với S1.
- **Tuyệt kỹ [Nộ] — Checkmate:** Bỏ qua che chắn, không gây sát thương trực tiếp. Chọn tối đa 2 địch khác nhau có nộ cao nhất, nếu bằng nộ ưu tiên Công chính cao nhất rồi tỷ lệ HP thấp nhất và ô nhỏ nhất. Kiểm tra riêng với tỷ lệ mạnh để giảm nộ mức mạnh và giảm SPD mức nhẹ trong 2 lượt của mục tiêu. Nếu mọi địch đều hết nộ và đã mang debuff giảm SPD từ mức nhẹ trở lên hoặc miễn nhiễm giảm SPD, AI bỏ qua Tuyệt kỹ.
- **Ca cần test:** Địch có ít nộ hơn lượng cần giảm → chỉ truyền phần thực tế đã lấy; Ultimate giảm nộ thành công trên hai người → cộng lượng thực tế đã giảm nhưng chỉ truyền một lần trong giới hạn; mọi đồng đội khác đầy nộ → không truyền cho Beckman; bị Khiêu khích hoặc Chặn đòn → S1 giảm nộ của mục tiêu thực tế sau khi cộng nộ nhận đòn.

### 43. Nami — SSR — Pháp sư

Bản sắc: Pháp sư thời tiết chuyên dự báo khu vực tấn công và duy trì lợi thế thời tiết để cường hóa đòn sét kết thúc của Zeus. | Tài nguyên: Weather Forecast trên một hàng địch, tối đa 1 trạng thái. | Kết hợp: Garp, Sabo. | Yếu trước: Sengoku, Kuma.

- **Đánh thường [Đơn] — Clima-Tact Strike:** Gây sát thương mức vừa lên một địch hợp lệ. Không Xuyên hàng.
- **Nội tại [Tài nguyên] — Weather Forecast:** S1 và Tuyệt kỹ tăng sát thương trực tiếp gây ra mức vừa lên mục tiêu thuộc hàng đang được dự báo, tính ngoài trần hệ số kỹ năng. Chốt điều kiện đầu hành động. S1 không tiêu hao Weather Forecast; chỉ Tuyệt kỹ tiêu hao dự báo sau hành động nếu thực sự gây sát thương lên HP hoặc Lá Chắn của ít nhất một địch thuộc hàng được dự báo (MỚI). (Giới hạn: Một hàng được dự báo, tồn tại trong 2 lượt tiếp theo của Nami, không cộng tầng).
- **S1 [Hàng] — Thunderbolt Tempo:** Gây sát thương mức vừa lên hàng được dự báo mà không tiêu hao Weather Forecast. Nếu không có dự báo hợp lệ, chọn hàng địch đông nhất; bằng nhau thì ưu tiên tổng tỷ lệ HP thấp hơn, sau đó hàng trước.
- **S2 [Hàng] [Tài nguyên] — Cloudy Tempo:** Chọn hàng có nhiều địch sống nhất, nếu bằng nhau ưu tiên hàng có tổng tỷ lệ HP thấp hơn, sau đó hàng trước. Gây sát thương mức nhẹ rồi chắc chắn đặt Weather Forecast lên hàng đó trong 2 lượt tiếp theo của Nami. Đây là hiệu ứng sân gắn với hàng, không kiểm tra Kháng, không thể thanh tẩy và thay thế dự báo cũ.
- **Tuyệt kỹ [Hàng] — Zeus: Thunder Lance Tempo:** Gây sát thương mức vừa lên hàng được dự báo, bỏ qua DEF mức nhẹ và tiêu hao Weather Forecast theo điều kiện nội tại. Nếu không có dự báo hợp lệ, chọn hàng đông địch nhất theo quy tắc của S1.
- **Ca cần test:** S2 đặt dự báo → chính S2 không hưởng phần thưởng; S1 đánh trúng hàng dự báo → hưởng tăng sát thương và giữ dự báo; Tuyệt kỹ đánh trúng và gây sát thương → hưởng cường hóa rồi tiêu hao dự báo; hàng dự báo không còn địch hoặc dự báo hết hạn → chuyển sang hàng hợp lệ mà không hưởng cường hóa.

### 44. Robin — SSR — Khống chế

Bản sắc: Khống chế chiến thuật bằng những cánh tay Hana Hana, hạn chế khả năng đột nhập hàng sau của Sát thủ và làm chậm những đối thủ nguy hiểm. | Tài nguyên: Restraint trên địch, tối đa 1 trạng thái/mục tiêu. | Kết hợp: Sengoku, Kaido. | Yếu trước: Law, Whitebeard.

- **Đánh thường [Đơn] — Dos Fleur:** Gây sát thương mức nhẹ lên một địch hợp lệ. Không Xuyên hàng.
- **Nội tại [Tài nguyên] — Hana Hana no Mi:** Restraint loại bỏ tạm thời thuộc tính Xuyên hàng của những kỹ năng mang đồng thời nhãn [Đơn] và [Xuyên hàng], đồng thời giảm SPD mục tiêu mức nhẹ trong thời hạn trạng thái. Đầu trận, bỏ qua che chắn và có tỷ lệ mạnh áp dụng Restraint trong 1 lượt lên địch có Công chính cao nhất trong số người sở hữu đòn đơn Xuyên hàng (MỚI). (Giới hạn: Áp dụng đầu trận 1 lần/trận, tái áp dụng làm mới thời hạn, không cộng dồn Restraint cùng nguồn, có thể thanh tẩy).
- **S1 [Đơn] [Xuyên hàng] — Clutch:** Gây sát thương mức nhẹ lên địch có Công chính cao nhất trong số người sở hữu đòn đơn Xuyên hàng; nếu không có, chọn địch có Công chính cao nhất. Tỷ lệ mạnh áp dụng Restraint trong 2 lượt của mục tiêu.
- **S2 [Hàng] — Mil Fleur:** Gây sát thương mức nhẹ lên hàng địch đông nhất, tỷ lệ vừa gây Câm lặng trong 1 lượt của từng mục tiêu. Nếu hai hàng đông bằng nhau, ưu tiên tổng tỷ lệ HP thấp hơn, sau đó hàng trước.
- **Tuyệt kỹ [Tài nguyên] — Demonio Fleur: Grand Jacuzzi Clutch:** Bỏ qua che chắn, không gây sát thương trực tiếp. Chọn tối đa 2 địch khác nhau, ưu tiên người sở hữu đòn đơn Xuyên hàng có Công chính cao nhất; nếu không đủ, bổ sung địch có Công chính cao nhất trong số còn lại. Kiểm tra riêng với tỷ lệ mạnh áp dụng Restraint và tỷ lệ vừa giảm DEF mức nhẹ trong 2 lượt của mục tiêu.
- **Ca cần test:** Mihawk chịu Restraint khi Đối Thủ được hàng trước che chắn → phải đánh mục tiêu hợp lệ khác và không tích Quyết Đấu; Shanks dùng S2 đánh cột hoặc Jozu dùng S1 chỉ bỏ qua che chắn → không bị khóa bởi Restraint; đội địch không có đòn đơn Xuyên hàng → Ultimate vẫn áp dụng giảm SPD và giảm DEF lên mục tiêu thay thế; Law thanh tẩy Restraint → đồng thời khôi phục Xuyên hàng và xóa phần giảm SPD của trạng thái.

### 45. Uta — UR Tier 1 — Hồi phục

Bản sắc: Ca sĩ hỗ trợ sinh lực bằng âm nhạc, chuẩn bị trước những lần hồi phục phản ứng để cứu đồng đội vừa sống sót qua đợt tấn công. | Tài nguyên: Encore trên đồng minh, tối đa 1 trạng thái/người. | Kết hợp: Jozu, Whitebeard. | Yếu trước: Akainu, Oden.

- **Đánh thường [Đồng đội yếu nhất] — Healing Melody:** Hồi máu đơn mức nhẹ theo MAG Uta cho đồng minh yếu nhất đang thiếu HP. Không gây sát thương.
- **Nội tại [Tài nguyên] — Voice of Hope:** Encore tồn tại 2 lượt của người nhận. Sau khi hành động tấn công trực tiếp của địch kết thúc, chọn một đồng minh mang Encore đã thực sự mất HP và còn sống, ưu tiên tỷ lệ HP thấp nhất rồi ô nhỏ nhất. Tiêu hao Encore của người đó để hồi máu đơn mức vừa theo MAG Uta tại thời điểm cấp trạng thái (MỚI). (Giới hạn: 1 người/hành động địch, tối đa 2 lần kích hoạt/hiệp cho toàn đội; không kích hoạt từ DoT, phản sát thương hoặc sát thương nhận thay).
- **S1 [Đồng đội yếu nhất] — New Genesis:** Hồi máu đơn mức nhẹ theo MAG Uta cho tối đa 2 đồng minh khác nhau có tỷ lệ HP thấp nhất đang thiếu HP. Nếu tất cả đầy HP, AI bỏ qua S1.
- **S2 [Tài nguyên] — I'm Invincible:** Cấp Encore trong 2 lượt của người nhận cho tối đa 2 đồng minh yếu nhất chưa mang trạng thái. Nếu tất cả đã có Encore, AI bỏ qua S2.
- **Tuyệt kỹ [Toàn đội] [Tài nguyên] — Where the Wind Blows:** Hồi máu toàn đội mức vừa theo MAG Uta. Sau hồi máu, cấp Encore trong 2 lượt cho tối đa 2 đồng minh yếu nhất, ưu tiên người chưa mang trạng thái. Nếu toàn đội đầy HP và không còn đối tượng có thể nhận Encore hữu ích, AI bỏ qua Tuyệt kỹ.
- **Ca cần test:** Combo nhiều hit gây mất HP → chỉ hồi sau khi toàn bộ hành động kết thúc; AoE làm nhiều người mang Encore mất HP → chỉ hồi cho người đủ điều kiện yếu nhất; đồng đội nhận sát thương chí tử → Encore không hồi sinh; Uta gục sau khi cấp Encore → trạng thái đã cấp vẫn hoạt động theo MAG đã chốt, không vượt giới hạn mỗi hiệp.

### 46. Perona — SSR — Khống chế

Bản sắc: Khống chế tinh thần bằng hồn ma tiêu cực, làm suy yếu sát thương trực tiếp của đối phương, đặc biệt hiệu quả trước các đội hình sử dụng nhiều buff hoặc Lá Chắn. | Tài nguyên: Negative trên địch, tối đa 1 trạng thái từ Perona/mục tiêu. | Kết hợp: Jozu, Kuma. | Yếu trước: Law, Mihawk.

- **Đánh thường [Đơn] — Mini Hollow:** Gây sát thương mức nhẹ lên một địch hợp lệ. Không Xuyên hàng.
- **Nội tại [Tài nguyên] — Hollow Hollow Fruit:** Negative giảm sát thương trực tiếp mục tiêu gây ra theo thang tương ứng tại mục 2.2. Khi áp dụng thành công lên địch đang có ít nhất 1 buff tạm thời có thể xóa hoặc Lá Chắn còn hiệu lực, nâng Negative thêm một mức, từ nhẹ lên vừa hoặc từ vừa lên mạnh (MỚI). Điều kiện được kiểm tra ngay tại thời điểm áp dụng, không phụ thuộc loại chỉ số mà buff cường hóa. (Giới hạn: Negative tồn tại 2 lượt mục tiêu, tái áp dụng làm mới thời hạn và giữ mức mạnh hơn, không tự cộng dồn cùng nguồn).
- **S1 [Đơn] [Xuyên hàng] — Negative Hollow:** Gây sát thương mức nhẹ lên địch có Công chính cao nhất, ưu tiên người đang có buff tạm thời có thể xóa hoặc Lá Chắn. Tỷ lệ mạnh áp dụng Negative mức vừa trong 2 lượt của mục tiêu.
- **S2 [Hàng] — Hollow Parade:** Gây sát thương mức nhẹ lên hàng có nhiều địch đang mang buff tạm thời có thể xóa hoặc Lá Chắn nhất, tỷ lệ vừa áp dụng Negative mức nhẹ trong 2 lượt của từng mục tiêu. Nếu bằng nhau, ưu tiên hàng đông địch hơn, sau đó tổng tỷ lệ HP thấp hơn rồi hàng trước.
- **Tuyệt kỹ [Tài nguyên] — Negative Kingdom:** Bỏ qua che chắn, không gây sát thương trực tiếp. Chọn tối đa 2 địch khác nhau có Công chính cao nhất, ưu tiên người đang có buff tạm thời có thể xóa hoặc Lá Chắn. Kiểm tra riêng với tỷ lệ mạnh áp dụng Negative mức vừa trong 2 lượt và tỷ lệ vừa giảm Chính xác mức vừa trong 1 lượt của mục tiêu.
- **Ca cần test:** Địch chỉ có buff DEF, SPD, Kháng hoặc Lá Chắn → vẫn đủ điều kiện nâng Negative; nội tại vĩnh viễn không thể xóa của Mihawk → không đủ điều kiện nâng mức; buff hoặc Lá Chắn biến mất sau khi Negative được áp dụng → giữ nguyên mức Negative đến khi hết hạn hoặc bị thanh tẩy; DoT của địch không bị Negative giảm sát thương và địch vẫn hành động bình thường.

### 47. Katakuri — SP — Sát thủ

Bản sắc: Sát thủ sử dụng Haki Quan Sát để săn những đối thủ sắp hành động, phủ đầu mục tiêu đầy nộ mà không vô tình đẩy nhanh Tuyệt kỹ của họ. | Tài nguyên: Không. | Kết hợp: Dragon, Garp. | Yếu trước: Kaido, Jozu.

- **Đánh thường [Đơn] [Xuyên hàng] — Mochi Thrust:** Gây sát thương mức vừa lên mục tiêu dự đoán.
- **Nội tại [Bản thân] — Future Sight:** Trước mỗi hành động tấn công, chọn địch chưa hành động trong hiệp có nộ cao nhất làm mục tiêu dự đoán; nếu không còn người chưa hành động, chọn địch có nộ cao nhất. Bằng nộ thì ưu tiên Công chính cao nhất, sau đó tỷ lệ HP thấp nhất và ô nhỏ nhất. Sau khi xử lý Khiêu khích và Chặn đòn, chốt trạng thái của mục tiêu thực tế: nếu chưa hành động trong hiệp, tăng Crit Rate mức vừa; nếu đã đầy nộ, tăng sát thương trực tiếp gây ra mức vừa ngoài trần hệ số kỹ năng. Hai điều kiện độc lập và được giữ nguyên trong cả hành động (MỚI). (Giới hạn: Không tích tầng, không tạo lượt bổ sung, không kích hoạt từ phản công).
- **S1 [Đơn] [Xuyên hàng] — Mochi Blade:** Gây sát thương mức vừa lên mục tiêu dự đoán, bỏ qua DEF mức nhẹ.
- **S2 [Đơn] [Xuyên hàng] — Peerless Donuts:** Gây sát thương mức vừa chia đều thành 2 hit lên mục tiêu dự đoán. Nếu mục tiêu thực tế chưa hành động trong hiệp tại thời điểm chốt Future Sight, cả hai hit không cấp nộ do bị đánh cho mục tiêu đó. Không ngăn các nguồn nộ khác và không chuyển mục tiêu giữa chuỗi.
- **Tuyệt kỹ [Đơn] [Xuyên hàng] — Buzz Cut Mochi:** Gây sát thương mức vừa lên mục tiêu dự đoán, bỏ qua DEF mức vừa.
- **Ca cần test:** Địch chưa hành động và đang đầy nộ → hưởng cả hai phần thưởng Future Sight; S2 đánh địch chưa hành động → không cấp nộ từ cả hai hit; S2 đánh địch đã hành động → cấp nộ theo luật thông thường, không cường hóa ngược nếu hit đầu khiến địch đầy nộ; Kaido Khiêu khích hoặc Jozu Chặn đòn → tính lại mục tiêu thực tế trước khi chốt các điều kiện cường hóa và ngăn cấp nộ.

### 48. Eustass Kid — SP — Khống chế

Bản sắc: Khống chế vị trí bằng từ trường, phá vỡ lớp che chắn của đội địch rồi tiếp tục gây áp lực lên những cột có Công chính cao. | Tài nguyên: Quyền hoán đổi Magnetic Assign, tối đa 1 lần thành công/trận. | Kết hợp: Roger, Mihawk. | Yếu trước: Jozu, Sengoku.

- **Đánh thường [Đơn] — Punk Fist:** Gây sát thương mức nhẹ lên một địch hợp lệ. Không Xuyên hàng.
- **Nội tại [Cột] — Jiki Jiki no Mi:** Khi Magnetic Assign hoán đổi vị trí thành công, địch bị kéo từ hàng sau lên hàng trước nhận giảm DEF mức vừa trong 2 lượt của mục tiêu, không kiểm tra Kháng lần thứ hai. (Giới hạn: Chỉ gắn với lần hoán đổi thành công duy nhất trong trận, không kích hoạt từ nhánh sát thương thay thế của S2, không khôi phục quyền khi hồi sinh).
- **S1 [Cột] — Punk Gibson:** Gây sát thương mức nhẹ lên cột đông địch nhất, tỷ lệ mạnh giảm SPD mức nhẹ trong 2 lượt của từng mục tiêu. Nếu bằng nhau, ưu tiên tổng tỷ lệ HP thấp hơn, sau đó cột có chỉ số nhỏ hơn.
- **S2 [Cột] — Magnetic Assign:** Khi chưa sử dụng thành công quyền hoán đổi, chọn cột có đủ 2 địch sống và người hàng sau có Công chính cao hơn người hàng trước. Ưu tiên cột có người hàng sau sở hữu Công chính cao nhất, nếu bằng nhau chọn cột có chỉ số nhỏ hơn. Bỏ qua che chắn, không gây sát thương trực tiếp; kiểm tra hiệu ứng tỷ lệ mạnh với Kháng của người hàng sau để hoán đổi ngay hai vị trí và cập nhật các aura theo hàng (MỚI). Thành công thì tiêu hao quyền hoán đổi; thất bại vẫn vào hồi chiêu nhưng giữ quyền. Nếu chưa dùng quyền và không có cột hợp lệ, AI bỏ qua S2. Sau khi đã hoán đổi thành công, S2 chuyển sang gây sát thương mức nhẹ lên cột có tổng Công chính cao nhất, tỷ lệ mạnh giảm DEF mức nhẹ trong 2 lượt của từng mục tiêu; bằng nhau thì ưu tiên tổng tỷ lệ HP thấp hơn rồi chỉ số cột nhỏ hơn.
- **Tuyệt kỹ [Cột] — Damned Punk:** Gây sát thương mức nhẹ lên cột có tổng Công chính cao nhất, tỷ lệ mạnh gây Câm lặng trong 1 lượt của từng mục tiêu. Bằng nhau thì ưu tiên tổng tỷ lệ HP thấp hơn rồi chỉ số cột nhỏ hơn.
- **Ca cần test:** Hoán đổi thành công → giữ nguyên HP, nộ, buff, debuff, hồi chiêu và trạng thái đã hành động theo ID nhân vật, cập nhật aura ngay; người hàng sau Kháng hiệu ứng → không đổi ô, vẫn vào hồi chiêu và giữ quyền; S2 sau khi đã hoán đổi thành công → gây sát thương cột và giảm DEF thay vì tiếp tục đổi ô; đội địch chỉ có một hàng và Kid chưa dùng quyền → bỏ qua S2, nhưng nếu đã dùng quyền thì nhánh sát thương thay thế vẫn hoạt động.

## 4. Các đợt test

| Đợt | Câu hỏi | Cách đo | Đạt khi |
|---|---|---|---|
| T0 Tĩnh | Mô tả và dữ liệu có khớp, có đụng trần không? | `skill_alignment_test` | Không lệch |
| T1 Cơ chế | Từng câu mô tả có xảy ra đúng không? | Mỗi người một bộ ca: kích hoạt, giới hạn, bị né, bị Khiêu khích, bị Chặn đòn, gục giữa chừng, bị thanh tẩy | Đúng 100% |
| T2 Cô lập | Riêng bộ kỹ năng đáng giá bao nhiêu? | 6v6 ngẫu nhiên với chỉ số chuẩn, 12.000 trận (sai số khoảng ±1,5 điểm) | Cách mục tiêu bậc ≤5 điểm |
| T3 Đội hình | Có tổ hợp nào phá game? | 2–3 người cùng vai trò, đội không Hồi phục, đội không Tiên phong, các cặp "kết hợp" | Không tổ hợp nào quá 65% |
| T4 Khắc chế | "Yếu trước" có thật không? | Đặt đúng người khắc chế vào đội địch, so với đội địch trung bình | Tụt ít nhất 3 điểm |
| T5 Dời mức | Con số nào nhạy nhất? | Dời từng mức ±1, đo lại T2 | Biết 2–3 nút chỉnh mỗi người |
| T6 Chỉ số thật | Khi trả lại chỉ số riêng và có sao, trang bị? | 6v6, 3v3 và các ải | UR 55–60%, SP 45–50%, SSR 38–42% |

### 4.1 Tổ hợp phải thử ở T3

| Tổ hợp cần kiểm thử | Rủi ro | Giới hạn và kết quả mong đợi |
| --- | --- | --- |
| **Dragon + Kizaru + Mihawk/Zoro** | Tăng SPD và truyền nộ khiến hàng sau địch bị tiêu diệt quá sớm, Ultimate xuất hiện liên tục. | Không truyền nộ cho bản thân Dragon, không tạo lượt bổ sung. Kiểm tra buff SPD, thứ tự hành động và tần suất Ultimate. |
| **Aokiji + Boa + Doflamingo + Rayleigh** | Chuỗi Đóng băng, Hóa đá, Câm lặng và Hỗn Loạn khiến đối phương không thể chơi. | Kháng chỉ kiểm tra khi áp từng tầng Chill, không kiểm tra lại lúc chuyển thành Đóng băng. Không kéo dài khống chế trên mục tiêu đang Đóng băng. Câm lặng chỉ khóa kỹ năng, không phải mất lượt. Kiểm tra các bộ chọn mục tiêu chưa hành động, bộ đếm thất bại và chuyển Chill thành Đóng băng (MỚI). |
| **Ace + Sabo + Akainu** | Burn, kích nổ và Hành Quyết tạo sát thương dây chuyền quá mạnh. | Kích nổ phải tiêu hao lượt Burn, không tạo tick miễn phí; Magma không bị Ace kích nổ. Hành Quyết chỉ xảy ra một lần sau đòn đơn hợp lệ. |
| **Sabo + Garp + Oden + Mihawk** | Debuff DEF cộng dồn, xuyên giáp, Broken Guard và Quyết Đấu khuếch đại sát thương vượt khả năng chống chịu. | DEF hiệu dụng không được âm; các kênh tăng sát thương cần kiểm tra riêng. Đặc biệt kiểm thử Mihawk đủ tầng Quyết Đấu khi tấn công địch chịu nhiều debuff. |
| **Marco + Mansherry + Sengoku/Jinbei/Jozu** | Hồi sinh, hồi phục liên tục, gánh đòn và giảm sát thương khiến đội hai Hồi phục gần như bất tử. | Không tái tạo chống chí tử sau hồi sinh; Marco không vừa hồi sinh vừa hồi toàn đội; HoT cùng nguồn không cộng chồng. Kiểm tra thời lượng trận và hiệu quả khắc chế từ giảm hồi phục. |
| **Magellan + Reiju + Doflamingo** | Poison toàn đội, Gương Độc và Awakening Thread kích hoạt chéo quá nhiều lần. | Giới hạn tầng Poison, giới hạn tích tài nguyên theo hiệp, xác định đúng chủ sở hữu DoT. |
| **Dragon + Roger + Katakuri + Gaban** | Tăng SPD, Chính xác và sát thương phủ đầu khiến đối phương bị hạ gục trước khi hành động. | Không cộng chồng buff cùng chỉ số; kiểm tra tỷ lệ tử trận trước lượt đầu tiên và khả năng bảo vệ của Jozu, Kaido. |
| **Kid + Roger + Garp** | Kéo DPS ra hàng trước rồi dồn sát thương ngay lập tức, làm mất giá trị đội hình phòng thủ. | Magnetic Assign chỉ thành công một lần/trận, chịu Kháng; không thay đổi lượt đã lên lịch, không vô hiệu Chặn đòn. |
| **Yamato + Bullet + Sengoku + Jinbei** | Aura chống Crit, chống AoE, Hộ vệ và hóa giải sát thương khiến tuyến đầu quá cứng. | Tính riêng từng lớp giảm sát thương; kiểm tra khả năng xuyên thủng bằng Mihawk, Garp và DoT của Magellan. |
| **Sanji + Uta + Marco/Mansherry** | Hồi phục sau khi đánh, sau khi bị đánh và đầu lượt kết hợp thành vòng hồi máu liên tục. | Hồi phục không kích hoạt hồi phục khác; không cứu người đã chết; duy trì giới hạn Attack Cuisine và Encore, kiểm tra khả năng khắc chế của Akainu và Magellan. |
| **Beckman + Kuma + Doflamingo + Katakuri** | Giảm nộ, Câm lặng và săn mục tiêu đầy nộ khiến DPS địch gần như không thể tung Ultimate. | Giữ giới hạn truyền nộ, không tạo lượt mới, Câm lặng không làm mất nộ. Đo số Ultimate trung bình của đội bị khống chế. |
| **Perona + Jinbei + Shanks + Robin** | Debuff giảm Công, giảm sát thương gây ra và vô hiệu Xuyên hàng kết hợp khiến đội Sát thủ mất toàn bộ chức năng. | Negative không tự cộng dồn cùng nguồn; Restraint chỉ hạn chế đòn đơn Xuyên hàng; thanh tẩy phải khôi phục đầy đủ khả năng chiến đấu. |

**Năm đội hoàn chỉnh và đội khắc chế** (T3 đo đội mạnh với đội ngẫu nhiên, T4 đo với đội khắc chế):

| Đội cần thử | Đội khắc chế dự đoán |
| --- | --- |
| **Phủ đầu:** Dragon, Ivankov, Kid, Roger, Shanks, Katakuri | Sengoku, Jozu, Yamato, Robin, Perona, Shirahoshi |
| **Pháo đài:** Sengoku, Bullet, Jinbei, Marco, Shirahoshi, Whitebeard | Garp, Blackbeard, Magellan, Oden, Akainu, Law |
| **Đốt:** Akainu, Sabo, Ace, Big Mom, Garp, Dragon | Reiju, Law, Marco, Kaido, Jinbei, Beckman |
| **Khóa và rút nộ:** Aokiji, Boa, Doflamingo, Beckman, Kuma, Magellan | Shirahoshi, Law, Ivankov, Reiju, Sengoku, Mihawk |
| **Phá giáp, hồi máu hai pha:** Garp, Oden, Mihawk, Sabo, Sanji, Uta | Kaido, Jozu, Rayleigh, Magellan, Boa, Perona |

### 4.2 Điều kiện dùng kỹ năng cần thử

Luật "sẵn sàng là dùng" có thể phí chiêu ở các trường hợp dưới. Đây là **giả thuyết**: ở T2 chạy từng người hai lần, có và không có điều kiện, chỉ giữ điều kiện nào làm tăng tỉ lệ thắng (giữ chiêu quá lâu cũng là phí).

| Nhân vật | Kỹ năng | Điều kiện thử |
| --- | --- | --- |
| Marco | Tuyệt kỹ | Có đồng đội đã gục và còn quyền hồi sinh, hoặc một người dưới 35% HP, hoặc ít nhất nửa số người còn sống dưới 60% HP |
| Shirahoshi | Tuyệt kỹ | Có đồng đội bị khống chế cứng, hoặc một người dưới 40% HP, hoặc HP trung bình cả đội dưới 70% |
| Ace | Tuyệt kỹ | Ít nhất 1 địch đang Burn, hoặc S2 đang hồi |
| Aokiji | Tuyệt kỹ | Ít nhất nửa số địch còn sống không Đóng băng và không miễn nhiễm |
| Sabo | S2 | Ít nhất 1 địch đang Burn hoặc Magma Scorch, hoặc S1 đang hồi |
| Nami | Tuyệt kỹ | Đã có Weather Forecast, hoặc S2 đang hồi |
| Katakuri | Tuyệt kỹ | Còn địch chưa hành động trong hiệp |

Đã loại ở bước phản biện (giữ chiêu hại hơn lợi): Blackbeard chờ địch có Lá Chắn, Law chờ đủ 2 người dính hiệu ứng, Chopper và Vivi chờ đồng đội mất máu. Mọi điều kiện còn lại phải có lối thoát khi trận chỉ còn ít người, để không kẹt nộ.

### 4.3 Ca biên giữa hai nhân vật (thêm vào T1)

| Tình huống | Kết quả đúng |
| --- | --- |
| Akainu Hành Quyết Whitebeard chưa dùng Chống chí tử | Whitebeard còn 1 HP và có Lá Chắn |
| Mihawk đánh Đối Thủ, Jozu Chặn đòn | Không nhận tầng Quyết Đấu, không hưởng phần cộng của Quyết Đấu |
| Đồng đội hàng sau dưới 40% HP trúng đòn, có cả Jinbei và Sengoku | Jinbei giảm trước, Sengoku gánh phần còn lại |
| Kaido Khiêu khích, đồng đội Kaido có Lá Chắn lớn hơn, Garp dùng S2 | Vẫn đánh Kaido |
| Kuma có cả Paw Pad và Lá Chắn | Paw Pad xử lý trước Lá Chắn, Pain Bubble tính theo phần đã hóa giải |
| Law chuyển debuff sang địch đang miễn nhiễm | Đồng đội vẫn được xóa, địch không nhận |
| Reiju hấp thụ tầng Poison cuối trước khi phát tác | Không có sát thương, Magellan không nhận Venom Core từ tầng đó |
| Big Mom và Sabo cùng gây Burn một địch | Engine chỉ giữ **một** Burn (số lớn hơn), Ace kích nổ đúng một lượt |
| Oden tự trừ HP xuống dưới 40% | Nội tại của Vivi và Chopper không kích hoạt |
| Aokiji đủ 3 Chill thành Đóng băng | Shirahoshi nhận 1 Sea King's Oath ở lúc Đóng băng, không nhận ở từng tầng Chill |
| Boa dùng Hóa đá nhưng đòn bị né | Không tăng Petrification Mastery |
| Sengoku tạo Lá Chắn cho người bị Blackbeard giảm hiệu quả Lá Chắn | Giảm theo người nhận, không theo Sengoku |
| Giọt Lệ Tiên hồi cho người bị Magellan giảm hồi phục | Giảm trước khi cộng HP |
| Zoro truy kích sang Rayleigh | Chuỗi truy kích là hành động riêng, tốn 1 Haki Quan Sát |
| Kid đổi ô người đang là Đối Thủ của Mihawk | Đối Thủ theo nhân vật, không theo ô |
| Robin đặt Restraint lên Katakuri, hàng trước còn người | Katakuri phải đánh hàng trước; thanh tẩy xong thì Xuyên hàng trở lại |

Chưa chắc, cần quyết khi viết ca test: Zoro bị Hỗn Loạn chém đồng đội có được tích Kiếm Ý không.

### 4.4 Lệnh chạy

Lệnh T2:

```
"$GODOT" --headless --path . res://tools/balance_report.tscn -- --team-size=6 --no-duel --battles=12000 --standard-stats
```

### 4.5 Thứ tự viết code

Đã có bản nháp: `zoro`, `shanks`, `mihawk`, `rayleigh`, `buggy`, `akainu`, `kizaru`. 41 người còn lại chia theo cơ chế engine dùng chung:

| Đợt | Nhân vật | Cơ chế engine dùng chung |
| --- | --- | --- |
| 1 | `kaido`, `sengoku`, `jozu`, `jinbei`, `kuma`, `whitebeard`, `garp`, `oden` | Đã có kit trong game, chuyển sang bản nháp theo khung |
| 2 | `big_mom`, `ace`, `sabo`, `enel`, `magellan`, `reiju` | Chủ nguồn của từng DoT, kích nổ sớm, móc đầu hiệp chạy trước tick DoT |
| 3 | `sanji`, `uta`, `mansherry`, `marco`, `chopper`, `vivi`, `gaban` | Móc sau hành động của đồng minh và của địch, trạng thái hồi máu chờ kích hoạt, hồi sinh |
| 4 | `aokiji`, `boa_hancock`, `katakuri`, `shirahoshi`, `doflamingo`, `beckman`, `dragon` | Cờ chưa hành động trong hiệp, sự kiện dính khống chế cứng, lượng nộ thực tế đã trừ |
| 5 | `ivankov`, `perona`, `luffy_gear5`, `law`, `blackbeard`, `robin` | Phân loại buff và debuff, chuyển debuff, khóa Xuyên hàng |
| 6 | `yamato`, `bullet`, `kid`, `shiki`, `nami`, `xebec`, `roger` | Aura theo hàng, đổi ô, hiệu ứng sân gắn vào hàng, điều kiện theo trạng thái trận |
