shader_type canvas_item;
uniform sampler2D parts : filter_nearest, hint_default_black;
uniform float neon[6];
uniform float edge[6];
uniform vec3 glow : source_color = vec3(0.2,0.95,1.0);
uniform float blend_width=0.34;
uniform vec2 ray=vec2(0.0);
uniform vec3 rim=vec3(0.0);
vec4 covered(vec4 c){
    return vec4(c.rgb*c.a,c.a);
}
varying vec4 base;
void vertex() {
	base=COLOR;
}
void fragment() {
	// Conservar o interior do texel e interpolar apenas na borda evita
	// a cintilação de nearest ao projetar os movimentos subpixel do filme.
	vec2 p=UV/TEXTURE_PIXEL_SIZE;
	vec2 u=(floor(p)+0.5+clamp((fract(p)-0.5)/blend_width,vec2(-0.5),vec2(0.5)))*TEXTURE_PIXEL_SIZE;
	// Interpolar em alfa associado evita a linha preta no contorno do pelo.
	vec2 z=u/TEXTURE_PIXEL_SIZE-0.5;
	vec2 top=(floor(z)+0.5)*TEXTURE_PIXEL_SIZE;
	vec2 f=fract(z);
	vec4 a=mix(covered(texture(TEXTURE,top)),covered(texture(TEXTURE,top+vec2(TEXTURE_PIXEL_SIZE.x,0.0))),f.x);
	vec4 b=mix(covered(texture(TEXTURE,top+vec2(0.0,TEXTURE_PIXEL_SIZE.y))),covered(texture(TEXTURE,top+TEXTURE_PIXEL_SIZE)),f.x);
	vec4 c=mix(a,b,f.y);
	if(c.a<0.025){discard;}
	COLOR=vec4(c.rgb/c.a,c.a)*base;
	int id=int(floor(texture(parts,UV).r*255./40.+0.5));
	if(id>0 && id<6 && neon[id]>0.5) {
		float lum=dot(COLOR.rgb,vec3(0.3,0.55,0.15));
		vec3 cloth=mix(vec3(0.05,0.05,0.13),vec3(0.16,0.2,0.38),smoothstep(0.25,0.75,lum));
		COLOR.rgb=mix(cloth,glow,smoothstep(edge[id],edge[id]+0.06,lum));
	}
	// A luz toca apenas a silhueta voltada para a fonte da cena.
	vec2 v=ray*TEXTURE_PIXEL_SIZE*2.0;
	float edge_light=(1.0-texture(TEXTURE,UV+v).a)*texture(TEXTURE,UV-v).a;
	COLOR.rgb+=rim*edge_light*(1.0-COLOR.rgb);
}
