extends RefCounted
## Hand-pixelled heads at the world viewport's native scale. The centre of
## the collar is the anchor. Lowercase e/i and w mark the blinking eye.
const PAINT := {
	"#": "1c192a",
	"d": "332336",
	"h": "553243",
	"k": "835049",
	"g": "da8750",
	"t": "ffcf7f",
	"a": "9b4840",
	"b": "df7853",
	"p": "f9a870",
	"s": "ffda98",
	"m": "832e38",
	"e": "231728",
	"i": "5e3d31",
	"w": "fff6d8",
	"c": "bd5c48",
	"u": "783c42",
	"r": "9e2938",
	"R": "e14932",
	"Y": "ff873e",
	"L": "f5dfac",
	"U": "807383",
	"G": "bdbbbb",
	"W": "fff4d7",
	"j": "28445a",
	"v": "337284",
	"V": "73b0ae",
	"N": "445772",
	"B": "2a3046",
	"T": "c17936",
	"o": "fcaf49",
	"Z": "955734",
}
const YOUTH := [
	[
		".......##...###...",
		"...#..#gh###kh#...",
		"..#t##ggkhhdhh##..",
		"...gtkhdhhkhkhdh#.",
		".#ggkhhkhdhhhdddh#",
		"tkhhkgkhddhdhhdd#.",
		".khdkghdhbhphahdh#",
		"#khhdhhdhbpbbphdd#",
		"ghdhdbbdpppsppbdh#",
		".hdhbduubppbuudh#.",
		".hdbsbbbpsppbbpbh.",
		".#babweepspweebp#.",
		"..abpwiisspwiibb#.",
		".#hbbpsppsspppb#..",
		"..#hbcpppbpppmp#..",
		"....#bpppmmppb#...",
		".....#bbppppb#....",
		".......#aabb#.....",
	],
	[
		".........##.......",
		".....####kh##.....",
		"...##gkkhhhdhh##..",
		"..#gtkhdhhhkkhdh#.",
		".#gkhhkhdkhhdhdd#.",
		".khhkkhhddhhhdhdh#",
		"#ghhghhddkdhahhdd#",
		".khhddhhhdhbpphdh#",
		"#hdhdhhhdpppsspb#.",
		".#hdhdhbuupppuub#.",
		".#dhhadppbbpspbb#.",
		".#aspabpweeppwee#.",
		"..#bpbbpwiisppwi#.",
		".#ddcabppsspbpspb#",
		"..#ddaabppppppbb#.",
		"....##abppmmppp#..",
		"......#abbpppb#...",
		"........#aaab#....",
	],
	[
		"........##........",
		"....####hk###.....",
		"..##ggkhhhkhh##...",
		".#gtkhhdhhkkhdh#..",
		".gkhhdkghdhhdddh#.",
		"#ghhdhkhhhddhhdh#.",
		".khhhkhddhhhhdhh#.",
		"#hdhhddhhddhabhdh#",
		".#hhddhhdhdpbppb#.",
		"#dhddhhddhpuuub#..",
		".#dhhhdahsppbbp#..",
		".#ddhaspbbpwee#...",
		"..#dhbpbabpwiip#..",
		".#dddhaabppsspsp#.",
		"..##daabbpppbpb#..",
		"....#aabbbpmmp#...",
		"......#aabbbpb#...",
		".......##aaab#....",
	],
	[
		"......###........",
		"...###khh####....",
		"..#tgkkhhhkhh#...",
		".#gkhhhdhhhdhd#..",
		"#gkhhdhhhkkhdhh#.",
		".khhdhkkhhddhhdd#",
		"#hhhdkhhdddhddh#.",
		".#hhhdhddhdddhd#.",
		"#hdhdddhddhdhdb#.",
		".#ddhdhdddhdhap#.",
		".#hdddhddhdaasb#.",
		"..#dhdddhddabbp#.",
		".#ddhdhd#d#baps#.",
		"..##dd#dd#aabb#..",
		"....#d##aaabb#...",
		"........#aa#.....",
	],
	[
		"........##.......",
		".....###hh###....",
		"...##ggkhhhhkh#..",
		"..#tgkhhhhdhdhd#.",
		".#gkhhdkhhkhhdh#.",
		".khhdhkghhddhhdd#",
		"#ghhhkhhdhddhhd#.",
		".#hhhdhddhdddhd#.",
		"#hdhdddhddhdhddd#",
		".#ddhdhhhddhddh#.",
		".#hdhhddhddhddd#.",
		"..#dhddd#dhddhd#.",
		".#ddhdhd#d#ddd##.",
		"...##d#dd#dd##...",
		".....##a#aa#.....",
		"......#aaab#.....",
	]
]
const TRADES := {
	"garage":
	[
		"....##########....",
		"..##TooooooTTZ##..",
		".#otTTTTTZZZZZZ#..",
		".#Z#####dd#####d#.",
		".##tWVVv##WVVvj##.",
		"#d#Vvvjj##Vvvjj#d#",
		"#T###########ddZZ#",
		".#WGbppppppppbGG#.",
		".#WGLaauppuaaabG#.",
		".#GUpueeppueepaU#.",
		".#bsbwiebswiebbs#.",
		"..#bWppbppbppGba#.",
		"..#GWGGWccWGGLG#..",
		"..#ULG#dmm#dGGU#..",
		"...#UGGWLWGGGU#...",
		"....##UUGGUU##....",
		"......######......",
	],
	"stall":
	[
		"..###.....###.....",
		".#hkh####hhhd##...",
		"#kghd#YYRYYYRRR#..",
		"#khhdYRrRRYYRrrR#.",
		".#ddRrrr#######r#.",
		"..#R##hhhhdddhh##.",
		".#Rr#khdbbbbbhdd#.",
		".#rd#hdbppsspbbh#.",
		"..##dhppppppppbd#.",
		"...#hbuuppsppuub#.",
		"...#bweepsppweeb#.",
		"...#bpiwpsppiwpb#.",
		"...#sbcpsspppcba#.",
		"....#bpmppppmpb#..",
		".....#abmmmmpp#...",
		"......#abbppb#....",
		".......#aaba#.....",
	],
	"station":
	[
		"......#######.....",
		"....##NNNNNBB##...",
		"...#VNNNNNBBBBB#..",
		"..#NNBBBNtoTBBB#..",
		"..#NBBBBBZTZBBB##.",
		"..#B##NNNNNNNNNNN#",
		"..#ddh###########.",
		"..#hhhahabbbpbh#..",
		"..#hhdhbbpspppb#..",
		"..#ddbuudpspdub#..",
		"..#abbweeppweebb#.",
		"..#spbwiipsppwib#.",
		".#hbabcpspbcpbb#..",
		".#dddabppppppb#...",
		".#dd#abbpmmmp#....",
		"..##..#aabbb#.....",
	]
}
var ink := {}


