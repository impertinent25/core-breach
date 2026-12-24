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

void fragment() {
	bool inside = false;
	for (int i = 0; i < count; i++) {
		vec2 d = at - glass[i].xy;
		inside = inside || (d.x >= 0.0 && d.y >= 0.0 && d.x < glass[i].z && d.y < glass[i].w);
	}
	if (!inside) {
		discard;
	}
	COLOR.rgb = mix(COLOR.rgb, vec3(0.45, 0.68, 1.0), 0.28);
	COLOR.a *= 0.86;
}
