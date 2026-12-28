shader_type canvas_item;
#include "res://scripts/grade_pixel.gdshaderinc"

// Normais em RG, rugosidade em B, oclusão em A. São dados, não cores.
uniform sampler2D copa : filter_linear, repeat_disable;
uniform sampler2D pedras : filter_linear, repeat_disable;
uniform float relogio;
uniform float lua;
varying vec4 tint;
varying vec2 pos;
void vertex() {
	tint = COLOR;
	pos = VERTEX;
}
void fragment() {
	vec2 uv = grade_pixel(UV,TEXTURE_PIXEL_SIZE);
	vec4 base = texture(TEXTURE,uv) * tint;
	vec2 size = round(1.0/TEXTURE_PIXEL_SIZE);
	bool tree = size == vec2(540.,224.);
	bool floor_tile = size == vec2(192.,96.);
	if (tree || floor_tile) {
		vec4 nra = tree ? texture(copa,uv) : texture(pedras,uv);
		vec2 d = (nra.rg-.5)*2.;
		vec3 normal = normalize(vec3(d,sqrt(max(.01,1.-dot(d,d)))));
		vec3 light = normalize(vec3(clamp((lua-pos.x)/155.,-1.,1.),.72,.6));
		float diffuse = max(0.,dot(normal,light));
		float shine = pow(max(0.,dot(normal,normalize(light+vec3(0.,0.,1.)))),12.)*(1.-nra.b);
		if (tree) {
			// Luz em degraus, como o resto do jogo: três tons de luar e brilho sem degradê.
			diffuse = floor(diffuse*3.+.5)/3.;
			shine = step(.42,shine)*.55;
		}
		base.rgb *= (.76+.37*diffuse)*(.48+.52*nra.a);
		base.rgb += vec3(.56,.74,1.)*(.24*shine+.022*diffuse);
		if (floor_tile) {
			// Pedras com variação por bloco e luz rasante no topo do piso.
			float row = floor((uv.y*96.+8.)/16.);
			float block = floor(pos.x*1.5/32.+.5*mod(row+1.,2.));
			float grain = fract(sin(dot(vec2(block,row),vec2(18.21,87.5)))*1123.);
			float edge = 1.-smoothstep(0.,.29,uv.y);
			float facing = smoothstep(.015,.17,base.b);
			base.rgb *= (.83+.39*grain+.24*edge);
			base.rgb += facing*vec3(.034,.078,.114)*(grain+edge);
			base.rgb += vec3(.055,.048,.092)*max(0.,d.y)*facing;
		}
		if (tree) {
			base.rgb *= vec3(.98,.91,1.03);
			base.rgb += vec3(.10,.06,.15)*step(.8,normal.y)*(1.-step(.44,uv.y));
			vec2 dist = (fract(uv*vec2(3.,1.))-vec2(.745,.55))*vec2(4.9,6.2);
			base.rgb += vec3(.36,.124,.037)*floor(max(0.,1.-length(dist))*4.)/4.*(.8+.12*sin(relogio*3.+pos.x*.08));
		}
	}
	if (size==vec2(1280.,690.)) {
		float deck = fract(uv.y*5.);
		float key = .89+.12*sin(pos.x*.032+deck*1.56)+.07*cos(pos.x*.097+deck*3.2);
		base.rgb *= key*mix(1.13,.87,deck);
		base.rgb += vec3(.045,.047,.11)*(1.-smoothstep(.0,.45,deck));
		float moonlight = max(0.,1.-abs(pos.x-lua+16.+deck*28.)/31.);
		base.rgb += vec3(.085,.11,.19)*moonlight*moonlight;
	}
	// Curva só no cenário, antes de compor a água.
	base.rgb = max(vec3(0.),(base.rgb-.22)*vec3(1.045,1.04,1.07)+vec3(.231,.226,.249));
	COLOR = base;
}
