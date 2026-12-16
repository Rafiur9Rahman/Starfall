extends RefCounted
## The hood, robe, sleeves and boots are separate pieces of original pixel art.
## Assemble the walking poses and blink in a single sheet at startup.
const CELL := Vector2i(40, 60)
const ANCHOR := Vector2i(20, 56)
const IDLE := 1
const BLINK := 3
const SOUTH := 0
const WEST := 1
const EAST := 2
const NORTH := 3
const INK := Color("100821")
const PALETTE := {
	"#":"100821", "n":"191338", "p":"241b52", "i":"322778", "v":"463699",
	"b":"584ac6", "c":"938cf0", "a":"c1e1ff", "d":"2b103e", "m":"53165d",
	"r":"81227b", "s":"bd419e", "k":"100a20", "f":"27142c", "e":"6c3138",
	"w":"fff8bf", "l":"ffdf62", "g":"e69928", "o":"a24e22", "h":"562632",
	"t":"391937", "u":"ffe6bd", "y":"ffbd53"
}
# From the outside edge to the centre seam.
const HOOD := [
	".............coo", "...........acbbb", "..........cbvvbb",
	".........cbvvvbb", "........abvivvvb", ".......ccvivvvvv",
	"......cbvivvivvv", ".....acviiivivvv", ".....bvivgiiivvv",
	"....acvvgliiivvv", "....bviiiogiiivv", "...cbviipiiiivvv",
	"...cviiipiiiogll", "..acviiipiogllgg", "..cbiiipiglggooh",
	".acviiipglgohtff", ".cbiiipglotfffff", ".cviiiglofkeeyfk",
	".bviipgofkkewwek", ".bviiipofkkewwek", ".viiippoffkgllek",
	".bvipppnnfkeogfk", "..iippnnnfkkkkkk", "...ppnnddmfkkkkk",
	".....nddmrrmdfff", ".......dmrssrmmm", ".........dmrrssr",
	"...........dmmmr"
]
const BACK := [
	".............coo", "...........acbbb", "..........cbvvbb",
	".........cbvvvbb", "........abvivvvb", ".......ccvivvvvv",
	"......cbvivvivvv", ".....acviiivivvv", ".....bvivgiiivvv",
	"....acvvgliiivvv", "....bviiiogiiivv", "...cbviipiiiivvv",
	"...cviiipiiiivvv", "..acviiipiiiivvo", "..cbiiipiipiiiig",
	".acviiipiiiipigl", ".cbiiipiiiiiglll", ".cviiiiipiipglll",
	".bviiipippipiiog", ".bviippinppiippo", ".viiipppinnnnppp",
	".bvippnnppiiiiii", "..iipngggoopppii", "...pppooggggggoo",
	".....nnnnpppoggg", ".......dmrssrmmm", ".........dmrrssr",
	"...........dmmmr"
]
const PROFILE := [
	".............gggo", "...........acbbvbbo", "..........cbvviivvvb",
	".........acviivvvivvb", "........cbviiviiivvvvv", ".......abviivipiiiibvvv",
	"......cbviiviiipiiivvvvi", ".....acviiviiiipiiiivvivi", "....acviiiviiivipiiivivii",
	"....bviiiivigiiipiiiiiivii", "...cbivvvvvgliiiiipiiiiiip",
	"...avvvvviiogiiiiiippivviip", "..cbiiiivvviiiiiiiiiipvviip",
	"..cviiiiiiviiiiiigiiiipviiip", ".abvggggoiiiiiipigiiiiiipipp",
	".cvglgglggoiiiiggllgoiiiippip", ".vgooffhggooiiiigloiiiiippnn",
	".ghffkfffooooiiiigiiiippnnnp", ".ffeyykffhhoooippppippnnnnpp",
	".ffgwlkfkffhhooppppnnnnpppii", ".ffglykkffkkhhopnnnnnppppiii",
	"..ffhhffkkkfffhhnnnnppppiiii", "...fkkkkfffddmmrmpiiiiiiiipp",
	"....fffffddmrssrmmmmmggooop", "......ddmmrssrrmmmdmmogggo",
	".......mrrssrmmmdddmmmmdd", ".........mrmmmmmrrmdd",
	"...........dddddmmmd"
]
const ROBE := [
	".....dmrrrmdmmm", "....rmmdppignnp", "....mdpvvvogogg",
	"....mpvvviogopn", "....mpvviiglmii", "...nppviigopiii",
	"...npiiigopvivi", "..dnpviiipvivvi", "..dnpvvgviiivvi",
	".mdnpiigiiipvii", ".rdnpiiiiipppvi", ".rdnpviipgippip",
	"mmdppviipgpiipp", "mmdpiiipglgiipp", "mddpgggoigiiipp",
	"mdnpnooggggoiii", "dnppnnnnooggggg", "d.....nnnnnnooo"
]
const CAPE := [
	"....drmrrrssmmm", "....rmdmddmmmmr", "....mdpvvvbbbbb",
	"....mpvvvviivvv", "....mpvviipiiiv", "...nppviipiiiiv",
	"...npiiivppiiog", "..dnpviivpiiogl", "..dnpvvippiglll",
	".mdnpiigpppogll", ".rdnpiiiipiiogl", ".rdnpviipppiiog",
	"mmdppviiippiiio", "mmdpiiipiippipp", "mddpgggoiiippip",
	"mdnpnooggggoiii", "dnppnnnnooggggg", "d.....nnnnnnooo"
]
const BOOT := ["hpppnn","ogggoh","heoehh","thhhht","hheeeh","oygooh","oggooh","thhhht"]
const ARM := ["..bviip",".cggoop",".bvviip","bvviipn","viippnp","ggggiip","lyyggop","ouuyhh.",".yyehh.","..hh..."]
const SIDE_ROBE := [
	"....mmrrrrrrmmmdmmrrmm",".....dmmmmddmmdppdmmrmm","....ppvvipohppvippdmmmr",
	"....pvviiggppvviippddmm","....pviiggppviippviippdm","...pviiggppviippviippddm",
	"...pviigppviippviippdddmm","..pviiogpvippviiippiipndm","..pviigppvippviiippiipndmm",
	"..pviogpviipviiippiiipndmm","..pviogipviippiippiiipndmm","..pviogpviippiippiiipnndmm",
	".pviigoipviippiipiiipnndmm",".piiiggpviippiipiiiipnndm",".pggogggiiiiippiiiippnndm",
	"..noggggggoooooiiippnndm","...nnnnooggggggggggnndmm","........nnnnnnnoonnndm"
]

