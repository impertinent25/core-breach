shader_type canvas_item;
// Reflexo: só aparece dentro dos vidros, azulado e um pouco transparente.

const int MAX = 8;
// Vidros visíveis, na tela: x, y, largura e altura.
uniform vec4 glass[MAX];
uniform int count = 0;
varying vec2 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

uniform sampler2D parts : filter_nearest, hint_default_black;
// Peças com a roupa neon ligada: uma casa por peça, 1.0 ligada.
uniform float neon[6];
// A partir de que claridade o desenho da peça vira fio de luz (tecido claro pede um corte mais alto).
uniform float edge[6];
uniform vec3 glow : source_color = vec3(0.2, 0.95, 1.0);
uniform float pulse = 1.0;

uniform bool restored = false;
void fragment() {
	bool inside = false;
	for (int i = 0; i < count; i++) {
		vec2 d = at - glass[i].xy;
		inside = inside || (d.x >= 0.0 && d.y >= 0.0 && d.x < glass[i].z && d.y < glass[i].w);
	}
	if (!inside) {
		discard;
	}
	int p = int(floor(texture(parts, UV).r * 255.0 / 40.0 + 0.5));
	if (p > 0 && p < 6 && neon[p] > 0.5) {
		float lum = dot(COLOR.rgb, vec3(0.3, 0.55, 0.15));
		// Tecido escuro azulado; os tons mais claros do desenho viram os fios de luz.
		vec3 cloth = mix(vec3(0.05, 0.05, 0.13), vec3(0.16, 0.2, 0.38), smoothstep(0.25, 0.75, lum));
		float line = smoothstep(edge[p], edge[p] + 0.06, lum);
		COLOR.rgb = mix(cloth, glow * pulse, line);
	}
	COLOR.rgb = mix(COLOR.rgb, restored ? vec3(1.0, 0.81, 0.85) : vec3(0.50, 0.70, 1.0), 0.16);
	COLOR.a *= 0.86;
}
