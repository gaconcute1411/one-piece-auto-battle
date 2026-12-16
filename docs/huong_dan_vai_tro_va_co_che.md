# Vai trò nhân vật và cơ chế chiến đấu (bản chuẩn để viết kỹ năng)

File này để gửi cho người hoặc AI viết sườn mô tả kỹ năng. Nó gồm ba phần: luật trận đấu, bảy vai trò, và danh sách 33 nhân vật kèm bậc. Phần cuối có mẫu đầu ra cần trả về.

Sau khi có bản mô tả, thông số sẽ được đánh giá lại và cân chỉnh bằng mô phỏng. Vì vậy các con số trong bản mô tả chỉ cần hợp lý; ưu tiên cơ chế rõ ràng và đúng vai trò.

---

## 1. Cơ chế chiến đấu (tóm tắt)

### 1.1 Đội hình
- Mỗi đội từ 1 đến 6 người, đánh tự động, tối đa 40 hiệp.
- Sân có **2 hàng × 3 ô**:
  - **Hàng trước** gần giữa sân.
  - **Hàng sau** phía sau.
- **Hàng trước che chắn hàng sau:**
  - Khi hàng trước còn người, đòn **đơn mục tiêu** của địch chỉ nhắm được hàng trước.
  - Hàng sau nhận ít hơn **20%** sát thương từ mọi đòn.
- **Xuyên hàng:** kỹ năng có nhãn này bỏ qua hai quy tắc trên, nên nhắm được hàng sau và không bị giảm 20%. Đây là đặc quyền chính của Sát thủ.
- **Đòn theo diện rộng, hàng hoặc cột** đánh trúng cả hàng sau (vẫn bị giảm 20% nếu không xuyên hàng). Đây là công cụ phá đội hình.
- Đội 1–3 người đứng chung một hàng, không ai che chắn ai.

### 1.2 Lượt và hiệp
- Đầu mỗi hiệp, mọi người xếp lượt theo **SPD** (cao đi trước). Hòa SPD thì ai có **lực chiến** cao hơn đi trước. Đây là lực chiến hiển thị ngoài trận, gồm cả cấp, sao, trang bị; phía địch tính cả hệ số của ải. Nếu vẫn hòa, ví dụ cùng một nhân vật ở hai đội, hai đội thay nhau đi trước mỗi hiệp.
- Mỗi lượt nhân vật được **+25 nộ**, và **+10 nộ** mỗi lần bị đánh trúng. Nộ tối đa 100.
- Thứ tự chọn hành động mỗi lượt:
  1. **Tuyệt kỹ (Ult)** nếu đủ 100 nộ (dùng xong về 0).
  2. **S2** nếu hết hồi chiêu (hồi 3 lượt, bắt đầu trận đang hồi 2 lượt).
  3. **S1** nếu hết hồi chiêu (hồi 2 lượt).
  4. **Đánh thường.**
- Bị **Câm lặng** thì chỉ được đánh thường.

### 1.3 Chỉ số
| Chỉ số | Ý nghĩa |
|---|---|
| HP | Máu tối đa |
| ATK / MAG | Mỗi người có một chỉ số chính. Sức tấn công = 80% chỉ số chính + 20% chỉ số còn lại; "120% ATK" trong mô tả nghĩa là 120% sức tấn công này. Hồi máu, Lá Chắn và sát thương theo thời gian cũng tính như vậy |
| DEF | Giảm sát thương: phần nhận vào = 1 − DEF/(DEF + 4000). Ví dụ DEF 600 giảm khoảng 13% |
| SPD | Thứ tự lượt |
| Chí mạng / ST chí mạng | Tỷ lệ chí mạng; hệ số sát thương khi chí mạng (thường 1.3–1.6) |
| Chính xác / Né tránh | Né tránh trừ chính xác ra tỷ lệ né (tối đa 80%) |
| Kháng hiệu ứng | Giảm tỷ lệ dính hiệu ứng xấu |

- Mỗi đòn dao động ±5%.
- **Bậc nhân hệ số kỹ năng:** UR ×1.22, SP ×1.08, SSR ×1.0. Viết số theo ý đồ thiết kế; hệ số bậc được áp sau.

### 1.4 Hiệu ứng có sẵn
**Sát thương theo thời gian** (trừ vào đầu lượt của người dính):

