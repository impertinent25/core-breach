shader_type canvas_item;
#include "res://scripts/grade_pixel.gdshaderinc"
#include "res://scripts/superficie63.gdshaderinc"
uniform bool detalhar=false;
uniform vec3 luz : source_color = vec3(.76,.84,1.);
uniform float piso = 168.;
uniform float espelho = 0.;
varying vec4 tint;
void vertex() { tint=COLOR; }
float luma(vec4 s) { return dot(s.rgb,vec3(.30,.55,.15))*s.a; }
void fragment() {
	vec2 px=TEXTURE_PIXEL_SIZE;
	vec2 at=grade_pixel(UV,px);
	vec4 s=texture(TEXTURE,at);
	vec2 p=floor(at/px);
	// Relevo de uma célula. Preserva os recortes transparentes e o letreiro.
	float high=luma(texture(TEXTURE,at+px*vec2(-1.,-1.)));
	float low=luma(texture(TEXTURE,at+px*vec2(1.,1.)));
	float slope=clamp(low-high,-.26,.26);
	vec3 c=s.rgb*(vec3(.94,.93,1.)+slope*.6);
	c+=luz*max(0.,slope)*.34;
	if(p.y>=piso){
		float h=clamp((p.y-piso)/102.,0.,1.);
		float wet=pow(max(0.,cos(p.x*.045+p.y*.005)),10.);
		float ripple=sin(p.y*4.7+p.x*.026)*.24+.76;
		// Pátina fixa no ladrilho, sem usar o tempo ou coordenadas de tela.
		vec2 tile=floor(vec2((p.x+p.y*.38)/43.,(p.y-piso)/24.));
		float glaze=fract(sin(dot(tile,vec2(12.42,78.9)))*1743.);
		c*=.90+.16*sin(3.14*h)+.074*glaze;
		c+=luz*(.043+.068*espelho)*wet*ripple*(1.-h);
		c*=1.-.17*smoothstep(.68,1.,h);
	}else{
		c*=vec3(.99,.96,1.03);
		if(espelho>.5){
			float w=fract((p.x-p.y*.42)/114.);
			float sheen=smoothstep(.20,.53,w)*(1.-smoothstep(.53,.57,w));
			c+=vec3(.17,.32,.48)*sheen*max(0.,s.b-s.r);
		}
	}
	if(detalhar){
		c=responder(mix(c,s.rgb,.34),at,luz,.98);
		if(round(1./TEXTURE_PIXEL_SIZE.y)==945.){
			// Encaixes reais das duas linhas de válvulas. Sombra curta por trás do tubo.
			float canal=abs(abs(p.x-412.)-228.);
			float j=clamp(round((p.y-132.)/107.),0.,6.);
			vec2 dist=vec2(canal,p.y-132.-j*107.);
			float halo=1.-smoothstep(5.,94.,length(dist));
			float recess=1.-smoothstep(2.,31.,canal);
			c*=vec3(.85,.86,.93)+.19*halo-.28*recess;
			c+=vec3(.018,.105,.09)*halo*halo;
		}
	}
	COLOR=tint*vec4(c,s.a);
}
