extends RefCounted
## Each scene is a texture atlas with independent, ground-aligned meshes.
## Keep just its meshes for the life of the catalog. Never attach a whole pack.
const ROOT := "res://assets/models/dai_viet/"
const PACKS := {
	"highland":["brocade_guard"],
	"ranger":["archer"],
	"village":["elder","porter","healer","monk","pilgrim","smith"],
	"market":["woodcutter","hunter","fisher","weaver","traveler","fruit_seller"],
	"marsh":["river_wraith","jade_toad","night_snake","winged_fiend","cave_imp","frost_wolf"],
	"grove":["boar","tree_spirit","willow_ghost","tiger","spider","cobra"],
	"wilds":["carp","nine_tails","old_ent","green_serpent","ogre","rock_guard"],
	"abyss":["river_dragon","white_ghost","shade","crab","hydra","harpy"],
	"bazaar":["lantern","basket","jar","stall","incense","direction"],
	"garden":["lotus","buds","bridge","moss_rock","willow","toro"],
	"pond":["koi","catfish","turtle","goose","kingfisher","frog"],
	"temple":["jetty","bamboo","pagoda","stilt_house","palm","banana"],
	"farm":["buffalo","horse","rooster","dog","goat","village_cat"],
	"ridge":["chest","spire_a","spire_b","spire_c"],
	"blades":["sword_thanh_lien","sword_xich_viem","sword_u_minh","sword_van_moc","sword_thien_loi"]
}
var _meshes := {}
var _pack_by_piece := {}

func _init() -> void:
	for pack in PACKS:
		for piece in PACKS[pack]:
			_pack_by_piece[piece] = pack

func make(piece: String, span := 1.0) -> MeshInstance3D:
	if not _meshes.has(piece):
		if not _pack_by_piece.has(piece):
			push_error("Unknown Đại Việt model "+piece)
			return null
		var scene := load(ROOT+_pack_by_piece[piece]+".glb") as PackedScene
		if not scene:
			return null
		var group := scene.instantiate()
		for part: MeshInstance3D in group.find_children("*","MeshInstance3D",true,false):
			_meshes[String(part.name)] = part.mesh
		group.free()
	if not _meshes.has(piece):
		push_error("Missing Đại Việt mesh "+piece)
		return null
	var model := MeshInstance3D.new()
	model.name = "Viet_"+piece
	model.mesh = _meshes[piece]
	model.scale = Vector3.ONE*span
	return model
