class_name PixelSprites
extends RefCounted
## Placeholder pixel art drawn from text maps (Q2 graybox only; real art comes in Q6).
## Grounded proportions rather than chibi, muted colours, System cyan as the accent.

const PALETTE := {
	"k": Color("1b1a1f"), "s": Color("c49a7c"), "h": Color("3a2b24"), "c": Color("4c5a4f"),
	"C": Color("66766a"), "p": Color("2f3442"), "b": Color("231f1c"), "g": Color("6fe3e0"),
	"r": Color("7a5236"), "R": Color("a0703f"), "y": Color("d8b25a"), "e": Color("e6dcc4"),
	"f": Color("5b4a3d"), "F": Color("7d6957"), "t": Color("b23b2e"),
	"G": Color("6e767c"), "w": Color("aeb6ba"),
	"n": Color("34405a"), "N": Color("4a5878"), "a": Color("595652"), "W": Color("bdb3a0"),
	"V": Color("9a9080"), "o": Color("7a6a4e"), "O": Color("a08c66"), "m": Color("8d969b"),
}

const MAPS := {
	"survivor": [
		"....kkkk....",
		"...khhhhk...",
		"...khsssk...",
		"...ksssskk..",
		"....kssk....",
		"...kCcccck..",
		"..kCccgccck.",
		"..kcCcccCck.",
		"..kscCccCsk.",
		"..kskcccksk.",
		"..ks.kcck.sk",
		"...kkppppk..",
		"....kppppk..",
		"....kpkkpk..",
		"....kpk.kpk.",
		"....kpk.kpk.",
		"....kpk.kpk.",
		"....kbk.kbk.",
		"...kbbk.kbbk",
	],
	"rail_hound": [
		"..............kk",
		".............kfFk",
		"..kkkkkkkkkkkfFFk",
		".kfFFFFFFFFFffFgk",
		"kfFFfFFFFfFFFFfk.",
		"k.kfFFFFFFFFFfk..",
		"..kfk.kfk.kfkk...",
		"..kfk.kfk..kfk...",
		"..kk..kk...kk....",
	],
	"seal_bull": [
		"......kkkkk.........",
		".....kGGGGGk........",
		"....kGwGGgGGk.......",
		"....kGGGGGGGkk......",
		".....kGwwGGGGGkk....",
		"......kGGGGGGGGGkk..",
		".....kGGGGGGGGGGGGk.",
		"....kGGGwwwwGGGGGGGk",
		"...kGGwwwwwwwGGGGGGk",
		"..kGGkwwwwwwwGGGGkGk",
		"..kGk.kkkkkkkkkkk.kk",
		"..kk................",
	],
	# An islander in a knitted gansey and a flat cap, sleeves pushed up.
	"islander": [
		"....kkkkk...",
		"...kaaaaak..",
		"..kaaaaaaak.",
		"...ksssssk..",
		"...ksssssk..",
		"....kssk....",
		"...knnnnnk..",
		"..knNnnnNnk.",
		"..knnNnNnnk.",
		"..ksnnnnnsk.",
		"..ksknnnksk.",
		"..ks.knnk.sk",
		"...kffffffk.",
		"....kffffk..",
		"....kfkkfk..",
		"....kfk.kfk.",
		"....kfk.kfk.",
		"....kbk.kbk.",
		"...kbbk.kbbk",
	],
	# A ram the System grew heavy: thick fleece, curled horns, a low head.
	"system_ram": [
		"..kkk...............",
		".kOOok..............",
		"kOk.Ok..kkkkkkkkkk..",
		"kO.kOkkkWWWWWWWWWWk.",
		".kOOkVWWWWVWWWWVWWWk",
		"..kVsVkWWWWWWVWWWWWk",
		"..ksskkWWVWWWWWWWVWk",
		"...kk.kWWWWWWWWWWWk.",
		"......kkVkkkkkkVkk..",
		".......kak....kak...",
		".......kak....kak...",
		".......kbk....kbk...",
	],
	"rock": [
		"..kkkk..",
		".kmGGmk.",
		"kmGGGGGk",
		"kGGGGGmk",
		".kkkkkk.",
	],
	"noisemaker": [
		".kkkkk.",
		"kwmwmwk",
		"kmwmwmk",
		"kwmwmwk",
		".kkkkk.",
	],
	"foghorn": [
		"..kkkkkkkk",
		".kyyyyyyyk",
		"kyRRRRRRk.",
		"kyRRRRRk..",
		".kyRRRk...",
		"..kkRk....",
		"....kk....",
		"...kffk...",
		"..kkkkkk..",
	],
	# A ferry mechanic in a hi-vis work jacket, sleeves pushed up.
	"mainlander": [
		"....kkkkk...",
		"...khhhhhk..",
		"..khhhhhhhk.",
		"...ksssssk..",
		"...ksssssk..",
		"....kssk....",
		"...kyyyyyk..",
		"..kyYyyyYyk.",
		"..kyyeyeyyk.",
		"..ksyyyyysk.",
		"..kskyyyksk.",
		"..ks.kyyk.sk",
		"...kppppppk.",
		"....kppppk..",
		"....kpkkpk..",
		"....kpk.kpk.",
		"....kpk.kpk.",
		"....kbk.kbk.",
		"...kbbk.kbbk",
	],
	# A tarred canvas rowing boat with its oars shipped.
	"currach": [
		"..r..............r..",
		"...r............r...",
		"kkkkkkkkkkkkkkkkkkkk",
		"kbbbbbbbbbbbbbbbbbbk",
		".kbbbbbbbbbbbbbbbbk.",
		"..kkbbbbbbbbbbbbkk..",
		"....kkkkkkkkkkkk....",
	],
	"spear": [
		"......kw",
		".....kwk",
		"....kRk.",
		"...kRk..",
		"..kRk...",
		".kRk....",
		"kRk.....",
	],
	# Green-gold System crystals in a cloth pouch.
	"aetherium": [
		"..g.y.",
		".kgkyk",
		"kFFFFFk",
		"kFfFfFk",
		".kkkkk.",
	],
	# Moss and grey stone in the shape of a giant.
	"stone_warden": [
		"......kkkkkk......",
		".....kGGGGGGk.....",
		".....kGgGGgGk.....",
		"......kGGGGk......",
		"...kkkkGGGGkkkk...",
		"..kGGcGGGGGGcGGk..",
		".kGGcGGGmGGGGcGGk.",
		".kGGGGGGGGGmGGGGk.",
		".kGck.kGGGGk.kcGk.",
		".kGk..kGcGGk..kGk.",
		".kmk..kGGGGk..kmk.",
		".kk...kGGcGk...kk.",
		"......kGGkGGk.....",
		"......kGk.kGk.....",
		".....kGGk.kGGk....",
		".....kkkk.kkkk....",
	],
	# A worn standing stone, humming green-gold.
	"heart_stone": [
		"...kkk...",
		"..kGgGk..",
		"..kGyGk..",
		".kGgGgGk.",
		".kGGyGGk.",
		".kGgGgGk.",
		".kGGGGGk.",
		"kkkkkkkkk",
	],
	# A slab of porcellanite scored with axe-grinding grooves.
	"axe_mark": [
		"kkkkkkkkkk",
		"kGGwGGGwGk",
		"kGwGGGwGGk",
		"kwGGGwGGmk",
		"kGGGGGGGGk",
		"kkkkkkkkkk",
	],
	# Q7 hub buildings (graybox until Q9). A timber hut roofed with sailcloth.
	"shelter": [
		"....kkkk....",
		"...kWWWWk...",
		"..kWWWWWWk..",
		".kWWWWWWWWk.",
		"kkkkkkkkkkkk",
		".krRrkkrRrk.",
		".kRrRkkRrRk.",
		".krRrkkrRrk.",
		".kkkkkkkkkk.",
	],
	# A lidded timber bin.
	"stockpile": [
		"kkkkkkkkkk",
		"kRRRRRRRRk",
		"kkkkkkkkkk",
		"krRrRrRrRk",
		"kRrRrRrRrk",
		"krRrRrRrRk",
		"kkkkkkkkkk",
	],
	# A heavy bench with a vice.
	"workbench": [
		"..kk......",
		"..kak.....",
		"kkkkkkkkkk",
		"kRRRRRRRRk",
		"kkkkkkkkkk",
		".kr....rk.",
		".kr....rk.",
		".kk....kk.",
	],
	# A clay fire pit glowing under a leather bellows.
	"forge": [
		"...kkkk...",
		"..kfffFk..",
		".kfyttyfk.",
		".kfttttfk.",
		"kffffffffk",
		"kfFfFfFfFk",
		"kkkkkkkkkk",
	],
	# A clean cloth tent with a red mark.
	"infirmary": [
		".....kk.....",
		"....kWWk....",
		"...kWWWWk...",
		"..kWWttWWk..",
		".kWWttttWWk.",
		"kWWWWttWWWWk",
		"kkkkkkkkkkkk",
	],
	# A wooden trapdoor set in the floor, with an iron ring.
	"cellar_hatch": [
		"kkkkkkkkkk",
		"krRrRrRrRk",
		"krRrRrRrRk",
		"krRrkkRrRk",
		"krRrkkRrRk",
		"krRrRrRrRk",
		"kkkkkkkkkk",
	],
}


static func texture(kind: String) -> ImageTexture:
	var rows: Array = MAPS.get(kind, MAPS["survivor"])
	var w := 0
	for row: String in rows:
		w = maxi(w, row.length())
	var img := Image.create(w, rows.size(), false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for y in rows.size():
		var row: String = rows[y]
		for x in row.length():
			var ch := row[x]
			if PALETTE.has(ch):
				img.set_pixel(x, y, PALETTE[ch])
	return ImageTexture.create_from_image(img)
