extends SceneTree
## Native Godot 4.3 `codex-to-2d-sprites` 8-Direction Orthographic Sprite Sheet Baker
## Bakes all 6 Playable Sects + 7 Unique Hub NPCs (13 Nano-Banana-Mapped 24-Bone 3D Cel-Shaded Humanoids)
## into true transparent RGBA 8-direction sheets (S, SE, E, NE, N, NW, W, SW) + manifest.json + Visual QA board!
## Run via: Godot_v4.3-stable_win64_console.exe --rendering-driver opengl3 --path <proj> -s res://tools/codex_8dir_baker.gd

const DIRECTIONS := ["S", "SE", "E", "NE", "N", "NW", "W", "SW"]
const CELL_SIZE := 224 # Crisp 224x224 per cell -> 16 cols x 8 rows = 3584x1792 (<= 4096 safe for all GPUs!)

const SECT_IDS := ["kiem_ton", "luyen_hon", "co_than", "chu_tuoc", "tuyet_vuc", "cam_che"]
const NPC_IDS := ["npc_master", "npc_blacksmith", "npc_alchemist", "npc_auctioneer", "npc_banker", "npc_stable", "npc_merchant"]

# Locomotion sheet (16 cols x 8 rows) + Combat sheet (16 cols x 8 rows) for Playable Sects
const SECT_LOCO_CLIPS := [
	{"name": "Idle",     "frames": 4, "fps": 6.0},
	{"name": "Walk",     "frames": 6, "fps": 12.0},
	{"name": "Dash",     "frames": 2, "fps": 10.0},
	{"name": "Meditate", "frames": 2, "fps": 4.0},
	{"name": "Ride",     "frames": 2, "fps": 5.0},
]
const SECT_COMBAT_CLIPS := [
	{"name": "Attack1",   "frames": 4, "fps": 12.0},
	{"name": "Attack2",   "frames": 4, "fps": 12.0},
	{"name": "Attack3",   "frames": 4, "fps": 12.0},
	{"name": "CastSkill", "frames": 4, "fps": 10.0},
]
# Hub NPC sheet (6 cols x 8 rows = 1344x1792): Idle + subtle gesture CastSkill
const NPC_CLIPS := [
	{"name": "Idle",      "frames": 4, "fps": 5.5},
	{"name": "CastSkill", "frames": 2, "fps": 5.0},
]

func _initialize() -> void:
	call_deferred("_run_bake")

func _run_bake() -> void:
	var t0 := Time.get_ticks_msec()
	print("=== CODEX-TO-2D-SPRITES 8-DIR NANO BANANA BAKER START ===")
	var out_base := ProjectSettings.globalize_path("res://assets/textures/sprites_8dir")
	DirAccess.make_dir_recursive_absolute(out_base)

	# Build reusable transparent Orthographic SubViewport studio!
	var studio := _create_ortho_studio()
	root.add_child(studio["vp"])
	await process_frame

	var qa_previews: Array = [] # {id: String, img: Image} for Visual QA contact sheet!

	for sid in SECT_IDS:
		var preview := await _bake_character(studio, sid, out_base, false)
		if preview != null:
			qa_previews.append({"id": sid, "img": preview})

	for nid in NPC_IDS:
		var preview := await _bake_character(studio, nid, out_base, true)
		if preview != null:
			qa_previews.append({"id": nid, "img": preview})

	# Build Visual QA Inspection Board (Black + White + In-Game Grass rows per codex-to-2d-sprites/references/visual-qa.md!)
	_save_visual_qa_board(qa_previews, out_base + "/qa_banana_25d_board.png")

	var elapsed := float(Time.get_ticks_msec() - t0) / 1000.0
	print("=== CODEX-TO-2D-SPRITES BAKE COMPLETE: %d characters in %.2fs ===" % [qa_previews.size(), elapsed])
	quit(0)