func _stamp(img: Image, rows: Array, x: int, y: int, mirror := false, darken := 0.0) -> void:
	for j in rows.size():
		var row: String = rows[j]
		for i in row.length():
			var key := row[i]
			if key != ".":
				var color := Color(PALETTE[key]).darkened(darken)
				img.set_pixel(x-i if mirror else x+i, y+j, color)

func _pose(direction: int, phase: int, blink := false) -> Image:
	var pose := Image.create(CELL.x, CELL.y, false, Image.FORMAT_RGBA8)
	var cx := ANCHOR.x
	var head := ANCHOR.y - 53 - absi(phase)
	var body := head + 27
	var foot := ANCHOR.y - BOOT.size()
	if direction == WEST or direction == EAST:
		_stamp(pose, BOOT, cx - 2 + phase * 7, foot - maxi(0,phase)*3, false, 0.35)
		_stamp(pose, BOOT, cx - 5 - phase * 7, foot + mini(0,phase)*3)
		_stamp(pose, SIDE_ROBE, cx-12, body)
		_stamp(pose, ARM, cx-4+phase*4, body+3)
		_stamp(pose, PROFILE, cx-15, head)
		if direction == EAST:
			pose.flip_x()
	else:
		var rear := direction == NORTH
		for sign_x in [-1,1]:
			var mirror: bool = sign_x == 1
			var back_foot: bool = phase == sign_x
			_stamp(pose, BOOT, cx+sign_x*9-int(mirror), foot - (4 if back_foot else 0),
				mirror, 0.28 if back_foot else 0.0)
			_stamp(pose, CAPE if rear else ROBE, cx+sign_x*15-int(mirror), body, mirror, 0.16 if mirror else 0.0)
			_stamp(pose, ARM, cx+sign_x*14-int(mirror), body+3+phase*sign_x, mirror, 0.18 if mirror else 0.0)
			_stamp(pose, BACK if rear else HOOD, cx+sign_x*16-int(mirror), head, mirror, 0.22 if mirror else 0.0)
	if blink:
		const CLOSED := ["kkkk", "kkkk", "egge", "kkkk", "kkkk"]
		_stamp(pose, CLOSED, cx-5, head+17)
		_stamp(pose, CLOSED, cx+1, head+17)
	# One shared silhouette keeps arms from leaving double outlines on the coat.
	var outlined := pose.duplicate() as Image
	for y in range(1, CELL.y-1):
		for x in range(1, CELL.x-1):
			if pose.get_pixel(x,y).a == 0:
				continue
			for offset in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				var p: Vector2i = Vector2i(x,y) + offset
				if pose.get_pixelv(p).a == 0:
					outlined.set_pixelv(p,INK)
	return outlined

func sheet() -> ImageTexture:
	const DIRECTIONS := 4
	const POSES := 3
	var img := Image.create(CELL.x * (POSES + 1), CELL.y * DIRECTIONS, false, Image.FORMAT_RGBA8)
	for row in DIRECTIONS:
		for col in POSES:
			img.blit_rect(_pose(row, col-IDLE), Rect2i(Vector2i.ZERO, CELL), Vector2i(col,row) * CELL)
	img.blit_rect(_pose(SOUTH, 0, true), Rect2i(Vector2i.ZERO, CELL), Vector2i(BLINK * CELL.x, 0))
	return ImageTexture.create_from_image(img)
