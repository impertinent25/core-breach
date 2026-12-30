shader_type canvas_item;
render_mode unshaded;
uniform float tempo;
uniform bool limpa = false;
uniform float margem;
varying vec2 p;
void vertex(){p=VERTEX;}
void fragment(){
	vec2 b=floor(p*1.5);
	float wave=sin(.043*b.x+tempo)*2.3+sin(.125*b.x-.8*tempo);
	float v=sin(b.y*.52+wave*.55+tempo)+cos(.092*b.x+wave*.34+tempo);
	float d=sin(.056*b.x+1.26*tempo+.035*b.y+wave*.25);
	vec3 cor=mix(vec3(.14,.60,.51),vec3(.48,.85,.50),.61+.21*d+.09*v);
	cor+=vec3(.19,.16,.066)*step(1.75,v);
	cor+=vec3(.15,.09,.055)*step(.94,d)*step(.6,v);
	if(limpa){
		cor=mix(vec3(.07,.41,.56),vec3(.26,.85,.82),.5+.26*d+.09*v);
		float depth=p.y-margem;
		float dist=abs(abs(p.x-11263.5+wave*.55+v*.65)-121.5);
		float refl=(1.-smoothstep(6.,8.,dist))*(1.-smoothstep(1.,19.,depth))*step(0.,depth);
		cor=mix(cor,mix(vec3(.26,.21,.4),vec3(1.,.81,.46),step(.48,sin(dist*.58+v))),refl*.76);
		cor+=vec3(.24,.18,.14)*step(1.52,v);
	}
	COLOR=vec4(cor,COLOR.a);
}
