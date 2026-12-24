shader_type canvas_item;
// Clarão de quem leva golpe e roupa neon por peças (ver Outfit e a folha *_pecas.png).

uniform vec4 flash_color : source_color = vec4(1.0, 0.98, 0.9, 1.0);
uniform float flash = 0.0;
// O vermelho desta folha guarda o número da peça de cada pixel, vezes 40.
uniform sampler2D parts : filter_nearest, hint_default_black;
// Peças com a roupa neon ligada: uma casa por peça, 1.0 ligada.
uniform float neon[6];
// A partir de que claridade o desenho da peça vira fio de luz (tecido claro pede um corte mais alto).
uniform float edge[6];
uniform vec3 glow : source_color = vec3(0.2, 0.95, 1.0);
uniform float pulse = 1.0;

void fragment() {
	int p = int(floor(texture(parts, UV).r * 255.0 / 40.0 + 0.5));
	if (p > 0 && p < 6 && neon[p] > 0.5) {
		float lum = dot(COLOR.rgb, vec3(0.3, 0.55, 0.15));
		// Tecido escuro azulado; os tons mais claros do desenho viram os fios de luz.
		vec3 cloth = mix(vec3(0.05, 0.05, 0.13), vec3(0.16, 0.2, 0.38), smoothstep(0.25, 0.75, lum));
		float line = smoothstep(edge[p], edge[p] + 0.06, lum);
		COLOR.rgb = mix(cloth, glow * pulse, line);
	}
	COLOR.rgb = mix(COLOR.rgb, flash_color.rgb, flash);
}
