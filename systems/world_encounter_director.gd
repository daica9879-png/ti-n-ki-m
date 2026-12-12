class_name WorldEncounterDirector
extends Node3D
## Dynamic Spatial Monster Ecology & Spirit Vein Director for Expanded 128m–640m Worlds!
## Streams 12–16 monster camps/flocks dynamically around the player (25–38 live active enemies),
## handles automatic camp respawns, Spirit Vein Shrine rewards, and Sub-Region POI announcements!

const ENEMY_SCENE := preload("res://entities/enemy/enemy.tscn")

const ACTIVATE_RADIUS := 92.0
const SLEEP_RADIUS := 118.0

var world_spec: WorldSpec = null
var catalog: ModelCatalog = null
var player: Node3D = null
var max_active_enemies: int = 36

## Runtime camp records: Array of Dictionary
var camps: Array[Dictionary] = []
var pois: Array[Dictionary] = []
var current_subregion: String = ""

var _shrines_root: Node3D = null
var _enemies_root: Node3D = null
var _tick_accum: float = 0.0
var _frontier := false
var _respawning: Array[Dictionary] = []
var _cleared_until := {}

func setup(p_spec: WorldSpec, p_catalog: ModelCatalog, p_player: Node3D) -> void:
	world_spec = p_spec
	catalog = p_catalog
	player = p_player
	if _shrines_root == null:
		_shrines_root = Node3D.new()
		_shrines_root.name = "SpiritVeinShrines"
		add_child(_shrines_root)
	if _enemies_root == null:
		_enemies_root = Node3D.new()
		_enemies_root.name = "DynamicEncounterEnemies"
		add_child(_enemies_root)

func clear_zone() -> void:
	_respawning.clear()
	camps.clear()
	pois.clear()
	current_subregion = ""
	if _shrines_root:
		for c in _shrines_root.get_children():
			c.queue_free()
	if _enemies_root:
		for e in _enemies_root.get_children():
			e.queue_free()

func configure_zone(zdict: Dictionary) -> void:
	clear_zone()
	_frontier = zdict.get("biome") == "frontier"
	for p in zdict.get("pois", []):
		if p is Dictionary:
			pois.append(p)

	for c_raw in zdict.get("camps", []):
		if not (c_raw is Dictionary):
			continue
		var pos_arr: Array = c_raw.get("pos", [0.0, 0.0])
		var cx := float(pos_arr[0])
		var cz := float(pos_arr[1])
		var cy := world_spec.sample_walkable_height(cx, cz) if world_spec else 0.0
		if cy < -15.0:
			cy = 2.0 # Floating cosmic encounter pod between continents!

		var has_vein := bool(c_raw.get("vein", false))
		var shrine_node: Node3D = null
		if has_vein and catalog != null and not _frontier:
			shrine_node = _spawn_spirit_vein_shrine(Vector3(cx, cy, cz), String(c_raw.get("name", "Linh Mạch")))

		var id := String(c_raw.get("id","camp"))
		var remaining := maxf(0.0,(float(_cleared_until.get(id,0))-Time.get_ticks_msec())/1000.0)
		camps.append({
			"id": id,
			"name": String(c_raw.get("name", "Ổ Quái")),
			"pos": Vector3(cx, cy, cz),
			"models": c_raw.get("models", []),
			"roles": c_raw.get("roles", ["yeu_binh", "yeu_binh"]),
			"respawn_dur": float(c_raw.get("respawn", 40.0)),
			"respawn_timer": remaining,
			"cleared": remaining > 0.0,
			"active": false,
			"vein": has_vein,
			"shrine": shrine_node,
			"members": [],
		})
		if remaining>0.0:
			_respawning.append(camps.back())

	# Immediately populate camps inside starting radius so the world is alive on frame 1!
	_update_spatial_camps(0.0)
	_update_subregion()

func _spawn_spirit_vein_shrine(pos: Vector3, camp_name: String) -> Node3D:
	var root := Node3D.new()
	root.position = pos
	_shrines_root.add_child(root)

	var shrine := catalog.spawn_raw(&"spirit_vein", 1.05)
	root.add_child(shrine)

	var lgt := OmniLight3D.new()
	lgt.light_color = Color(0.35, 1.0, 0.85)
	lgt.light_energy = 2.8
	lgt.omni_range = 12.0
	lgt.position = Vector3(0.0, 2.8, 0.0)
	root.add_child(lgt)

	var lbl := Label3D.new()
	lbl.text = "❖ Linh Mạch: %s ❖\n(Diệt Quái Nhận Thưởng Tu Vi)" % camp_name
	lbl.position = Vector3(0.0, 4.8, 0.0)
	lbl.pixel_size = 0.0075
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.modulate = Color(0.55, 1.0, 0.88)
	lbl.outline_size = 8
	lbl.outline_modulate = Color(0.04, 0.08, 0.12, 0.9)
	root.add_child(lbl)
	return root

