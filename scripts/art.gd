class_name Art
extends RefCounted

const OUT := Color("1a1224")
const SKIN := Color("e2b48a")
const SKIN_D := Color("b47a62")
const COAT := Color("2ec4b6")
const COAT_D := Color("1a7f78")
const COAT_L := Color("7af0e4")
const HAIR := Color("f0d36a")
const HAIR_D := Color("b08930")
const PANT := Color("2a3358")
const BOOT := Color("3a2430")
const VISOR := Color("f4f7ff")

static func texture_from(img: Image) -> ImageTexture:
	return ImageTexture.create_from_image(img)

static func blank(w: int, h: int) -> Image:
	var img := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	return img

static func px(img: Image, x: int, y: int, c: Color) -> void:
	if x < 0 or y < 0 or x >= img.get_width() or y >= img.get_height():
		return
	img.set_pixel(x, y, c)

static func rect(img: Image, x: int, y: int, w: int, h: int, c: Color) -> void:
	for yy in range(y, y + h):
		for xx in range(x, x + w):
			px(img, xx, yy, c)

static func outline_rect(img: Image, x: int, y: int, w: int, h: int, fill: Color, line: Color = OUT) -> void:
	rect(img, x, y, w, h, line)
	if w > 2 and h > 2:
		rect(img, x + 1, y + 1, w - 2, h - 2, fill)

static func hero_frame(pose: String, step: int) -> Image:
	var img := blank(28, 44)
	var bob := 0
	if pose == "idle":
		bob = 1 if step % 2 == 0 else 0
	var leg := 0
	if pose == "walk":
		leg = (step % 4) - 1
	var arm := 0
	if pose == "attack":
		arm = 4 + step * 2
	# shadowless body, outline first
	outline_rect(img, 9, 4 + bob, 10, 9, SKIN)
	rect(img, 10, 5 + bob, 8, 2, HAIR)
	rect(img, 10, 7 + bob, 8, 2, VISOR)
	px(img, 12, 8 + bob, OUT)
	px(img, 16, 8 + bob, OUT)
	outline_rect(img, 8, 13 + bob, 12, 14, COAT)
	rect(img, 10, 15 + bob, 8, 3, COAT_L)
	rect(img, 9, 24 + bob, 10, 3, COAT_D)
	# arms
	if pose == "attack":
		outline_rect(img, 18, 16 + bob, 6 + arm, 4, SKIN)
		rect(img, 22 + arm, 15 + bob, 3, 3, COAT_L)
	else:
		outline_rect(img, 5, 15 + bob, 4, 10, COAT_D)
		outline_rect(img, 19, 15 + bob, 4, 10, COAT)
	# legs
	var ly := 28 + bob
	if pose == "jump":
		outline_rect(img, 9, ly, 4, 8, PANT)
		outline_rect(img, 15, ly - 2, 4, 8, PANT)
	elif pose == "down":
		img.fill(Color(0, 0, 0, 0))
		outline_rect(img, 4, 30, 20, 8, COAT)
		outline_rect(img, 20, 28, 6, 6, SKIN)
		return img
	else:
		outline_rect(img, 9, ly + max(leg, 0), 4, 10 - max(leg, 0), PANT)
		outline_rect(img, 15, ly + max(-leg, 0), 4, 10 - max(-leg, 0), PANT)
		rect(img, 9, 40, 4, 3, BOOT)
		rect(img, 15, 40, 4, 3, BOOT)
	if pose == "hurt":
		rect(img, 8, 12, 12, 2, Color("ff6b6b"))
	return img

static func enemy_frame(kind: String, pose: String, step: int) -> Image:
	var img := blank(30, 42)
	var body := Color("c45c3e") if kind == "brawler" else Color("d24b8a")
	var body_d := Color("7a3428") if kind == "brawler" else Color("7a2458")
	var accent := Color("f0c14a") if kind == "brawler" else Color("7af0e4")
	var wide := 16 if kind == "brawler" else 10
	var x0 := 7 if kind == "brawler" else 10
	var bob := 1 if pose == "walk" and step % 2 == 0 else 0
	if pose == "down":
		outline_rect(img, 3, 30, 24, 8, body)
		return img
	outline_rect(img, x0 + 2, 3 + bob, wide - 2, 9, Color("d7c2b0"))
	rect(img, x0 + 4, 6 + bob, 3, 2, accent)
	rect(img, x0 + wide - 6, 6 + bob, 3, 2, accent)
	outline_rect(img, x0, 12 + bob, wide, 14, body)
	rect(img, x0 + 2, 14 + bob, wide - 4, 3, body_d)
	if pose == "attack":
		outline_rect(img, x0 + wide - 1, 16, 8, 4, body)
	else:
		outline_rect(img, x0 - 3, 14 + bob, 4, 10, body_d)
		outline_rect(img, x0 + wide - 1, 14 + bob, 4, 10, body)
	var leg_shift := 0
	if pose == "walk":
		leg_shift = 1 if step % 2 == 0 else -1
	outline_rect(img, x0 + 2, 26 + bob + max(leg_shift, 0), 5, 10, body_d)
	outline_rect(img, x0 + wide - 7, 26 + bob + max(-leg_shift, 0), 5, 10, body_d)
	if pose == "hurt":
		rect(img, x0, 12, wide, 2, Color("fff4d0"))
	if kind == "runner" and pose != "attack":
		rect(img, x0 + 1, 20, wide - 2, 1, accent)
	return img

static func shadow() -> Image:
	var img := blank(18, 6)
	for y in range(6):
		for x in range(18):
			var dx := (x - 8.5) / 8.5
			var dy := (y - 2.5) / 2.5
			if dx * dx + dy * dy <= 1.0:
				px(img, x, y, Color(0.05, 0.04, 0.08, 0.45))
	return img

static func spark(frame: int) -> Image:
	var img := blank(16, 16)
	var c := Color("fff6c8") if frame < 2 else Color("ff9a3c")
	var r := 2 + frame
	rect(img, 8 - r, 7, r * 2, 2, c)
	rect(img, 7, 8 - r, 2, r * 2, c)
	px(img, 4, 4, Color("ffffff"))
	px(img, 12, 11, Color("ffffff"))
	return img

static func dust(frame: int) -> Image:
	var img := blank(14, 8)
	var c := Color(0.75, 0.7, 0.62, 0.8 - frame * 0.2)
	rect(img, 2 + frame, 4, 3, 2, c)
	rect(img, 8, 3 + frame, 3, 2, c)
	return img

static func arrow() -> Image:
	var img := blank(18, 12)
	var c := Color("7af0e4")
	rect(img, 1, 4, 10, 4, c)
	for i in range(6):
		rect(img, 10 + i, 1 + i, 2, 10 - i * 2, c)
	return img
