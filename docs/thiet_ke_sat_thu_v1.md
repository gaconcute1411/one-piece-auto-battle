# Thiết kế kỹ năng nhóm Sát thủ (10–15/33) – V1.0, chờ duyệt

Soạn cùng ChatGPT trong đoạn chat "Thiết kế cơ chế nhân vật" ngày 14/12/2026, đã đối chiếu với `battle.gd`.
**Chưa đưa vào game và chưa đo tỉ lệ thắng.** Chỉ số gốc (HP, Công, DEF, SPD...) giữ nguyên.

## 1. Tóm tắt

| Nhân vật | Lối chơi | Tài nguyên | Yếu trước | 6v6 hiện tại | Mục tiêu |
|---|---|---|---|---|---|
| Shanks (UR) | Làm yếu cả đội địch, đánh mạnh hơn vào người đang bị áp chế | Uy Áp (trên địch) | Kaido, Sengoku | 60,8% | 55–60% |
| Mihawk (UR) | Khóa một Đối Thủ, càng đánh càng đau | Quyết Đấu, 3 tầng | Kaido, Jozu, Kuma | 54,0% | 55–60% |
| Rayleigh (UR) | Đọc trước đòn đơn rồi phản công | Haki Quan Sát, 2 tầng | Whitebeard, Garp, Oden | 56,2% | 55–60% |
| Buggy (UR) | Né, phản công, gây nhiễu | Tách Rời, 1 lần/hiệp | Oden, Whitebeard, đòn phép | 56,7% | 55–60% |
| Akainu (UR) | Gieo dung nham rồi hành quyết | Magma Scorch (trên địch) | Kaido, Sengoku, Zoro | 52,5% | 55–60% |
| Kizaru (SP) | Nhanh hơn thì chí mạng hơn, săn hàng sau | Chênh lệch SPD | Jozu, Kaido, Jinbei | 42,3% | 45–50% |

## 2. Quy ước chung

- Hệ số ghi **trước** hệ số bậc (UR ×1,22, SP ×1,08). Engine chặn trần mỗi hit sau hệ số bậc: S1 150%, S2 210%, đánh thường và Tuyệt kỹ 420%. Mọi số dưới đây đều nằm trong trần.
- "Tăng X% sát thương gây ra" là kênh riêng, không tính vào trần.
- **Công cao nhất**: so chỉ số chính của từng người (ATK hoặc MAG). Bằng nhau thì chọn tỉ lệ HP thấp hơn, rồi ô nhỏ hơn. Không dùng `enemy_high_atk` có sẵn vì nó chỉ so ATK, nên bỏ qua mọi Pháp sư.
- **HP hiện tại thấp nhất**: so lượng HP, không phải tỉ lệ. Bằng nhau thì chọn ô nhỏ hơn.
- Đòn toàn bộ địch từ 5 mục tiêu: ×0,62, hoặc ×0,48 nếu kèm hiệu ứng xấu.
- Tỉ lệ hiệu ứng là tỉ lệ gốc, còn cộng Chính xác và trừ Kháng (5–95%).
- Khiêu khích ép mọi đòn đơn mục tiêu, kể cả đòn xuyên hàng. Phản công là đòn phụ, không kích hoạt nội tại.

## 3. Bộ kỹ năng

### Shanks — UR — Sát thủ
Bản sắc: áp chế bằng Haki Bá Vương, đánh mạnh hơn vào kẻ chịu Uy Áp, tạo sóng xung kích khi kết liễu.
Kết hợp: Whitebeard bào máu cả đội địch, Garp phá phòng thủ.

- Đánh thường — Gryphon Slash: địch HP hiện tại thấp nhất trong tầm. Xuyên hàng: không. 90% ATK, tăng 15 điểm % Tỉ lệ chí mạng bản thân trong 1 lượt.
- Nội tại — Conqueror's Dominance: đầu trận 90% tỉ lệ đặt **Uy Áp** lên mỗi địch trong 2 lượt (giảm 8% ATK và MAG). Shanks gây thêm 10% sát thương lên kẻ đang chịu Uy Áp. (Giới hạn: đầu trận một lần)
- S1 — Conqueror's Pressure (hồi 2): địch có Công cao nhất. Xuyên hàng: có. 120% ATK, 85% tỉ lệ đặt Uy Áp 2 lượt.
- S2 — Haki Flash (hồi 3): cả cột có nhiều kẻ chịu Uy Áp nhất. Xuyên hàng: có. 170% ATK mỗi mục tiêu.
- Tuyệt kỹ — Divine Departure: địch HP hiện tại thấp nhất. Xuyên hàng: nhát chính có, sóng lan không. 310% ATK, bỏ qua 30% DEF. Nếu hạ gục, sóng xung kích gây 100% ATK lên mọi địch còn lại. (Một lần mỗi Tuyệt kỹ)