| Hiệu ứng | Mỗi lượt |
|---|---|
| Burn (Thiêu đốt) | 4% HP tối đa của mục tiêu, không quá 60% chỉ số chính của người gây |
| Magma (Dung nham, riêng Akainu) | 5% HP tối đa, không quá 70% MAG |
| Chảy máu | 30% ATK của người gây |
| Độc | Cộng dồn theo tầng |
| Điện giật | Gây thêm sát thương mỗi lượt |

**Khống chế:**

| Hiệu ứng | Tác dụng |
|---|---|
| Choáng / Đóng băng / Hóa đá | Mất lượt |
| Câm lặng | Chỉ được đánh thường |
| Hỗn loạn | Đánh nhầm đồng đội |
| Sợ hãi | Giảm 40% sát thương gây ra |
| Lạnh | Cộng tầng; đủ tầng thì thành Đóng băng |
| Khiêu khích | Buộc đánh vào người khiêu khích |
| Kiệt sức | Không hồi nộ |

**Tăng/giảm chỉ số:** ATK, MAG, DEF, SPD, Chí mạng, ST chí mạng, Né, Chính xác, Kháng hiệu ứng, sát thương gây ra, sát thương nhận vào, lượng hồi máu nhận vào. Mỗi hiệu ứng có thời hạn tính bằng lượt.

**Hỗ trợ:**
- Lá Chắn (hút sát thương trước HP).
- Hồi máu.
- Giải hiệu ứng xấu / giải khống chế.
- Xóa hiệu ứng có lợi của địch.
- Truyền nộ.
- Hồi sinh.
- Phản sát thương.
- Phản công.
- Hút máu.

**Gánh sát thương** (đã có sẵn trong engine, dùng thoải mái cho mọi vai trò):
- **Khiêu khích:** ép đòn đơn mục tiêu của địch đánh vào mình, kể cả đòn xuyên hàng.
- **Hộ vệ:** nhận thay X% sát thương mà một đồng đội, một hàng hoặc cả đội phải chịu.
- **Chặn đòn:** đứng ra đỡ trọn một đòn nhắm vào đồng đội; số lần có giới hạn mỗi hiệp.
- **Tích sát thương rồi phản:** dồn một phần sát thương đã nhận vào kho, sau đó xả ra thành sát thương.
- **Lá Chắn có thời hạn / theo lớp:** Lá Chắn riêng của một kỹ năng, có hạn tính bằng lượt, có thể hấp thụ trước các Lá Chắn khác. Có thể gắn hiệu ứng khác theo nó (ví dụ Khiêu khích kéo dài đúng bằng thời gian Lá Chắn còn; Lá Chắn bị đòn đánh phá vỡ thì phản công).

**Kiểu chọn mục tiêu:**
- **Kẻ địch:**
  - Một kẻ địch.
  - Kẻ HP thấp nhất.
  - Kẻ ATK cao nhất.
  - Kẻ HP cao nhất.
  - 2 kẻ HP thấp nhất.
  - Kẻ đang dính độc.
  - Hàng trước / hàng sau.
  - Một hàng / một cột.
  - Toàn bộ kẻ địch.
- **Đồng đội:**
  - Bản thân.
  - Đồng đội HP thấp nhất.
  - 2 đồng đội HP thấp nhất.
  - Đồng đội ATK cao nhất.
  - Hàng trước / hàng sau.
  - Toàn đội.

Có thể đề xuất cơ chế mới, nhưng phải ghi rõ "(cơ chế mới)" để biết cần lập trình thêm.

### 1.5 Bộ kỹ năng của mỗi nhân vật
| Ô | Vai trò trong bộ kỹ năng | Hệ số tham khảo hiện tại |
|---|---|---|
| Đánh thường | Đòn chính mỗi lượt khi chưa có gì khác | 65–90%, đơn mục tiêu |
| Nội tại | Luôn có hiệu lực, hoặc kích hoạt theo điều kiện (ngưỡng HP, khi bị đánh, đầu hiệp...) | – |
| S1 (hồi 2 lượt) | Kỹ năng dùng thường xuyên | 110–140% đơn; 110–125% hàng/diện rộng |
| S2 (hồi 3 lượt) | Kỹ năng mạnh hơn hoặc mang tính chiến thuật | 115–200% đơn; hoặc thuần hỗ trợ |
| Tuyệt kỹ (100 nộ) | Đòn quyết định | 105–170% toàn bộ địch; 200–270% đơn mục tiêu |

