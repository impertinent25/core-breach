shader_type canvas_item;
uniform sampler2D parts : filter_nearest, hint_default_black;
uniform float neon[6];
uniform float edge[6];
uniform vec3 glow : source_color = vec3(0.2,0.95,1.0);
uniform vec2 ray=vec2(0.0);
uniform vec3 rim=vec3(0.0);
uniform bool puppy=false;
uniform bool dyed=false;

varying vec4 base;
void vertex() {
	base=COLOR;
}

// A máscara e a cor precisam vir da mesma célula. Colorir depois da mistura
// faria o fio de neon atravessar o contorno quando a câmera se move.
vec4 ink(vec4 c, vec2 uv) {
	if (dyed) {
		int id=int(floor(texture(parts,uv).r*255./40.+0.5));
		if(id>0 && id<6 && neon[id]>0.5) {
			float lum=dot(c.rgb,vec3(0.3,0.55,0.15));
			vec3 cloth=mix(vec3(0.05,0.05,0.13),vec3(0.16,0.2,0.38),smoothstep(0.25,0.75,lum));
			c.rgb=mix(cloth,glow,smoothstep(edge[id],edge[id]+0.06,lum));
		}
	}
	return vec4(c.rgb*c.a,c.a);
}

void fragment() {
	// Centro do texel em 0.5. A transição fica na divisa, nunca na íris
	// de um olho. Em modo leve o filtro se abre conforme o tamanho na tela.
	vec2 p=UV/TEXTURE_PIXEL_SIZE-0.5;
	vec2 width=clamp(fwidth(p),vec2(0.20),vec2(1.0));
	vec2 f=clamp((fract(p)-0.5)/width+0.5,vec2(0.0),vec2(1.0));
	vec2 tl=(floor(p)+0.5)*TEXTURE_PIXEL_SIZE;
	vec2 tr=tl+vec2(TEXTURE_PIXEL_SIZE.x,0.0);
	vec2 bl=tl+vec2(0.0,TEXTURE_PIXEL_SIZE.y);
	vec2 br=tl+TEXTURE_PIXEL_SIZE;
	vec4 a=mix(ink(texture(TEXTURE,tl),tl),ink(texture(TEXTURE,tr),tr),f.x);
	vec4 b=mix(ink(texture(TEXTURE,bl),bl),ink(texture(TEXTURE,br),br),f.x);
	vec4 c=mix(a,b,f.y);
	if(c.a<0.025){discard;}
	COLOR=vec4(c.rgb/c.a,c.a)*base;
	// Pequena curva de contraste no pelo claro. Os extremos de tinta e
	// branco são fixos para manter os olhos, o focinho e os tons de roupa.
	vec3 rgb=COLOR.rgb;
	if (puppy) {
		rgb+=0.34*rgb*(1.0-rgb)*(rgb-0.58);
	}
	// Contraluz estreita na borda interna, amostrada no espaço do sprite.
	// A tinta externa e as partes já brancas recebem luz mínima.
	vec2 v=ray*TEXTURE_PIXEL_SIZE;
	vec2 here=(floor(p+0.5)+0.5)*TEXTURE_PIXEL_SIZE;
	float key=(1.0-texture(TEXTURE,here+v*2.5).a)*texture(TEXTURE,here-v).a;
	key*=smoothstep(0.09,0.42,max(rgb.r,max(rgb.g,rgb.b)));
	COLOR.rgb=rgb+rim*key*(1.0-rgb);
}