Trường hợp biên:
- Uy Áp không tự cộng dồn, áp lại thì làm mới thời hạn; có thể bị thanh tẩy.
- Số kẻ chịu Uy Áp bằng nhau thì chọn cột đông hơn, rồi cột có chỉ số nhỏ hơn.
- Địch sống sót nhờ chống chí tử thì không phát sóng. Sóng không tạo thêm sóng.

### Mihawk — UR — Sát thủ
Bản sắc: khóa một Đối Thủ để quyết đấu, mỗi hành động trúng lại mạnh thêm. Không gây hiệu ứng xấu.
Kết hợp: Garp giảm DEF, Jozu che chắn. Mạnh trước đội dựa vào một người gây sát thương chính.

- Đánh thường — Kokuto Yoru: Đối Thủ. Xuyên hàng: có. 100% ATK.
- Nội tại — Greatest Swordsman: đầu trận chọn địch có Công cao nhất làm **Đối Thủ**. Mỗi hành động đánh trúng Đối Thủ nhận 1 tầng Quyết Đấu; mỗi tầng tăng 8% sát thương gây ra lên riêng Đối Thủ. Tự tay hạ Đối Thủ thì giữ lại 1 tầng và nhận 25 nộ. (Giới hạn: 3 tầng, 1 tầng/hành động, nhận nộ 1 lần/hiệp)
- S1 — Yoru Slash (hồi 2): Đối Thủ. Xuyên hàng: có. 122% ATK, tăng 50% sát thương lên Lá Chắn.
- S2 — Duelist's Focus (hồi 3): Đối Thủ. Xuyên hàng: có. 172% ATK, bỏ qua 35% DEF.
- Tuyệt kỹ — Hawk Eye's Judgement: Đối Thủ. Xuyên hàng: có. 344% ATK, bỏ qua 40% DEF, chắc chắn chí mạng nếu trúng.

Trường hợp biên:
- Đối Thủ là dữ liệu riêng của Mihawk, không phải hiệu ứng xấu nên không thanh tẩy được.
- Bị Khiêu khích hoặc Chặn đòn: không tích tầng và không được cộng 8%, nhưng giữ nguyên tầng đang có.
- Đồng đội hạ Đối Thủ: chọn người mới, số tầng về 0.
- Tầng mới cộng sau hành động, không tính cho chính đòn vừa đánh.

### Rayleigh — UR — Sát thủ
Bản sắc: đọc trước đòn đánh, giảm sát thương, phản kích và khống chế người nguy hiểm nhất.
Kết hợp: Jinbei giảm sát thương khi thấp máu, Whitebeard tạo mục tiêu trọng thương.

- Đánh thường — Sword of the Dark King: địch HP hiện tại thấp nhất trong tầm. Xuyên hàng: không. 90% ATK.
- Nội tại — Dark King's Haki: mọi đòn bỏ qua 15% DEF. Bắt đầu với 1 tầng **Haki Quan Sát**. Khi bị một hành động đơn mục tiêu nhắm vào, tiêu 1 tầng để giảm 50% sát thương của cả hành động đó, rồi phản công 65% ATK (xuyên hàng). (Giới hạn: 2 tầng, 1 lần/hiệp)
- S1 — Advanced Armament Haki (hồi 2): địch có Công cao nhất. Xuyên hàng: có. 122% ATK, nhận 1 tầng Haki Quan Sát nếu trúng.
- S2 — Conqueror's Haki (hồi 3): địch có Công cao nhất. Xuyên hàng: có. 150% ATK, 65% tỉ lệ Choáng 1 lượt.
- Tuyệt kỹ — Dark King: Haki Severance: địch HP hiện tại thấp nhất. Xuyên hàng: có. 340% ATK, bỏ qua **tổng cộng** 30% DEF. Chắc chắn chí mạng nếu mục tiêu dưới 40% HP trước đòn.

Trường hợp biên:
- Một tầng che cả chuỗi hit, kể cả Ashura của Zoro.
- Né được đòn thì không tốn tầng. Không kích hoạt với đòn diện rộng, sát thương theo thời gian, phản công hoặc khi đang mất lượt.
- Phản công diễn ra sau khi hành động của địch kết thúc, nếu Rayleigh còn sống.

### Buggy — UR — Sát thủ
Bản sắc: né tránh, tách cơ thể, phản công bất ngờ và gây hỗn loạn bằng giảm Chính xác.
Kết hợp: giảm Chính xác có lợi nhất cho người có Né tránh (Buggy, Enel, Kizaru), đồng thời giảm khả năng gây hiệu ứng của địch.

