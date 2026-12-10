extends Node
## Autoload: MmoClient
## Native Godot 4 WebSocketPeer client 100% wire-compatible with ma-kiem-luc/server/mmoServer.mjs (ws://127.0.0.1:5188)

signal status_changed(connected: bool, url: String, online_count: int)
signal remote_chat(sender: String, realm_index: int, text: String)
signal system_notice(text: String, color: String)
signal pvp_hit_received(from_id: String, from_name: String, dmg: int, element: String)
signal coop_boss_hit(zone_id: String, archetype: String, dmg: int, from_name: String)

var ws: WebSocketPeer = null
var connected: bool = false
var _was_open: bool = false
var server_url: String = "ws://127.0.0.1:5188"
var self_id: String = ""
var online_count: int = 1
var remote_players: Dictionary = {} # id -> Dictionary
var _sync_accum: float = 0.0

func connect_to_server(url: String = "") -> void:
	if url.strip_edges() != "":
		server_url = url.strip_edges()
	disconnect_from_server(false)
	ws = WebSocketPeer.new()
	var err := ws.connect_to_url(server_url)
	if err != OK:
		ws = null
		connected = false
		_was_open = false
		status_changed.emit(false, server_url, 1)

func disconnect_from_server(notify: bool = true) -> void:
	if ws != null:
		ws.close()
		ws = null
	connected = false
	_was_open = false
	self_id = ""
	remote_players.clear()
	online_count = 1
	if notify:
		status_changed.emit(false, server_url, 1)

func _process(_delta: float) -> void:
	if ws == null:
		return
	ws.poll()
	var state := ws.get_ready_state()
	if state == WebSocketPeer.STATE_OPEN:
		if not _was_open:
			_was_open = true
			connected = true
			status_changed.emit(true, server_url, maxi(1, online_count))
		while ws.get_available_packet_count() > 0:
			var raw := ws.get_packet().get_string_from_utf8()
			_handle_message(raw)
	elif state == WebSocketPeer.STATE_CLOSED:
		if _was_open or connected:
			disconnect_from_server(true)
		else:
			ws = null
			status_changed.emit(false, server_url, 1)

func _handle_message(raw: String) -> void:
	var msg = JSON.parse_string(raw)
	if not (msg is Dictionary):
		return
	var mtype := str(msg.get("type", ""))
	if mtype == "welcome":
		self_id = str(msg.get("id", ""))
		online_count = int(msg.get("onlineCount", 1))
		remote_players.clear()
		for rp in msg.get("players", []):
			if rp is Dictionary and rp.has("id"):
				var norm := _normalize_remote(rp)
				remote_players[norm["id"]] = norm
		status_changed.emit(true, server_url, online_count)
	elif mtype == "player_state" and msg.get("state") is Dictionary:
		var norm := _normalize_remote(msg["state"])
		if norm["id"] != self_id:
			norm["last_seen"] = Time.get_ticks_msec()
			remote_players[norm["id"]] = norm
			online_count = remote_players.size() + 1
	elif mtype == "player_left":
		remote_players.erase(str(msg.get("id", "")))
		online_count = int(msg.get("onlineCount", remote_players.size() + 1))
		status_changed.emit(true, server_url, online_count)
	elif mtype == "chat":
		remote_chat.emit(str(msg.get("sender", "Đạo Hữu")), int(msg.get("realmIndex", 0)), str(msg.get("text", "")))
	elif mtype == "system_notice":
		system_notice.emit(str(msg.get("text", "")), str(msg.get("color", "#ffd166")))
	elif mtype == "pvp_hit":
		pvp_hit_received.emit(str(msg.get("fromId", "")), str(msg.get("fromName", "Đối Thủ")), int(msg.get("dmg", 15)), str(msg.get("element", "hoa")))
	elif mtype == "boss_hit":
		coop_boss_hit.emit(str(msg.get("zoneId", "")), str(msg.get("archetype", "")), int(msg.get("dmg", 0)), str(msg.get("fromName", "Đồng Đạo")))