func _create_ortho_studio() -> Dictionary:
	var vp := SubViewport.new()
	vp.own_world_3d = true
	vp.transparent_bg = true
	vp.msaa_3d = Viewport.MSAA_DISABLED
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.size = Vector2i(CELL_SIZE, CELL_SIZE)

	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.0, 0.0, 0.0, 0.0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#d8e6ff")
	env.ambient_light_energy = 1.15
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	env.glow_enabled = false
	var we := WorldEnvironment.new()
	we.environment = env
	vp.add_child(we)

	# Crisp 3-Point Anime Cel-Shading Studio Rig
	var key := DirectionalLight3D.new()
	key.light_color = Color("#fff8eb")
	key.light_energy = 1.55
	key.rotation_degrees = Vector3(-28.0, 26.0, 0.0)
	vp.add_child(key)

	var rim := DirectionalLight3D.new()
	rim.light_color = Color("#9be3ff")
	rim.light_energy = 1.15
	rim.rotation_degrees = Vector3(-16.0, -148.0, 0.0)
	vp.add_child(rim)

	var fill := DirectionalLight3D.new()
	fill.light_color = Color("#ffdcb8")
	fill.light_energy = 0.55
	fill.rotation_degrees = Vector3(12.0, -35.0, 0.0)
	vp.add_child(fill)

	# Fixed Orthographic 2.5D Camera (tight 2.72 framing so face, embroidered chest & back relics read razor-sharp!)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 2.72
	cam.near = 0.1
	cam.far = 30.0
	cam.look_at_from_position(Vector3(0.0, 2.55, 6.2), Vector3(0.0, 1.24, 0.0), Vector3.UP)
	cam.current = true
	vp.add_child(cam)

	var holder := Node3D.new()
	vp.add_child(holder)

	return {"vp": vp, "holder": holder, "cam": cam}

