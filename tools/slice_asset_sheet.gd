extends SceneTree
## Cắt sheet icon nền hồng #FF00FF thành từng PNG trong suốt.
## godot --headless --path . --script res://tools/slice_asset_sheet.gd -- <sheet.png> <cột>x<hàng> <thư mục ra> <cỡ> <square|tight> <tên1,tên2,...>
## Tên "-" để bỏ qua ô. square: đệm thành khung vuông; tight: giữ tỉ lệ, cỡ là cạnh dài nhất.

const NEAR := 3   # số điểm ảnh sát nền cần khử viền hồng


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() < 6:
		push_error("Thiếu tham số")
		quit(1)
		return
	var sheet := Image.load_from_file(args[0])
	sheet.convert(Image.FORMAT_RGBA8)
	var columns := int(args[1].split("x")[0])
	var rows := int(args[1].split("x")[1])
	var names := args[5].split(",")
	DirAccess.make_dir_recursive_absolute(args[2])
	_key_out(sheet)
	var boxes := _component_boxes(sheet, columns, rows)
	for i in range(mini(names.size(), columns * rows)):
		if names[i] == "-":
			continue
		var box: Dictionary = boxes[i]
		if not box.has("rect"):
			push_error("Ô %d (%s) trống" % [i + 1, names[i]])
			continue
		var rect: Rect2i = box["rect"]
		var cut := Image.create_empty(rect.size.x, rect.size.y, false, Image.FORMAT_RGBA8)
		var labels: PackedInt32Array = boxes[columns * rows]["labels"]
		var owner: Dictionary = boxes[columns * rows]["owner"]
		for y in range(rect.size.y):
			for x in range(rect.size.x):
				var at := (y + rect.position.y) * sheet.get_width() + x + rect.position.x
				if labels[at] > 0 and int(owner.get(labels[at], -1)) == i:
					cut.set_pixel(x, y, sheet.get_pixel(x + rect.position.x, y + rect.position.y))
		var target := int(args[3])
		if args[4] == "square":
			var side := maxi(rect.size.x, rect.size.y) + 4
			var square := Image.create_empty(side, side, false, Image.FORMAT_RGBA8)
			square.blit_rect(cut, Rect2i(Vector2i.ZERO, rect.size), Vector2i((side - rect.size.x) / 2, (side - rect.size.y) / 2))
			cut = square
		var ratio := float(target) / float(maxi(cut.get_width(), cut.get_height()))
		if ratio < 1.0:
			cut.fix_alpha_edges()
			cut.resize(maxi(1, roundi(cut.get_width() * ratio)), maxi(1, roundi(cut.get_height() * ratio)), Image.INTERPOLATE_LANCZOS)
		cut.save_png(args[2].path_join(names[i] + ".png"))
		print("%s %dx%d (ô %s)" % [names[i], cut.get_width(), cut.get_height(), rect])
	quit(0)


func _is_key(c: Color) -> bool:
	return c.r > 0.80 and c.b > 0.80 and c.g < 0.24 and absf(c.r - c.b) < 0.16


func _key_out(img: Image) -> void:
	var w := img.get_width()
	var h := img.get_height()
	var depth := PackedByteArray()
	depth.resize(w * h)
	depth.fill(255)
	var frontier := PackedInt32Array()
	for y in range(h):
		for x in range(w):
			if _is_key(img.get_pixel(x, y)):
				depth[y * w + x] = 0
				frontier.append(y * w + x)
	for step in range(1, NEAR + 1):
		var next := PackedInt32Array()
		for at in frontier:
			var x := at % w
			for other in [at - 1 if x > 0 else -1, at + 1 if x < w - 1 else -1, at - w, at + w]:
				if other >= 0 and other < w * h and depth[other] == 255:
					depth[other] = step
					next.append(other)
		frontier = next
	for at in range(w * h):
		if depth[at] == 255:
			continue
		var x := at % w
		var y := at / w
		if depth[at] == 0:
			img.set_pixel(x, y, Color(0, 0, 0, 0))
			continue
		var c := img.get_pixel(x, y)
		var spill := clampf(minf(c.r, c.b) - c.g, 0.0, 1.0)
		var alpha := 1.0 - spill
		# Sâu hơn 1 điểm ảnh thì chỉ khử khi màu thật sự ngả hồng (tránh ăn vào viền tím).
		if depth[at] > 1 and spill < 0.45:
			continue
		if alpha < 0.08:
			img.set_pixel(x, y, Color(0, 0, 0, 0))
			continue
		img.set_pixel(x, y, Color(clampf((c.r - spill) / alpha, 0, 1), clampf(c.g / alpha, 0, 1), clampf((c.b - spill) / alpha, 0, 1), alpha))


## Gom điểm ảnh liền nhau thành cụm, gán mỗi cụm cho ô chứa tâm của nó, nên hình lấn nhẹ qua ô bên không bị cắt.
func _component_boxes(img: Image, columns: int, rows: int) -> Array:
	var w := img.get_width()
	var h := img.get_height()
	var labels := PackedInt32Array()
	labels.resize(w * h)
	var owner := {}
	var result: Array = []
	for i in range(columns * rows):
		result.append({})
	var current := 0
	for start in range(w * h):
		if labels[start] != 0 or img.get_pixel(start % w, start / w).a < 0.1:
			continue
		current += 1
		var stack := PackedInt32Array([start])
		labels[start] = current
		var lo := Vector2i(w, h)
		var hi := Vector2i(-1, -1)
		var count := 0
		while not stack.is_empty():
			var at := stack[stack.size() - 1]
			stack.resize(stack.size() - 1)
			count += 1
			var x := at % w
			var y := at / w
			lo = Vector2i(mini(lo.x, x), mini(lo.y, y))
			hi = Vector2i(maxi(hi.x, x), maxi(hi.y, y))
			for other in [at - 1 if x > 0 else -1, at + 1 if x < w - 1 else -1, at - w, at + w]:
				if other >= 0 and other < w * h and labels[other] == 0 and img.get_pixel(other % w, other / w).a >= 0.1:
					labels[other] = current
					stack.append(other)
		if count < 12:
			continue
		var centre := (lo + hi) / 2
		var cell := mini(rows - 1, centre.y * rows / h) * columns + mini(columns - 1, centre.x * columns / w)
		owner[current] = cell
		var rect := Rect2i(lo, hi - lo + Vector2i.ONE)
		result[cell]["rect"] = rect if not result[cell].has("rect") else (result[cell]["rect"] as Rect2i).merge(rect)
	result.append({"labels": labels, "owner": owner})
	return result
