shader_type canvas_item;
#include "res://scripts/grade_pixel.gdshaderinc"
varying vec4 tint;
void vertex() { tint = COLOR; }
void fragment() {
	COLOR = tint * texture(TEXTURE, grade_pixel(UV, TEXTURE_PIXEL_SIZE));
}
