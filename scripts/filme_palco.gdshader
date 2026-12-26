shader_type canvas_item;

// As quatro cenas usam o mesmo atlas 8x8. O passe atua somente sobre a
// página de cenário, antes da dupla, dos lenços e das legendas.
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
	COLOR.rgb=col*(1.0-strength*(0.72*feather+0.44*shoulder));
}
