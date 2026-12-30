shader_type canvas_item;
#include "res://scripts/grade_pixel.gdshaderinc"
#include "res://scripts/superficie63.gdshaderinc"
varying vec4 tint;
void vertex(){tint=COLOR;}
void fragment(){
	vec2 uv=grade_pixel(UV,TEXTURE_PIXEL_SIZE);
	vec4 c=texture(TEXTURE,uv);
	if(round(1./TEXTURE_PIXEL_SIZE)==vec2(840.,448.)){
		vec3 key=uv.y>.75?vec3(.37,.89,1.):vec3(1.,.66,.34);
		c.rgb=responder(c.rgb,uv,key,1.);
		// Poças de luz espaçadas no eixo das luminárias, sem atravessar o painel.
		float panel=fract(uv.y*4.);
		float beam=pow(max(0.,cos(uv.x*25.59+panel*.53)),4.);
		float rim=(1.-smoothstep(.03,.98,panel));
		vec3 bounce=mix(vec3(.72,.48,.28),vec3(.24,.66,.99),step(.75,uv.y));
		c.rgb*=.89+.11*rim+.13*beam;
		c.rgb+=bounce*(.11*beam+.035*rim)*smoothstep(.06,.24,c.b);
	}
	COLOR=c*tint;
}