- Đánh thường — Bara Bara Hands: địch HP hiện tại thấp nhất. Xuyên hàng: có. 90% ATK.
- Nội tại — Bara Bara Body: tăng 20 điểm % Né tránh. **Tách Rời**: giảm 20% sát thương của hành động đơn mục tiêu dùng ATK đầu tiên trúng Buggy mỗi hiệp. Né được một đòn thì phản công 80% ATK (xuyên hàng). (Giới hạn: Tách Rời 1 lần/hiệp, phản công 1 lần/hiệp)
- S1 — Bara Bara Festival (hồi 2): hai địch HP hiện tại thấp nhất. Xuyên hàng: có. 110% ATK mỗi người, 70% tỉ lệ giảm 12 điểm % Chính xác 1 lượt.
- S2 — Bara Bara Cannon (hồi 3): địch HP hiện tại thấp nhất trong tầm, lan sang hai người liền kề cùng hàng. Xuyên hàng: không. 150% ATK mục tiêu chính, 70% ATK mỗi người bị lan.
- Tuyệt kỹ — Muggy Ball: Great Chaos: toàn bộ địch. Xuyên hàng: không. 210% ATK, 65% tỉ lệ giảm 15 điểm % Chính xác 1 lượt.

Trường hợp biên:
- Tách Rời không giảm đòn phép, đòn diện rộng, sát thương theo thời gian hoặc phản công. Né hoàn toàn thì không tốn lượt Tách Rời.
- S1 không đánh hai lần vào một người khi chỉ còn một địch.

### Akainu — UR — Sát thủ
Bản sắc: gieo Magma Scorch rồi kết liễu kẻ đã suy yếu.
Kết hợp: Burn của Ace và Sabo kích hoạt xuyên giáp của Meigo; Oden giảm hồi máu; Whitebeard bào máu.

- Đánh thường — Magma Fist: địch có tỉ lệ HP thấp nhất. Xuyên hàng: có. 90% MAG, 60% tỉ lệ gây Magma Scorch 2 lượt.
- Nội tại — Absolute Justice: Magma Scorch gây 5% HP tối đa mỗi lượt (không quá 70% MAG). Sau một đòn đơn mục tiêu, nếu mục tiêu đang chịu Magma Scorch và còn không quá 10% HP thì bị **Hành Quyết**. (Giới hạn: 1 lần/hành động)
- S1 — Inugami Guren (hồi 2): hàng trước, hết hàng trước thì hàng còn sống. Xuyên hàng: không. 122% MAG, 80% tỉ lệ gây Magma Scorch 2 lượt.
- S2 — Meigo (hồi 3): địch đang chịu Magma Scorch hoặc Burn có tỉ lệ HP thấp nhất; không có thì địch tỉ lệ HP thấp nhất. Xuyên hàng: có. 172% MAG, bỏ qua 25% DEF nếu mục tiêu đang chịu Magma Scorch hoặc Burn.
- Tuyệt kỹ — Ryusei Kazan: toàn bộ địch. Xuyên hàng: không. 210% MAG, 85% tỉ lệ gây Magma Scorch 2 lượt.

Trường hợp biên:
- Magma Scorch không cộng dồn, áp lại thì làm mới. Chỉ có Burn thì không đủ điều kiện Hành Quyết.
- Hành Quyết bỏ qua Lá Chắn nhưng vẫn qua chống chí tử của Whitebeard và Zoro. Nếu đòn chính đã kích hoạt chống chí tử thì không Hành Quyết tiếp trong hành động đó.
- Đòn diện rộng, sát thương theo thời gian và phản công không Hành Quyết.

### Kizaru — SP — Sát thủ
Bản sắc: chọn con mồi ở hàng sau từ đầu hiệp, đổi lợi thế SPD thành chí mạng.
Kết hợp: Dragon và Vivi tăng SPD, Kuma và Dragon làm chậm địch, Buggy giảm Chính xác địch.

- Đánh thường — Laser Beam: mục tiêu săn đuổi. Xuyên hàng: có. 110% ATK.
- Nội tại — Speed is Weight: tăng 12% SPD. Mỗi 10 SPD cao hơn mục tiêu cho thêm 4 điểm % Tỉ lệ chí mạng và 8 điểm % Sát thương chí mạng khi đánh mục tiêu đó. Đầu mỗi hiệp chọn địch hàng sau có HP hiện tại thấp nhất làm **mục tiêu săn đuổi**. Tự tay hạ địch thì nhận 15 nộ. (Giới hạn: +20 và +40 điểm %, nhận nộ 1 lần/hiệp)
- S1 — Yata no Kagami (hồi 2): mục tiêu săn đuổi. Xuyên hàng: có. 138% ATK, bỏ qua 20% DEF.
- S2 — Ama no Murakumo (hồi 3): mục tiêu săn đuổi. Xuyên hàng: có. 2 hit × 138% ATK; hit thứ hai thêm 35 điểm % Tỉ lệ chí mạng nếu mục tiêu dưới 50% HP.
- Tuyệt kỹ — Yasakani no Magatama: mục tiêu săn đuổi và các địch cùng hàng. Xuyên hàng: có. 350% ATK mục tiêu chính, 110% ATK mỗi người cùng hàng (tối đa 2).