func _process(delta: float) -> void:
	if camps.is_empty():
		return
	for i in range(_respawning.size()-1,-1,-1):
		var camp := _respawning[i]
		camp.respawn_timer = maxf(0.0,float(camp.respawn_timer)-delta)
		if camp.respawn_timer <= 0.0:
			camp.cleared = false
			_cleared_until.erase(camp.id)
			_respawning.remove_at(i)

	_tick_accum += delta
	if _tick_accum >= 0.45:
		_tick_accum = 0.0
		_update_spatial_camps(delta)
		_update_subregion()

func _update_spatial_camps(_delta: float) -> void:
	if player == null or not is_instance_valid(player):
		return
	var ppos := player.global_position
	var live_count := get_active_enemy_count()

	for c in camps:
		var cpos: Vector3 = c["pos"] as Vector3
		var dist := Vector2(ppos.x - cpos.x, ppos.z - cpos.z).length()

		if _frontier:
			if c.vein:
				if dist <= SLEEP_RADIUS and not is_instance_valid(c.shrine):
					c.shrine = _spawn_spirit_vein_shrine(cpos,c.name)
				elif dist > SLEEP_RADIUS and is_instance_valid(c.shrine):
					c.shrine.queue_free()
					c.shrine = null
			if dist > SLEEP_RADIUS and not c.active:
				continue

		# Clean dead references
		var alive: Array = []
		for m in c["members"]:
			if is_instance_valid(m):
				alive.append(m)
		c["members"] = alive

		if bool(c["active"]):
			if dist > SLEEP_RADIUS:
				# Sleep camp smoothly when far behind player
				for m in alive:
					m.queue_free()
				c["members"] = []
				c["active"] = false
				live_count = get_active_enemy_count()
		else:
			if not bool(c["cleared"]) and dist <= ACTIVATE_RADIUS and live_count < max_active_enemies:
				_activate_camp(c)
				live_count = get_active_enemy_count()

func _activate_camp(c: Dictionary) -> void:
	var roles: Array = c["roles"]
	var center: Vector3 = c["pos"] as Vector3
	var cid: String = String(c["id"])
	var spawned: Array = []
	var n := roles.size()

	for i in range(n):
		var ang := (TAU / float(maxi(1, n))) * float(i) + randf_range(-0.3, 0.3)
		var rad := 0.0 if (i == 0 and n == 1) else randf_range(2.6, 6.2)
		var px := center.x + cos(ang) * rad
		var pz := center.z + sin(ang) * rad
		var gy := world_spec.sample_walkable_height(px, pz) if world_spec else center.y
		if gy < -15.0:
			gy = center.y

		var enemy := ENEMY_SCENE.instantiate()
		_enemies_root.add_child(enemy)
		enemy.global_position = Vector3(px, gy + 0.14, pz)
		enemy.camp_id = cid
		enemy.home_pos = Vector3(px, gy, pz)
		var look := String(c.models[i]) if i < c.models.size() else ""
		enemy.setup_3d_enemy(String(roles[i]), world_spec, catalog, look)
		enemy.enemy_defeated.connect(_on_camp_enemy_defeated)
		spawned.append(enemy)

	if _frontier and c.vein:
		Events.notification_pushed.emit("Tranh đoạt linh mạch "+str(c.name)+"   ·   Hạ thủ lĩnh và hộ vệ")
	c["members"] = spawned
	c["active"] = true

func _on_camp_enemy_defeated(enemy: Node, cid: String) -> void:
	for c in camps:
		if String(c["id"]) != cid:
			continue
		var rem: Array = []
		for m in c["members"]:
			if is_instance_valid(m) and m != enemy:
				rem.append(m)
		c["members"] = rem
		if rem.is_empty():
			c["active"] = false
			c["cleared"] = true
			c["respawn_timer"] = float(c["respawn_dur"])
			_respawning.append(c)
			if _frontier:
				_cleared_until[cid] = Time.get_ticks_msec()+int(float(c.respawn_dur)*1000)
			if bool(c["vein"]):
				# Spirit Vein Captured Reward!
				GameState.add_qi(180.0)
				GameState.spirit_stones += 60
				GameState.add_pressure(100.0)
				GameState.heal_pct(0.35)
				Events.notification_pushed.emit("✦ CHIẾM LĨNH LINH MẠCH [%s]! +180 Tu Vi · +60 Linh Thạch · Đầy Linh Áp [R]! ✦" % String(c["name"]))
		break

func _update_subregion() -> void:
	if player == null or not is_instance_valid(player) or pois.is_empty():
		return
	var p := player.global_position
	var best_name := ""
	var best_d := 1e9
	for poi in pois:
		var pa: Array = poi.get("pos", [0.0, 0.0])
		var d := Vector2(p.x - float(pa[0]), p.z - float(pa[1])).length()
		if d <= float(poi.get("radius", 24.0)) and d < best_d:
			best_d = d
			best_name = String(poi.get("name", ""))
	if best_name != "" and best_name != current_subregion:
		current_subregion = best_name
		Events.subregion_changed.emit(best_name)

func get_active_enemy_count() -> int:
	return _enemies_root.get_child_count() if _enemies_root != null else 0

func get_camp_count() -> int:
	return camps.size()