func _normalize_remote(rp: Dictionary) -> Dictionary:
	var app: Dictionary = rp.get("appearance", {})
	return {
		"id": str(rp.get("id", "")),
		"name": str(rp.get("name", "Đạo Hữu")),
		"sect": str(rp.get("sect", "kiem_ton")),
		"appearance": {
			"gender": str(app.get("gender", "male")),
			"hair_style": str(app.get("hairStyle", app.get("hair_style", "topknot"))),
			"hair_color": str(app.get("hairColor", app.get("hair_color", "#141722"))),
			"robe_color": str(app.get("robeColor", app.get("robe_color", "#dce8f8"))),
			"trim_color": str(app.get("trimColor", app.get("trim_color", "#ffd166"))),
			"scarf_color": str(app.get("scarfColor", app.get("scarf_color", "#ff3b5c"))),
			"skin_color": str(app.get("skinColor", app.get("skin_color", "#f4d3b8"))),
			"aura_color": str(app.get("auraColor", app.get("aura_color", "#ff5a5f"))),
		},
		"zone_id": str(rp.get("zoneId", rp.get("zone_id", "hang_nhac_son"))),
		"x": float(rp.get("x", 38.5)),
		"y": float(rp.get("y", 44.5)),
		"yaw": float(rp.get("yaw", -1.57)),
		"level": int(rp.get("level", 1)),
		"realm_index": int(rp.get("realmIndex", rp.get("realm_index", 0))),
		"hp": float(rp.get("hp", 100.0)),
		"max_hp": float(rp.get("maxHp", rp.get("max_hp", 100.0))),
		"weapon_el": str(rp.get("weaponEl", rp.get("weapon_el", "hoa"))),
		"weapon_tier": int(rp.get("weaponTier", rp.get("weapon_tier", 1))),
		"mount_id": str(rp.get("mountId", rp.get("mount_id", "none"))),
		"is_mounted": bool(rp.get("isMounted", rp.get("is_mounted", false))),
		"avatar_id": str(rp.get("avatarId", rp.get("avatar_id", "kiem_tien"))),
		"avatar_active": bool(rp.get("avatarActive", rp.get("avatar_active", false))),
		"meditating": bool(rp.get("meditating", false)),
		"slashing": bool(rp.get("slashing", false)),
		"pvp_enabled": bool(rp.get("pvpEnabled", rp.get("pvp_enabled", false))),
		"last_seen": Time.get_ticks_msec(),
	}

func _send_json(payload: Dictionary) -> void:
	if not connected or ws == null or ws.get_ready_state() != WebSocketPeer.STATE_OPEN:
		return
	ws.send_text(JSON.stringify(payload))

func tick_send_state(dt: float, p: Dictionary, max_hp: float, weapon_el: String, weapon_tier: int, is_slashing: bool) -> void:
	if not connected or ws == null or ws.get_ready_state() != WebSocketPeer.STATE_OPEN:
		return
	_sync_accum += dt
	if _sync_accum < 0.055:
		return
	_sync_accum = 0.0
	var app: Dictionary = p["appearance"]
	var wire_state := {
		"name": p["name"],
		"sect": p["sect"],
		"appearance": {
			"gender": app["gender"],
			"hairStyle": app["hair_style"],
			"hairColor": app["hair_color"],
			"robeColor": app["robe_color"],
			"trimColor": app["trim_color"],
			"scarfColor": app["scarf_color"],
			"skinColor": app["skin_color"],
			"auraColor": app["aura_color"],
		},
		"zoneId": p["zone_id"],
		"x": p["x"],
		"y": p["y"],
		"yaw": p["yaw"],
		"level": p["level"],
		"realmIndex": p["realm_index"],
		"hp": p["hp"],
		"maxHp": max_hp,
		"weaponEl": weapon_el,
		"weaponTier": weapon_tier,
		"mountId": p["selected_mount"],
		"isMounted": p["is_mounted"],
		"avatarId": p["selected_avatar"],
		"avatarActive": float(p["avatar_active_timer"]) > 0.0,
		"meditating": p["meditating"],
		"slashing": is_slashing,
		"pvpEnabled": p["pvp_enabled"],
	}
	_send_json({"type": "state", "state": wire_state})

	var now := Time.get_ticks_msec()
	for id in remote_players.keys():
		if now - int(remote_players[id]["last_seen"]) > 12000:
			remote_players.erase(id)

func send_chat(text: String) -> void:
	_send_json({"type": "chat", "text": text})

func send_pvp_hit(target_id: String, dmg: int, element: String) -> void:
	_send_json({"type": "pvp_hit", "targetId": target_id, "dmg": dmg, "element": element})

func send_boss_hit(zone_id: String, archetype: String, dmg: int) -> void:
	_send_json({"type": "boss_hit", "zoneId": zone_id, "archetype": archetype, "dmg": dmg})

func broadcast_event(text: String, color: String = "#ffd166") -> void:
	_send_json({"type": "broadcast_event", "text": text, "color": color})