Tiên phong thường cộng thêm theo HP/DEF của bản thân, ví dụ "cộng thêm 4% HP tối đa". Hồi phục và Hỗ trợ tính theo MAG.

---

## 2. Bảy vai trò

| Vai trò | Hàng | Nhiệm vụ | Nên có | Không nên có |
|---|---|---|---|---|
| **Tiên phong** | Trước | Nhận đòn thay đội, giữ hàng sau an toàn | Ít nhất một kiểu gánh sát thương; giảm sát thương; Lá Chắn bản thân; giảm chỉ số địch | Sát thương cao |
| **Đấu sĩ** | Trước | Vừa đánh vừa chịu đòn | Mạnh lên khi mất máu hoặc bị đánh; hút máu; phá giáp; khống chế ngắn | Hồi máu cho đồng đội |
| **Sát thủ** | Sau | Hạ mục tiêu yếu ở hàng sau | **Xuyên hàng**; nhắm HP thấp; chí mạng; kết liễu; thêm lượt khi hạ gục | Chống chịu cao |
| **Pháp sư** | Sau | Sát thương diện rộng, theo hàng hoặc cột | Sát thương theo thời gian; kích nổ hiệu ứng; giảm chỉ số diện rộng | Đòn đơn mục tiêu xuyên hàng |
| **Khống chế** | Sau | Làm địch mất lượt hoặc yếu đi | Choáng, Đóng băng, Hóa đá, Câm lặng, Hỗn loạn; cắt nộ; xóa hiệu ứng có lợi | Sát thương cao |
| **Hỗ trợ** | Sau | Làm đồng đội mạnh hơn | Tăng chỉ số; truyền nộ; tăng tốc; giải khống chế; Lá Chắn nhỏ | Hồi máu lớn (đó là việc của Hồi phục) |
| **Hồi phục** | Sau | Giữ đội sống | Hồi máu; Lá Chắn; giải hiệu ứng xấu; hồi sinh | Sát thương đáng kể |

**Kết hợp giữa các nhân vật:**
- Nên có hiệu ứng "người gây – người ăn theo". Ví dụ Burn của Ace và Sabo được Akainu khai thác; độc của Reiju được Magellan khai thác.
- Hệ thống **phe** (băng Râu Trắng, Hải quân, Tứ Hoàng, Thất Vũ Hải, Quân Cách mạng...) sẽ cộng chỉ số khi xếp chung. Có thể gợi ý kỹ năng mạnh hơn khi đứng cùng người cùng phe.

---

## 3. Danh sách 33 nhân vật

**Mục tiêu sức mạnh theo bậc**, tính bằng tỷ lệ thắng 6v6 trung bình:

| Bậc | Mục tiêu |
|---|---|
| UR | 55–60% |
| SP | 45–50% |
| SSR | 38–42% |

Cột "6v6 hiện tại" là kết quả đo gần nhất, chỉ để tham khảo ai đang mạnh hoặc yếu.

### Tiên phong (hàng trước)
| Nhân vật | Bậc | Chính | HP | ATK/MAG | DEF | SPD | Bản sắc hiện tại | 6v6 hiện tại |
|---|---|---|---|---|---|---|---|---|
| Kaido | UR | ATK | 17500 | 1350 | 760 | 96 | Chống chịu tăng dần, hồi sinh một lần dưới 30% HP, phun lửa Burn | 49% |
| Sengoku | UR | ATK | 15000 | 1250 | 800 | 94 | Tăng DEF/Kháng cả đội, Lá Chắn đồng đội, Câm lặng | 58% |
| Jozu | SSR | ATK | 12200 | 900 | 760 | 86 | Giáp kim cương cộng dồn, phản sát thương, Khiêu khích | 39% |
| Jinbei | SSR | ATK | 12400 | 950 | 640 | 90 | Gánh sát thương cho đồng đội, Lá Chắn cả đội, Khiêu khích | 42% |
| Kuma | SSR | ATK | 11000 | 1000 | 600 | 92 | Đệm thịt hấp thụ đòn, tích "bong bóng đau đớn" rồi xả ra | 38% |

