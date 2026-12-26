shader_type canvas_item;
uniform vec4 lamp : source_color;
uniform vec4 crest : source_color;
uniform bool neon;
void fragment() {
	float l = dot(COLOR.rgb,vec3(0.30,0.55,0.15));
	if(neon){
		vec3 dye = mix(vec3(0.08,0.07,0.19),lamp.rgb,smoothstep(0.24,0.68,l));
		COLOR.rgb = mix(dye,vec3(1.0),smoothstep(0.81,1.0,l));
	}
	// O brasão mantém os tons do traje. Só a base das asas recebe a luz do poder.
	float foot = smoothstep(0.47,0.86,fract(UV.y*31.0));
	float blend = foot*smoothstep(0.18,0.49,l)*(1.0-smoothstep(0.79,1.0,l));
	COLOR.rgb = mix(COLOR.rgb,crest.rgb,blend*0.85);
}
