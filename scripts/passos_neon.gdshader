shader_type canvas_item;
uniform vec4 lamp : source_color;
void fragment() {
	// Contorno escuro, fio na cor escolhida e faísca clara.
	float l = dot(COLOR.rgb,vec3(0.30,0.55,0.15));
	vec3 dye = mix(vec3(0.08,0.07,0.19), lamp.rgb, smoothstep(0.24,0.68,l));
	COLOR.rgb = mix(dye,vec3(1.0),smoothstep(0.81,1.0,l));
}