### Đấu sĩ (hàng trước)
| Nhân vật | Bậc | Chính | HP | ATK/MAG | DEF | SPD | Bản sắc hiện tại | 6v6 hiện tại |
|---|---|---|---|---|---|---|---|---|
| Whitebeard | UR | ATK | 13800 | 1480 | 700 | 92 | Chấn động diện rộng, phản kích theo ngưỡng HP, bất khuất một lần | 60% |
| Garp | UR | ATK | 13200 | 1560 | 700 | 98 | Choáng, phá giáp, phá khiên tăng ST chí mạng | 44% |
| Oden | UR | ATK | 13400 | 1700 | 660 | 100 | Mạnh lên khi mất máu | 49% |
| Zoro | SP | ATK | 10400 | 1400 | 500 | 110 | Tích tầng Ý chí, giữ 1 HP một lần, kết liễu | 46% |

### Sát thủ (hàng sau, xuyên hàng)
| Nhân vật | Bậc | Chính | HP | ATK/MAG | DEF | SPD | Bản sắc hiện tại | 6v6 hiện tại |
|---|---|---|---|---|---|---|---|---|
| Shanks | UR | ATK | 11500 | 1700 | 560 | 110 | Haki Bá Vương giảm sức mạnh địch, né thì phản công | 58% |
| Mihawk | UR | ATK | 12000 | 1950 | 590 | 104 | Xuyên giáp, phá khiên, chí mạng cao | 50% |
| Rayleigh | UR | ATK | 11600 | 1640 | 570 | 108 | Tích tầng Haki, phản đòn, khống chế | 56% |
| Akainu | UR | MAG | 11200 | 1680 | 520 | 100 | Dung nham, kết liễu mục tiêu dưới 12% HP | 51% |
| Buggy | UR | ATK | 12000 | 1650 | 520 | 112 | Né tránh cao, phản kích khi né, đánh 2 mục tiêu yếu | 56% |
| Kizaru | SP | ATK | 10400 | 1450 | 460 | 120 | Càng nhanh hơn địch càng chí mạng mạnh, đánh hàng sau | 40% |

### Pháp sư (hàng sau)
| Nhân vật | Bậc | Chính | HP | ATK/MAG | DEF | SPD | Bản sắc hiện tại | 6v6 hiện tại |
|---|---|---|---|---|---|---|---|---|
| Big Mom | UR | MAG | 17200 | 1450 | 850 | 88 | Hút sinh lực, nổi giận khi máu thấp, HP rất cao | 48% |
| Ace | SP | MAG | 10400 | 1550 | 450 | 106 | Burn, tích tầng lửa | 45% |
| Sabo | SP | MAG | 10000 | 1530 | 470 | 102 | Phá giáp, mạnh hơn lên mục tiêu đang Burn | 40% |
| Enel | SP | MAG | 9400 | 1510 | 420 | 113 | Điện giật, Choáng, tốc độ cao | 36% |
| Magellan | SP | MAG | 11200 | 1460 | 520 | 94 | Độc cộng tầng, giảm hồi máu | 44% |
| Blackbeard | UR | MAG | 12000 | 1750 | 560 | 97 | Hố đen phá khiên, hấp thụ đòn đánh | 59% |

### Khống chế (hàng sau)
| Nhân vật | Bậc | Chính | HP | ATK/MAG | DEF | SPD | Bản sắc hiện tại | 6v6 hiện tại |
|---|---|---|---|---|---|---|---|---|
| Aokiji | SP | MAG | 10400 | 1420 | 500 | 100 | Lạnh cộng tầng thành Đóng băng | 37% |
| Boa Hancock | SP | MAG | 9800 | 1530 | 450 | 108 | Hóa đá | 46% |
| Doflamingo | SSR | MAG | 8900 | 1240 | 410 | 104 | Chảy máu, Hỗn loạn (điều khiển địch) | 34% |