func _bake_character(studio: Dictionary, char_id: String, out_base: String, is_npc: bool) -> Image:
	var glb_path := "res://assets/models/chars/char_%s.glb" % char_id
	if not ResourceLoader.exists(glb_path):
		push_error("Missing GLB: " + glb_path)
		return null
	var sc = ResourceLoader.load(glb_path)
	if not (sc is PackedScene):
		return null

	var holder: Node3D = studio["holder"]
	for ch in holder.get_children():
		ch.queue_free()
	await process_frame

	var rig := RiggedCharController.new()
	holder.add_child(rig)
	rig.setup(sc as PackedScene, char_id, {}, false)
	await process_frame

	var char_dir := out_base + "/" + char_id
	DirAccess.make_dir_recursive_absolute(char_dir)

	var manifest := {
		"id": char_id,
		"pipeline": "codex-to-2d-sprites + Nano Banana 3D Cel-Shaded Projection",
		"cell_size": CELL_SIZE,
		"directions": DIRECTIONS,
		"sheets": {},
		"animations": {},
	}

	var qa_strip: Image = null
	if is_npc:
		qa_strip = await _bake_sheet(studio["vp"], holder, rig, NPC_CLIPS, char_dir + "/sheet_idle.png", "idle", manifest)
	else:
		qa_strip = await _bake_sheet(studio["vp"], holder, rig, SECT_LOCO_CLIPS, char_dir + "/sheet_loco.png", "loco", manifest)
		await _bake_sheet(studio["vp"], holder, rig, SECT_COMBAT_CLIPS, char_dir + "/sheet_combat.png", "combat", manifest)

	var f := FileAccess.open(char_dir + "/manifest.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(manifest, "\t"))
	f.close()
	print("  Baked 8-dir 2.5D sheets for %s (%s)" % [char_id, "NPC 6x8" if is_npc else "Sect 16x8 + 16x8"])
	return qa_strip

func _bake_sheet(vp: SubViewport, holder: Node3D, rig: RiggedCharController, clips: Array, out_png: String, sheet_key: String, manifest: Dictionary) -> Image:
	var total_cols := 0
	for c in clips:
		total_cols += int(c["frames"])
	var rows := DIRECTIONS.size() # 8 canonical directions: S, SE, E, NE, N, NW, W, SW
	var sheet_img := Image.create(total_cols * CELL_SIZE, rows * CELL_SIZE, false, Image.FORMAT_RGBA8)
	sheet_img.fill(Color(0.0, 0.0, 0.0, 0.0))

	# Also capture a 4-direction preview strip (S, SE, E, N) of Idle[0] for our Visual QA board!
	var preview_strip := Image.create(4 * CELL_SIZE, CELL_SIZE, false, Image.FORMAT_RGBA8)
	preview_strip.fill(Color(0.0, 0.0, 0.0, 0.0))
	var qa_dirs := [0, 1, 2, 4] # S, SE, E, N

	var col_cursor := 0
	for c in clips:
		var cname: String = str(c["name"])
		var fcnt: int = int(c["frames"])
		var fps: float = float(c["fps"])
		var anim_len := 0.8
		if rig.anim_player != null and rig.anim_player.has_animation(cname):
			var ares := rig.anim_player.get_animation(cname)
			if ares != null:
				anim_len = maxf(0.1, ares.length)
		manifest["animations"][cname] = {
			"sheet": sheet_key,
			"start_col": col_cursor,
			"frames": fcnt,
			"fps": fps,
			"duration": float(fcnt) / fps,
		}

		for fi in range(fcnt):
			var sample_t := (float(fi) / float(maxi(1, fcnt))) * anim_len
			if not (cname in RiggedCharController.LOOPING_ANIMS) and fcnt > 1:
				sample_t = (float(fi) / float(fcnt - 1)) * anim_len * 0.92
			if rig.anim_player != null and rig.anim_player.has_animation(cname):
				rig.anim_player.play(cname)
				rig.anim_player.seek(sample_t, true)
				rig.anim_player.pause()

			for di in range(rows):
				# Exact canonical rotation: 0=S (front facing +Z camera), 1=SE (+45), 2=E (+90 right), ..., 7=SW (+315)
				holder.rotation.y = float(di) * (TAU / 8.0)
				vp.render_target_update_mode = SubViewport.UPDATE_ONCE
				await process_frame
				RenderingServer.force_draw(false)
				var frame_img: Image = vp.get_texture().get_image()
				if frame_img.get_format() != Image.FORMAT_RGBA8:
					frame_img.convert(Image.FORMAT_RGBA8)
				sheet_img.blit_rect(frame_img, Rect2i(0, 0, CELL_SIZE, CELL_SIZE), Vector2i((col_cursor + fi) * CELL_SIZE, di * CELL_SIZE))
				if cname == "Idle" and fi == 0 and di in qa_dirs:
					var slot := qa_dirs.find(di)
					preview_strip.blit_rect(frame_img, Rect2i(0, 0, CELL_SIZE, CELL_SIZE), Vector2i(slot * CELL_SIZE, 0))
		col_cursor += fcnt

	sheet_img.save_png(out_png)
	manifest["sheets"][sheet_key] = {
		"file": out_png.get_file(),
		"cols": total_cols,
		"rows": rows,
		"width": sheet_img.get_width(),
		"height": sheet_img.get_height(),
	}
	return preview_strip

func _save_visual_qa_board(previews: Array, out_path: String) -> void:
	if previews.is_empty():
		return
	var pw := 4 * CELL_SIZE
	var ph := CELL_SIZE
	# Lay out in 2 columns of characters across dark, light, and grass backgrounds (codex-to-2d-sprites QA!)
	var cols := 2
	var rows := int(ceil(float(previews.size()) / float(cols)))
	var board := Image.create(cols * pw, rows * ph, false, Image.FORMAT_RGBA8)
	for r in range(rows):
		for c in range(cols):
			var idx := r * cols + c
			var bg := Color("#161926") if ((r + c) % 3 == 0) else (Color("#dce6f2") if ((r + c) % 3 == 1) else Color("#36593a"))
			board.fill_rect(Rect2i(c * pw, r * ph, pw, ph), bg)
			if idx < previews.size():
				var pimg: Image = previews[idx]["img"]
				board.blend_rect(pimg, Rect2i(0, 0, pw, ph), Vector2i(c * pw, r * ph))
	board.save_png(out_path)
	print("Saved Visual QA Board (S / SE / E / N on dark, light & grass): " + out_path)
