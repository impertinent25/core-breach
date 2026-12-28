shader_type canvas_item;

// As quatro cenas usam o mesmo atlas 8x8. O passe atua somente sobre a
// página de cenário, antes da dupla, dos lenços e das legendas.
uniform int which;
uniform float clock;
uniform sampler2D sky_map : source_color, filter_linear, repeat_disable;
uniform vec2 focus=vec2(240.0,125.0);
uniform float strength=0.14;
varying vec2 point;
void vertex() {
	point=VERTEX;
}
void fragment() {
	vec2 d=(point-focus)/vec2(300.0,163.0);
	float feather=smoothstep(0.18,1.18,dot(d,d));
	vec3 col=COLOR.rgb;
	// Reduzir reflexos quentes no fundo sem apagar as sombras da projeção.
	float peak=max(col.r,max(col.g,col.b));
	float shoulder=smoothstep(0.63,1.0,peak);
	vec2 px=floor(point);
	float noise=fract(sin(dot(px,vec2(5.23,87.12)))*3713.);
	float act=smoothstep(1.52,3.15,clock);
	if(which!=2){
		bool dawn=which==3;
		bool warning=which==1;
		vec2 q=px/vec2(480.,240.);
		float layer=smoothstep(0.,.63,q.y);
		vec3 zenith=dawn?vec3(.29,.18,.47):vec3(.033,.025,.126);
		vec3 skyline=dawn?vec3(1.,.82,.54):vec3(.53,.23,.53);
		if(warning)skyline=mix(skyline,vec3(.83,.155,.31),act);
		vec3 sky=mix(zenith,skyline,layer);
		if(dawn){
			float sun=distance(point,vec2(387.,22.));
			sky+=vec3(.9,.52,.22)*exp(-sun*.014);
			sky=mix(sky,vec3(1.,.975,.76),1.-smoothstep(17.,18.,sun));
		}
		for(int i=0;i<2;i++){
			vec2 coord=vec2((px.x+clock*(1.8+float(i)*2.1)+float(i)*97.)/190.,(px.y+23.-31.*float(i))/68.);
			vec2 st=vec2((mod(floor(coord.x),3.)+clamp(fract(coord.x),.006,.994))/3.,(.001+clamp(coord.y,.006,.99)+float(i))*.5);
			vec4 bank=texture(sky_map,st);
			vec3 cloud=dawn?vec3(.78,.36,.44)+bank.rgb*vec3(.69,.82,.7):bank.rgb*vec3(.92,.93,1.11);
			sky=mix(sky,cloud,bank.a*(dawn?.59:.68));
		}
		if(!dawn)sky+=vec3(1.,.85,.61)*smoothstep(.9981,.9999,noise)*(.63+.28*sin(clock*2.+px.x));
		float openness=1.-smoothstep(50.,dawn?96.:91.,px.y);
		if(warning){
			// Distingue o céu violeta da cobertura rosa, do metal azul e dos contornos.
			float edge=smoothstep(76.,102.,abs(px.x-240.));
			float violet=smoothstep(.125,.215,col.b)*smoothstep(.005,.07,col.b-col.r)*smoothstep(-.035,.015,col.r-col.g);
			float cloud_color=smoothstep(.25,.34,col.b)*smoothstep(.025,.10,col.r-col.g)*smoothstep(-.10,-.015,col.b-col.r);
			float protect=smoothstep(2.80,3.00,clock);
			float keep=mix(1.,max(edge,max(violet,cloud_color)*(1.-smoothstep(.61,.71,col.r))),protect);
			openness=keep*(1.-smoothstep(69.,89.,px.y));
		}
		if(dawn)openness=(1.-smoothstep(69.,106.,px.y))*smoothstep(26.,88.,px.x);
		col=mix(col,sky,openness);
		if(warning)col+=vec3(.18,.01,.015)*act*feather;
	}else{
		col*=mix(vec3(1.,.86,.89),vec3(.79,.93,1.04),act*.78);
		float pulse=exp(-abs(clock-3.45)*2.5);
		col+=vec3(.05,.18,.18)*pulse*(1.-feather)*smoothstep(74.,150.,px.y);
	}
	// Grão ancorado na tela. Atores e texto são compostos depois deste passe.
	float floor_light=smoothstep(179.,200.,px.y);
	col+=(noise-.5)*mix(.018,.034,floor_light);
	col*=1.-.06*floor_light+.04*cos((px.x-240.)*.048)*floor_light;
	COLOR.rgb=col*(1.0-strength*(.62*feather+.28*shoulder));
}
