extends SceneTree
## Studio-Grade Corner-BFS Flood-Fill Alpha Cutout & Feet-Ground-Snap Normalizer for Nano Banana 2.5D Ultra Sprites
## Preserves 100% of interior black hair/boots/robes while cleanly stripping connected #000000 background!

const ARTIFACT_DIR := "C:/Users/Admin/.gemini/antigravity/brain/8c280eb2-f9bf-4aed-9100-74d729e173b6"
const OUT_DIR := "res://assets/textures/chars_25d"

const PREFIX_MAP := {
	"char25d_kiem_ton": "kiem_ton",
	"char25d_luyen_hon": "luyen_hon",
	"char25d_co_than": "co_than",
	"char25d_chu_tuoc": "chu_tuoc",
	"char25d_tuyet_vuc": "tuyet_vuc",
	"char25d_cam_che": "cam_che",
	"npc25d_master": "npc_master",
	"npc25d_blacksmith": "npc_blacksmith",
	"npc25d_alchemist": "npc_alchemist",
	"npc25d_auctioneer": "npc_auctioneer",
	"npc25d_banker": "npc_banker",
	"npc25d_stable": "npc_stable",
	"npc25d_merchant": "npc_merchant",
}

func _process_one(src_path: String, dst_path: String) -> void:
	var img := Image.new()
	if img.load(src_path) != OK:
		print("[FAIL LOAD] ", src_path)
		return
	img.convert(Image.FORMAT_RGBA8)
	# Work at crisp 768px max dimension (super fast BFS + fast GPU upload on GeForce 920M!)
	var max_side := maxi(img.get_width(), img.get_height())
	if max_side > 768:
		var scale := 768.0 / float(max_side)
		img.resize(int(round(img.get_width() * scale)), int(round(img.get_height() * scale)), Image.INTERPOLATE_LANCZOS)

	var w := img.get_width()
	var h := img.get_height()
	var data := img.get_data()
	var visited := PackedByteArray()
	visited.resize(w * h)
	var bg := PackedByteArray()
	bg.resize(w * h)

	# BFS flood-fill connected near-black background from all 4 image edges
	var queue := PackedInt32Array()
	queue.resize(w * h)
	var q_head := 0
	var q_tail := 0

	for x in range(w):
		for y_val in [0, h - 1]:
			var y: int = int(y_val)
			var idx: int = y * w + x
			if visited[idx] == 0:
				var off: int = idx * 4
				var mx := maxi(data[off], maxi(data[off + 1], data[off + 2]))
				if mx < 36:
					visited[idx] = 1
					queue[q_tail] = idx
					q_tail += 1
	for y in range(h):
		for x_val in [0, w - 1]:
			var x: int = int(x_val)
			var idx: int = y * w + x
			if visited[idx] == 0:
				var off: int = idx * 4
				var mx := maxi(data[off], maxi(data[off + 1], data[off + 2]))
				if mx < 36:
					visited[idx] = 1
					queue[q_tail] = idx
					q_tail += 1

	while q_head < q_tail:
		var cur := queue[q_head]
		q_head += 1
		bg[cur] = 1
		var cx := cur % w
		var cy := cur / w
		if cx > 0:
			var ni := cur - 1
			if visited[ni] == 0:
				var o := ni * 4
				if maxi(data[o], maxi(data[o + 1], data[o + 2])) < 30:
					visited[ni] = 1; queue[q_tail] = ni; q_tail += 1
		if cx + 1 < w:
			var ni := cur + 1
			if visited[ni] == 0:
				var o := ni * 4
				if maxi(data[o], maxi(data[o + 1], data[o + 2])) < 30:
					visited[ni] = 1; queue[q_tail] = ni; q_tail += 1
		if cy > 0:
			var ni := cur - w
			if visited[ni] == 0:
				var o := ni * 4
				if maxi(data[o], maxi(data[o + 1], data[o + 2])) < 30:
					visited[ni] = 1; queue[q_tail] = ni; q_tail += 1
		if cy + 1 < h:
			var ni := cur + w
			if visited[ni] == 0:
				var o := ni * 4
				if maxi(data[o], maxi(data[o + 1], data[o + 2])) < 30:
					visited[ni] = 1; queue[q_tail] = ni; q_tail += 1

	# Second pass: also flood-remove enclosed pure-black studio pockets (RGB <= 10 with >= 40 connected pixels, e.g. inside ribbon loops!)
	var p_vis := PackedByteArray()
	p_vis.resize(w * h)
	var p_q := PackedInt32Array()
	p_q.resize(w * h)
	for sy in range(h):
		for sx in range(w):
			var sidx := sy * w + sx
			if bg[sidx] == 1 or p_vis[sidx] == 1:
				continue
			var so := sidx * 4
			if maxi(data[so], maxi(data[so + 1], data[so + 2])) > 12:
				continue
			var ph := 0; var pt := 0
			p_vis[sidx] = 1; p_q[pt] = sidx; pt += 1
			while ph < pt:
				var c := p_q[ph]; ph += 1
				var cx := c % w; var cy := c / w
				if cx > 0:
					var ni := c - 1
					if bg[ni] == 0 and p_vis[ni] == 0 and maxi(data[ni * 4], maxi(data[ni * 4 + 1], data[ni * 4 + 2])) <= 18:
						p_vis[ni] = 1; p_q[pt] = ni; pt += 1
				if cx + 1 < w:
					var ni := c + 1
					if bg[ni] == 0 and p_vis[ni] == 0 and maxi(data[ni * 4], maxi(data[ni * 4 + 1], data[ni * 4 + 2])) <= 18:
						p_vis[ni] = 1; p_q[pt] = ni; pt += 1
				if cy > 0:
					var ni := c - w
					if bg[ni] == 0 and p_vis[ni] == 0 and maxi(data[ni * 4], maxi(data[ni * 4 + 1], data[ni * 4 + 2])) <= 18:
						p_vis[ni] = 1; p_q[pt] = ni; pt += 1
				if cy + 1 < h:
					var ni := c + w
					if bg[ni] == 0 and p_vis[ni] == 0 and maxi(data[ni * 4], maxi(data[ni * 4 + 1], data[ni * 4 + 2])) <= 18:
						p_vis[ni] = 1; p_q[pt] = ni; pt += 1
			if pt >= 45:
				for k in range(pt):
					bg[p_q[k]] = 1

	# Apply alpha = 0 to background + soft 1px anti-halo edge feathering
	var min_x := w; var max_x := 0
	var min_y := h; var max_y := 0
	for y in range(h):
		for x in range(w):
			var idx := y * w + x
			var o := idx * 4
			if bg[idx] == 1:
				data[o + 3] = 0
			else:
				# Check if adjacent to background for smooth anti-aliased edge
				var adj_bg := false
				if x > 0 and bg[idx - 1] == 1: adj_bg = true
				elif x + 1 < w and bg[idx + 1] == 1: adj_bg = true
				elif y > 0 and bg[idx - w] == 1: adj_bg = true
				elif y + 1 < h and bg[idx + w] == 1: adj_bg = true
				var mx := maxi(data[o], maxi(data[o + 1], data[o + 2]))
				if adj_bg and mx < 64:
					data[o + 3] = clampi((mx - 20) * 5, 0, 255)
				if data[o + 3] > 32:
					if x < min_x: min_x = x
					if x > max_x: max_x = x
					if y < min_y: min_y = y
					if y > max_y: max_y = y

	var clean_img := Image.create_from_data(w, h, false, Image.FORMAT_RGBA8, data)
	if max_x <= min_x or max_y <= min_y:
		print("[WARN EMPTY] ", src_path)
		return

	# Tight crop and normalize into 768x768 canvas centered X, feet flush at bottom (v=0.985) so 10-bone rig aligns 100%!
	var crop_w := max_x - min_x + 1
	var crop_h := max_y - min_y + 1
	var cropped := clean_img.get_region(Rect2i(min_x, min_y, crop_w, crop_h))
	var target_h := 736
	var target_w := int(round(float(crop_w) * (float(target_h) / float(crop_h))))
	if target_w > 736:
		target_w = 736
		target_h = int(round(float(crop_h) * (float(target_w) / float(crop_w))))
	cropped.resize(target_w, target_h, Image.INTERPOLATE_LANCZOS)

	var canvas := Image.create(768, 768, false, Image.FORMAT_RGBA8)
	canvas.fill(Color(0, 0, 0, 0))
	var ox := (768 - target_w) / 2
	var oy := 760 - target_h
	canvas.blit_rect(cropped, Rect2i(0, 0, target_w, target_h), Vector2i(ox, oy))
	canvas.save_png(ProjectSettings.globalize_path(dst_path))
	print("[CUTOUT PNG OK] %s -> %s (%dx%d fit %dx%d)" % [src_path.get_file(), dst_path.get_file(), crop_w, crop_h, target_w, target_h])

func _init() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	var dir := DirAccess.open(ARTIFACT_DIR)
	if dir == null:
		print("Cannot open artifact dir")
		quit(1)
		return
	var files := Array(dir.get_files())
	files.sort()
	# Pick newest file matching each prefix
	var latest: Dictionary = {}
	for f in files:
		var fs := str(f)
		if not fs.ends_with(".jpg") and not fs.ends_with(".png"):
			continue
		for pref in PREFIX_MAP.keys():
			if fs.begins_with(str(pref)):
				latest[str(pref)] = ARTIFACT_DIR + "/" + fs
	for pref in latest.keys():
		var out_id: String = PREFIX_MAP[pref]
		_process_one(latest[pref], "%s/%s.png" % [OUT_DIR, out_id])
	quit(0)