Trường hợp biên:
- Con mồi chết thì chọn lại trước hành động kế tiếp. Hết hàng sau thì chọn hàng trước.
- Chậm hơn mục tiêu không bị phạt. S2 không đổi mục tiêu giữa hai hit.

## 4. Cần lập trình thêm

| Phần dùng chung | Ai dùng |
|---|---|
| Móc kit khi ra đòn: đổi sát thương gây ra, xuyên DEF và chí mạng theo từng mục tiêu (hiện chỉ có móc khi nhận đòn) | Shanks, Mihawk, Rayleigh, Kizaru, Akainu |
| Móc kit chọn mục tiêu riêng, chạy trước bước Khiêu khích | Shanks, Mihawk, Buggy, Akainu, Kizaru |
| Móc kit khi né thành công | Buggy |
| Khối lan theo hàng với hệ số riêng (`splash_adjacent` có sẵn, đủ cho S2 Buggy) | Kizaru |

Đã có sẵn: giới hạn theo `action_id` (như Paw Pad của Kuma), `on_action_end` cho phản công sau hành động, `enemy_column` xuyên hàng, `splash_if_kill`, `force_crit_below`, `shield_damage_mult`.
Code cũ của 6 người trong `battle.gd` phải gỡ cùng lúc, nếu không nội tại cũ và mới sẽ cộng chồng.

## 5. Cần bạn quyết định

| Vấn đề | Phương án A (đang dùng) | Phương án B |
|---|---|---|
| Magma Scorch giảm 15% DEF như hiện nay | Giữ. Bản của ChatGPT bỏ sót điểm này; bỏ đi thì Akainu yếu thêm | Bỏ, để chỉ là sát thương theo thời gian |
| Akainu miễn nhiễm Burn như hiện nay | Bỏ, vì đã có Hành Quyết | Giữ |
| Đồng đội hạ Đối Thủ của Mihawk | Mất hết tầng | Giữ 1 tầng |
| Haki Quan Sát của Rayleigh | Giảm 50% cả hành động | Chỉ hit đầu |
| Buggy phản công | Khi né bất kỳ đòn trực tiếp nào | Chỉ khi né đòn đơn mục tiêu |

## 6. Rủi ro cần đo sau khi đưa vào game

1. **Mihawk quá mạnh khi đủ tầng.** Tuyệt kỹ 3 tầng, chí mạng: khoảng 16.200 sát thương trước DEF, đủ hạ gần như mọi người hàng sau trong một đòn (Big Mom 17.200 HP là ngoại lệ).
2. **Shanks có thể tụt quá tay.** Bộ mới bỏ 20% xuyên DEF thường trực, tầng Haki (tối đa +20% sát thương), hồi nộ khi địch gục và +160% Sát thương chí mạng của S2.
3. **Nhiều Sát thủ trong một đội** có thể hạ hết hàng sau trong hai hiệp đầu. Cần đo riêng đội có 2–3 Sát thủ.

## 7. Phát hiện về bộ kỹ năng đang chạy

Mô tả hiện tại ghi cao hơn sát thương thật vì bị chặn trần (số thật đã gồm hệ số bậc):

| Kỹ năng | Mô tả, sau hệ số bậc | Thực tế |
|---|---|---|
| Shanks S1 | 230% → 281% | 150% |
| Rayleigh S1 | 205% → 250% | 150% |
| Kizaru S1 | 250% → 270% | 150% |
| Rayleigh Tuyệt kỹ | 490% → 598% | 420% |
| Akainu S2 | 200% → 244% | 210% |

Bộ mới hết lỗi này.

## 8. Thứ tự làm đề xuất

Zoro (09/33) đã được bạn chốt Final V1.0 trên ChatGPT nhưng game vẫn chạy bộ cũ, nên làm trước. Sau đó: phần dùng chung ở mục 4 → từng Sát thủ kèm test → đo tỉ lệ thắng. Chỉ chỉnh số khi bạn yêu cầu.

Nhóm thiết kế tiếp theo: Pháp sư (Big Mom, Ace, Sabo, Enel, Magellan, Blackbeard).
