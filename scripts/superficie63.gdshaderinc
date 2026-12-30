// Dados lineares de material, independentes das cores de cenário.
uniform sampler2D relevo : repeat_enable, filter_nearest;
vec3 responder(vec3 base, vec2 uv, vec3 foco, float forca) {
	vec4 dados = texture(relevo,uv);
	vec2 d = dados.rg*2.-1.;
	vec3 normal = vec3(d,sqrt(max(0.,1.-dot(d,d))));
	vec3 key = normalize(vec3(-.54,.65,.68));
	vec3 halfvec = normalize(key+vec3(0.,0.,1.));
	float fresnel = pow(max(0.,dot(halfvec,normal)),17.) * (1.-dados.b);
	float luz = dot(normal,key)-key.z;
	float difusa = .96 + .72*luz;
	float canto = mix(.42,1.,dados.a);
	vec3 shade = base*difusa*canto;
	// Azul difuso na sombra, verniz âmbar nos chanfros. Mantém o preto da tinta.
	shade += vec3(.024,.036,.065)*(1.-canto);
	shade += (foco*.17*max(0.,luz)+mix(vec3(.6,.77,1.),foco,.28)*fresnel*.35)*smoothstep(.06,.3,max(base.r,base.b));
	return mix(base,shade,forca);
}
