// Cada centro de texel mantém a cor original. Só a fração de pixel físico
// que cruza uma borda pode misturar os dois vizinhos, em uma leitura linear.
vec2 grade_pixel(vec2 uv, vec2 texel) {
	vec2 grid = uv / texel;
	vec2 footprint = clamp(fwidth(grid), vec2(0.001), vec2(1.0));
	vec2 edge = floor(grid + 0.5);
	return (edge + clamp((grid-edge) / (footprint*0.82), -0.5, 0.5)) * texel;
}
