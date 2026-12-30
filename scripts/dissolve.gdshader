shader_type canvas_item;
#include "res://scripts/grade_pixel.gdshaderinc"
// Troca de cenário aos poucos: a camada some em trama, de um lado da tela para o outro, sem corte.
uniform float left_k = 1.0;
uniform float right_k = 1.0;

float bayer(vec2 p) {
	ivec2 q = ivec2(mod(p, 4.0));
	int m[16] = int[](0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5);
	return (float(m[q.y * 4 + q.x]) + 0.5) / 16.0;
}

varying vec4 tint;
void vertex() { tint = COLOR; }
void fragment() {
	COLOR = tint * texture(TEXTURE, grade_pixel(UV, TEXTURE_PIXEL_SIZE));
	if (mix(left_k, right_k, SCREEN_UV.x) < bayer(floor(FRAGCOORD.xy))) {
		COLOR.a = 0.0;
	}
}