func _init():
	for key in PAINT:
		ink[key] = Color(PAINT[key])


func stamp(canvas, centre: Vector2, dir: int, job: String, blink: bool, glance: bool):
	var rows: Array = YOUTH[dir] if job.is_empty() else TRADES[job]
	var left := roundi(centre.x) - (8 if job.is_empty() else 9)
	var top := roundi(centre.y) - rows.size() - 1
	for y in rows.size():
		var drift := 0
		if not job.is_empty() and y > 6:
			drift = roundi(dir * (.83 if y >= 9 and y <= 13 else .48))
		for x in rows[y].length():
			var key: String = rows[y][x]
			if key == ".":
				continue
			if (
				not job.is_empty()
				and dir == 2
				and y in [10, 11]
				and x > 11
				and key in ["w", "i", "e"]
			):
				key = "b"
			# In idle front views the pupils move one cell, leaving the lids put.
			if glance and dir == 0 and x + 1 < rows[y].length() and x > 0:
				if key == "w" and rows[y][x + 1] in ["e", "i"]:
					key = rows[y][x + 1]
				elif (
					key in ["e", "i"]
					and rows[y][x + 1] not in ["e", "i"]
					and rows[y][x - 1] in ["e", "i"]
				):
					key = "w"
			if blink and key in ["e", "i", "w"]:
				key = "d" if rows[y].contains("e") else "p"
			canvas.image.set_pixel(left + x + drift, top + y, ink[key])
