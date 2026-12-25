shader_type canvas_item;
uniform sampler2D parts : filter_nearest, hint_default_black;
uniform float neon[6];
uniform float edge[6];
uniform vec3 glow : source_color = vec3(0.2,0.95,1.0);
uniform float blend_width=0.46;
varying vec4 base;
void vertex() {
	base=COLOR;
}
void fragment() {
	// Conservar o interior do texel e interpolar apenas na borda evita
	// a cintilação de nearest ao projetar os movimentos subpixel do filme.
	vec2 p=UV/TEXTURE_PIXEL_SIZE;
	vec2 u=(floor(p)+0.5+clamp((fract(p)-0.5)/blend_width,vec2(-0.5),vec2(0.5)))*TEXTURE_PIXEL_SIZE;
	COLOR=texture(TEXTURE,u)*base;
	int id=int(floor(texture(parts,UV).r*255./40.+0.5));
	if(id>0 && id<6 && neon[id]>0.5) {
		float lum=dot(COLOR.rgb,vec3(0.3,0.55,0.15));
		vec3 cloth=mix(vec3(0.05,0.05,0.13),vec3(0.16,0.2,0.38),smoothstep(0.25,0.75,lum));
		COLOR.rgb=mix(cloth,glow,smoothstep(edge[id],edge[id]+0.06,lum));
	}
}