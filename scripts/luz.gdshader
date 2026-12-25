shader_type canvas_item;
// A luz atinge a cena, mantendo o painel e o texto em camada separada.
uniform sampler2D film_light : source_color, filter_nearest, repeat_disable;
uniform int shot;
uniform int phase;
uniform float ramp;
uniform float cut;
void fragment(){
	vec2 source = floor(UV / TEXTURE_PIXEL_SIZE);
	vec2 px = mod(source,vec2(480.0,270.0));
	vec2 tile = vec2(float((phase%4)*2+shot%2),float((phase/4)*2+shot/2));
	vec2 uv = (px+vec2(0.5))/vec2(480.,270.);
	vec4 detail = texture(film_light,(tile+uv)/vec2(8.,6.));
	vec3 floor_ink = texelFetch(TEXTURE,ivec2(14,209),0).rgb;
	vec3 c = COLOR.rgb;
	// Máscara exata da cor chapada do chão. A fábrica já tem ladrilhos.
	if (shot!=2 && px.y>=178.0 && distance(c,floor_ink)<0.005){
		c = mix(c,detail.rgb,detail.a*0.88);
	} else if (px.y<154. && (px.x<110. || px.x>367. || px.y<64.)){
		c = mix(c,detail.rgb,0.79*detail.a);
	}
	vec2 v=(uv-vec2(0.5,0.48))*vec2(1.35,1.0);
	vec3 hue = shot==0 ? vec3(.23,.49,.99) : (shot==1 ? vec3(.98,.19,.21) : (shot==2 ? vec3(1.,.59,.12): vec3(1.,.53,.37)));
	vec2 center = shot==0 ? vec2(.65,.09): (shot==1 ? vec2(.5,.62) : (shot==2 ? vec2(.43,.36):vec2(.58,.17)));
	vec2 ray = (uv-center)*vec2(1.5,.92);
	float beam=1.-smoothstep(.05,.82,length(ray));
	float vignette=smoothstep(.22,.84,length(v));
	float shine=(.08+ramp*.15)*beam;
	c += hue*(1.-c)*shine;
	c *= (1.-vignette*.30);
	COLOR.rgb = mix(vec3(.06,.025,.13),c,cut);
}
