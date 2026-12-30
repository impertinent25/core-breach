shader_type canvas_item;
render_mode unshaded;
uniform sampler2D paisagem : hint_screen_texture, repeat_disable, filter_nearest;
uniform float relogio;
uniform float margem;
uniform float lua;
uniform bool leve;
varying vec2 pos;
void vertex() {
	pos = VERTEX;
}
float rand1(float x) {
	return fract(sin(x*12.9898)*4375.5453);
}
void fragment() {
	float y = pos.y-margem;
	float line = floor(y*1.5);
	float x = floor(pos.x*1.5)/1.5;
	float wave = sin(x*.15+line*1.76+relogio*2.5);
	float ripple = sin(line*.58+relogio*1.84+x*.038);
	float edge = smoothstep(0.,26.,y);
	float dx = round((wave*.96+ripple*1.6+rand1(line)*1.75-.875)*(.4+edge)*1.5)/1.5;
	// Reflete em torno da margem no espaço da janela, inclusive com zoom fracionário.
	vec2 px = SCREEN_PIXEL_SIZE/max(fwidth(pos),vec2(.001));
	vec2 uv = SCREEN_UV+vec2(dx,-y*2.22+wave*1.2)*px;
	vec3 mirror = texture(paisagem,uv).rgb;
	float glint = max(0.,wave*.48+ripple*.52);
	vec3 water = mix(vec3(.068,.056,.20),mirror*vec3(.72,.88,1.),.76-.34*edge);
	float warm = smoothstep(.71,1.,glint)*max(0.,1.-abs(x-lua+dx*4.)/17.);
	float moon = max(0.,1.-abs(x-lua+dx*1.3)/(5.+.19*y));
	water += vec3(.87,.75,.68)*warm+vec3(.65,.77,1.)*moon*(.27+.79*glint);
	float short_wave = rand1(floor(x/5.4+dx*.2)+line*81.);
	water += vec3(.25,.36,.59)*smoothstep(.65,.98,short_wave)*(.3+.5*glint);
	water += vec3(.95,.51,.15)*smoothstep(.25,.65,mirror.r-mirror.b)*(.3+glint*.48);
	if (!leve) {
		float n = rand1(floor((x+relogio*5.)/6.)+line*142.);
		water += vec3(.29,.35,.52)*smoothstep(.83,1.,n*.47+glint*.53);
	}
	water += vec3(.14,.18,.27)*smoothstep(.28,.9,glint) + vec3(.07,.14,.2)*(1.-smoothstep(0.,1.5,y));
	COLOR = vec4(water,1.);
}
