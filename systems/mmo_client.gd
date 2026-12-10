extends Node
## Autoload: MmoClient (Ported from ti-n-ki-m)
## Native Godot 4 WebSocketPeer client compatible with ws://127.0.0.1:5188 MMO Co-op Boss server ([F6]).

signal status_changed(connected: bool, url: String, online_count: int)

var ws: WebSocketPeer = null
var connected: bool = false
var server_url: String = "ws://127.0.0.1:5188"
var online_count: int = 1
var _was_open: bool = false

func toggle_connection(url: String = "") -> void:
	if connected or ws != null:
		disconnect_from_server()
		Events.notification_pushed.emit("Đã ngắt kết nối máy chủ MMO [F6]")
	else:
		connect_to_server(url)
		Events.notification_pushed.emit("Đang kết nối máy chủ MMO (%s)..." % server_url)

func connect_to_server(url: String = "") -> void:
	if url.strip_edges() != "":
		server_url = url.strip_edges()
	disconnect_from_server(false)
	ws = WebSocketPeer.new()
	if ws.connect_to_url(server_url) != OK:
		ws = null
		connected = false
		status_changed.emit(false, server_url, 1)

func disconnect_from_server(notify: bool = true) -> void:
	if ws != null:
		ws.close()
		ws = null
	connected = false
	_was_open = false
	online_count = 1
	if notify:
		status_changed.emit(false, server_url, 1)

func _process(_delta: float) -> void:
	if ws == null:
		return
	ws.poll()
	var st := ws.get_ready_state()
	if st == WebSocketPeer.STATE_OPEN:
		if not _was_open:
			_was_open = true
			connected = true
			status_changed.emit(true, server_url, online_count)
			Events.notification_pushed.emit("✦ Kết nối MMO Co-op thành công (%s)! ✦" % server_url)
		while ws.get_available_packet_count() > 0:
			var raw := ws.get_packet().get_string_from_utf8()
			var parsed: Variant = JSON.parse_string(raw)
			if parsed is Dictionary and parsed.has("onlineCount"):
				online_count = int(parsed["onlineCount"])
	elif st == WebSocketPeer.STATE_CLOSED:
		if _was_open:
			disconnect_from_server(true)
		else:
			ws = null
			Events.notification_pushed.emit("Chưa mở MMO Server (ws://127.0.0.1:5188) — tiếp tục chơi Offline!")
			status_changed.emit(false, server_url, 1)