### Hỗ trợ (hàng sau)
| Nhân vật | Bậc | Chính | HP | ATK/MAG | DEF | SPD | Bản sắc hiện tại | 6v6 hiện tại |
|---|---|---|---|---|---|---|---|---|
| Dragon | UR | MAG | 12800 | 1500 | 620 | 110 | Tăng ATK/SPD cả đội, nạp nộ | 50% |
| Ivankov | SP | MAG | 11800 | 1430 | 490 | 105 | Hormone tăng ATK cho người được hồi, giải khống chế | 57% |
| Vivi | SP | MAG | 11800 | 1400 | 540 | 108 | Nạp nộ, tăng tốc, Lá Chắn khi đồng đội thấp máu | 56% |
| Law | SP | MAG | 10200 | 1420 | 480 | 108 | ROOM: tăng Kháng và hồi máu nhận vào, giải khống chế, Lá Chắn | 54% |
| Reiju | SSR | MAG | 9200 | 1220 | 400 | 100 | Độc, miễn độc, hấp thụ độc từ đồng đội | 48% |

### Hồi phục (hàng sau)
| Nhân vật | Bậc | Chính | HP | ATK/MAG | DEF | SPD | Bản sắc hiện tại | 6v6 hiện tại |
|---|---|---|---|---|---|---|---|---|
| Marco | UR | MAG | 13500 | 1720 | 600 | 106 | Ngọn lửa phượng hoàng chặn đòn, hồi máu cả đội, hồi sinh | 68% |
| Shirahoshi | UR | MAG | 13200 | 1450 | 560 | 96 | Hồi máu, thanh tẩy khống chế, triệu Hải Vương | 75% |
| Mansherry | UR | MAG | 14000 | 1600 | 560 | 101 | Hồi máu theo thời gian, giải khống chế | 63% |
| Chopper | SP | MAG | 9800 | 1300 | 430 | 104 | Lá Chắn khẩn cấp khi đồng đội dưới 40% HP | 51% |

**Điểm cần sửa nhiều nhất:**
- Hồi phục đang quá mạnh (64–73%).
- Kaido (UR) quá yếu so với bậc.
- Pháp sư và Khống chế bậc SP phần lớn dưới mục tiêu 45–50%: Enel, Aokiji, Sabo, Magellan, Ace.

---

## 4. Tên kỹ năng hiện tại (giữ hoặc đổi tùy ý)

Thứ tự: Đánh thường | Nội tại | S1 | S2 | Tuyệt kỹ.

