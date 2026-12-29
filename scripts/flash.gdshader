shader_type canvas_item;
#include "res://scripts/grade_pixel.gdshaderinc"
// Clarão de quem leva golpe e roupa neon por peças (ver Outfit e a folha *_pecas.png).

uniform vec4 flash_color : source_color = vec4(1.0, 0.98, 0.9, 1.0);
// A roupa encantada usa as máscaras de peças, sem alterar pele ou cabelo.
uniform float wake = 0.0;
uniform float wake_tick = 0.0;
uniform vec3 wake_dye : source_color;
uniform vec3 wake_line : source_color;

// O passe da loba é independente da roupa de quem monta.
uniform bool mounted = false;
uniform sampler2D mount_cloth : source_color, filter_nearest, repeat_disable;
uniform vec4 mount_lights = vec4(0.0);
uniform float flash = 0.0;
// O vermelho desta folha guarda o número da peça de cada pixel, vezes 40.
uniform sampler2D parts : filter_nearest, hint_default_black;
// Peças com a roupa neon ligada: uma casa por peça, 1.0 ligada.
uniform float neon[6];
// A partir de que claridade o desenho da peça vira fio de luz (tecido claro pede um corte mais alto).
uniform float edge[6];
uniform vec3 glow : source_color = vec3(0.2, 0.95, 1.0);
uniform float pulse = 1.0;

// Luz local da festa e do trilho. Zero para os demais atores.
uniform vec4 light_tint : source_color = vec4(0.0);
uniform bool on_water = false;
uniform float water_line = 0.0;
// Folha em dobro apenas nos closes. A UV de gameplay continua original.
uniform sampler2D close_color : source_color, filter_linear, repeat_disable;
uniform sampler2D close_parts : filter_nearest, repeat_disable;
uniform bool enlarged = false;
// A folha de close desta vez não é em dobro: mesmo recorte de pixel da folha comum.
uniform bool close_crisp = false;
uniform vec2 close_grid = vec2(0.0);
uniform vec4 close_rect = vec4(0.0);
varying vec4 tint;
varying float scene_y;
void vertex() {
	tint = COLOR;
	scene_y = (MODEL_MATRIX * vec4(VERTEX,0.0,1.0)).y;
}
void fragment() {
	float piece;
	if (close_grid.x > 0.0) {
		vec2 q = close_rect.xy + fract(UV * close_grid) * close_rect.zw;
		COLOR = tint * texture(close_color, close_crisp ? grade_pixel(q, 1.0 / vec2(textureSize(close_color, 0))) : q);
		piece = texture(close_parts, q).r;
	} else {
		COLOR = tint * texture(TEXTURE, enlarged ? UV : grade_pixel(UV, TEXTURE_PIXEL_SIZE));
		piece = texture(parts, UV).r;
	}
	int p = int(floor(piece * 255.0 / 40.0 + 0.5));
	float enabled = neon[clamp(p,0,5)];
	float cutoff = edge[clamp(p,0,5)];
	if (mounted) {
		vec4 pass_color = texture(mount_cloth, UV);
		int slot = int(floor(pass_color.a * 255.0 / 40.0 + 0.5));
		if (slot >= 5) {
			COLOR = vec4(pass_color.rgb, 1.0) * tint;
			p = 0;
			enabled = 0.0;
		} else if (slot > 0) {
			enabled = mount_lights[slot-1];
			cutoff = slot==2 ? 0.7 : (slot==3 ? 0.9 : 0.62);
			p = 0;
		}
	}
	if (enabled > 0.5) {
		float lum = dot(COLOR.rgb, vec3(0.3, 0.55, 0.15));
		// Tecido escuro azulado; os tons mais claros do desenho viram os fios de luz.
		vec3 cloth = mix(vec3(0.05, 0.05, 0.13), vec3(0.16, 0.2, 0.38), smoothstep(0.25, 0.75, lum));
		float line = smoothstep(cutoff, cutoff + 0.06, lum);
		COLOR.rgb = mix(cloth, glow * pulse, line);
	}
	if (wake > 0.0 && p > 0 && p < 6) {
		float lum = dot(COLOR.rgb,vec3(0.3,0.55,0.15));
		vec2 xy = floor(UV / TEXTURE_PIXEL_SIZE);
		float stitch = mod(xy.x + 2.0*xy.y + wake_tick, 19.0);
		float braid = step(15.0,stitch);
		vec3 silk = mix(vec3(0.10,0.07,0.25),wake_dye,smoothstep(0.1,0.68,lum));
		silk = mix(silk,wake_line,0.76*braid);
		silk = mix(silk,vec3(1.0,0.99,0.90),0.82*step(0.72,lum));
		COLOR.rgb = mix(COLOR.rgb,silk,wake*(0.75-0.24*neon[p])*smoothstep(0.08,0.27,lum));
	}

	float lightness = dot(COLOR.rgb, vec3(0.30,0.55,0.15));
	COLOR.rgb += light_tint.rgb * (light_tint.a * min(lightness * 2.0, 1.0));
	COLOR.rgb = mix(COLOR.rgb, flash_color.rgb, flash);
	if (on_water) {
		float row = floor(scene_y - water_line);
		// Apenas a cópia no verniz do piso. O contato conserva a sombra do ator.
		if (row < 0.0 || row >= 16.0) discard;
		float fade = 1.0 - smoothstep(0.0, 16.0, row);
		vec3 tinta = vec3(0.066, 0.054, 0.132) + min(lightness, 1.0) * 0.10;
		COLOR.rgb = mix(tinta, clamp(COLOR.rgb,0.0,1.0),0.075);
		COLOR.a *= 0.17 * fade;
	}
}
