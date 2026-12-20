class_name PixelSprites
extends RefCounted
## Placeholder pixel art drawn from text maps (Q2 graybox only; real art comes in Q6).
## Grounded proportions rather than chibi, muted colours, System cyan as the accent.

const PALETTE := {
	"k": Color("1b1a1f"), "s": Color("c49a7c"), "h": Color("3a2b24"), "c": Color("4c5a4f"),
	"C": Color("66766a"), "p": Color("2f3442"), "b": Color("231f1c"), "g": Color("6fe3e0"),
	"r": Color("7a5236"), "R": Color("a0703f"), "y": Color("d8b25a"), "e": Color("e6dcc4"),
	"f": Color("5b4a3d"), "F": Color("7d6957"), "t": Color("b23b2e"),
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
	"bronze_warden": [
		".....kkkk.....",
		"....kRRRRk....",
		"....kRggRk....",
		"....kRRRRk....",
		"...kkrRRrkk...",
		"..kRRrRRrRRk..",
		".kRRrRRRRrRRk.",
		".kRkrRRRRrkRk.",
		".kRkrRRRRrkRk.",
		".kRkrRRRRrkRk.",
		".kyk rRRr kyk.",
		"..k.krRRrk.k..",
		"....krrrrk....",
		"....krkkrk....",
		"....krk.krk...",
		"....krk.krk...",
		"....krk.krk...",
		"....krk.krk...",
		"...kRRk.kRRk..",
		"...kkkk.kkkk..",
	],
	"bell": [
		"....kk....",
		"...kyyk...",
		"..kyRRyk..",
		"..kyRRyk..",
		".kyRRRRyk.",
		".kyRRRRyk.",
		"kyRRRRRRyk",
		"kkkkkkkkkk",
		"....kk....",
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
