shader_type canvas_item;
#include "res://scripts/grade_pixel.gdshaderinc"
varying vec4 tint;
void vertex() { tint = COLOR; }
void fragment() {
	vec2 uv = grade_pixel(UV, TEXTURE_PIXEL_SIZE);
	vec2 p = fract(uv) / TEXTURE_PIXEL_SIZE;
	// A pintura já trazia uma lua com retícula. Recomponha só essa região
	// e as nuvens antigas com o céu limpo da mesma altura.
	float d = distance(p,vec2(470.0,28.0));
	float area = (1.0-smoothstep(84.,93.,p.y))*smoothstep(12.,21.,p.y);
	area *= 1.0-smoothstep(590.0,610.0,p.x);
	area = max(area,1.0-smoothstep(36.0,48.0,d));
	vec4 sky = texture(TEXTURE,vec2(.78+fract(uv.x)*.13,uv.y));
	COLOR = tint * mix(texture(TEXTURE,uv),sky,area);
}