| Nhân vật | Kỹ năng |
|---|---|
| Kaido | Kanabo Smash · Indestructible Dragon Scales · Bolo Breath · Dragon Scales · Flame Dragon Torch |
| Sengoku | Palm Thrust · Golden Buddha Form · Golden Guard · Buddha's Judgment · Infinite Shockwave |
| Jozu | Diamond Punch · Brilliant Punk Wall · Brilliant Punk · Diamond Bastion · Glacier Toss |
| Jinbei | Five Thousand Tile True Punch · Helmsman's Resolve · Vagabond Drill · Shark Brick Fist · Ocean Current Shoulder Throw |
| Kuma | Pad Cannon · Paw-Paw Repulsion · Tsuppari Pad Cannon · Pain Extraction · Ursus Shock |
| Whitebeard | Murakumogiri Slash · Strongest Man in the World · Gekishin · Kabutowari · Seaquake |
| Garp | Iron Fist Smash · Fist of Love & Iron · Meteor Fist Shower · Blue Hole · Galaxy Impact |
| Oden | Ame no Habakiri · Kozuki Resolve · Enma Slash · Nitoryu: Heaven and Hell · Togen Totsuka |
| Zoro | Oni Giri · Unbreakable Will · Tatsu Maki · Shishi Sonson · Three Thousand Worlds |
| Shanks | Gryphon Slash · Conqueror's Dominance · Conqueror's Pressure · Haki Flash · Divine Departure |
| Mihawk | Kokuto Yoru · Greatest Swordsman · Yoru Slash · Duelist's Focus · Hawk Eye's Judgement |
| Rayleigh | Sword of the Dark King · Dark King's Haki · Advanced Armament Haki · Conqueror's Haki · Dark King: Haki Severance |
| Akainu | Magma Fist · Absolute Justice · Inugami Guren · Meigo · Ryusei Kazan |
| Buggy | Bara Bara Hands · Bara Bara Body · Bara Bara Festival · Bara Bara Cannon · Muggy Ball: Great Chaos |
| Kizaru | Laser Beam · Speed is Weight · Yata no Kagami · Ama no Murakumo · Yasakani no Magatama |
| Big Mom | Napoleon Slash · Soul Queen · Soul Pocus · Zeus: Thunder Bolt · Prometheus: Heavenly Fire |
| Ace | Higan · Logia Flame Body · Hotarubi: Hidaruma · Cross Fire · Great Flame Commandment: Flame Emperor |
| Sabo | Dragon Claw Fist · Inheritor of Will · Hiken · Dragon's Breath · Flaming Dragon King |
| Enel | 30 Million Volt: Hino · Mantra & Lightning Speed · El Thor · 60 Million Volt: Jamboule · 200 Million Volt: Amaru |
| Magellan | Hydra · Poisonous Body · Venom Road · Chloro Ball · Venom Demon: Hydra's Wrath |
| Blackbeard | Black Vortex · Yami Yami no Mi · Kurouzu · Black Hole · Gura Gura no Mi: Shima Yurashi |
| Aokiji | Ice Saber · Absolute Zero · Ice Block: Partisan · Ice Ball · Ice Age |
| Boa Hancock | Mero Mero Mellow · Love-Love Fruit · Slave Arrow · Perfume Femur · Empress' Gaze |
| Doflamingo | Five Color Strings · String Puppeteer · Parasite · Overheat · Divine String Execution |
| Dragon | Wind Blade · Revolutionary Army · Gale Command · Storm Wall · Storm of the Revolution |
| Ivankov | Hell Wink · Hormone Master · Tension Hormone · Emporio Recovery · Tension Hormone Max |
| Vivi | Peacock Slashers · Princess of Alabasta · Carue Dash · Rain Prayer · Alabasta Peace Song |
| Law | Scalpel · ROOM: Spatial Sovereignty · Shambles · Injection Shot · Gamma Knife & Curtain |
| Reiju | Pink Hornet · Poison Absorption · Venom Breath · Toxic Sting · Vinsmoke Venom Storm |
| Marco | Phoenix Brand · Phoenix Regeneration · Blue Bird · Blue Flame Regeneration · Phoenix Rebirth |
| Shirahoshi | Tidal Blessing · Voice of Poseidon · Ocean's Embrace · Sea King's Roar · Awakening of Poseidon |
| Mansherry | Watering Can · Healing Tears · Dandelion Seeds · Tears of Healing · Garden of Hope |
| Chopper | Hoof Roseo · Rumble Ball · Injection Shot · Guard Point · Cherry Blossom Miracle |

---

## 5. Mẫu đầu ra cần trả về

Mỗi nhân vật viết theo đúng mẫu sau, để dễ chuyển thành dữ liệu:

```
### <Tên nhân vật> — <Bậc> — <Vai trò>
Bản sắc: <1 câu: nhân vật này làm gì cho đội>
Kết hợp: <ai/hiệu ứng nào nó tạo ra hoặc ăn theo>

- Đánh thường — <Tên>: Mục tiêu: <kiểu mục tiêu>. <Hiệu ứng, có số: % ATK/MAG, tỷ lệ, số lượt>.
- Nội tại — <Tên>: <điều kiện kích hoạt> → <hiệu ứng>. (Giới hạn: <mỗi hiệp / một lần mỗi trận / tối đa N tầng>)
- S1 — <Tên> (hồi 2): Mục tiêu: ... [Xuyên hàng nếu có]. <Hiệu ứng>.
- S2 — <Tên> (hồi 3): Mục tiêu: ... <Hiệu ứng>.
- Tuyệt kỹ — <Tên>: Mục tiêu: ... <Hiệu ứng>.
Cơ chế mới cần lập trình: <liệt kê, hoặc "không">
```

**Quy ước:**
- Ghi số cụ thể; đừng viết "tăng mạnh".
- Mọi hiệu ứng phải có thời hạn (số lượt) hoặc giới hạn (số lần, số tầng).
- Mỗi kỹ năng nên làm 1–2 việc chính; tránh nhồi 4–5 hiệu ứng nhỏ.
- Chỉ Sát thủ (và một vài đòn tầm xa có lý do) mới xuyên hàng.
- Tiên phong phải có ít nhất một kiểu gánh sát thương. Hồi phục không gây sát thương đáng kể.
