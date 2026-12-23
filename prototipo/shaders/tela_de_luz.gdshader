// Imagem de luz de uma lembrança (TelaDeLuz): escurece um pouco o que está atrás e soma o desenho, com um halo macio, a borda que some e
// a oscilação do fogo que a projeta.
// Alvo: GL Compatibility, passe transparente (alfa pré-multiplicado). Orçamento: 9 leituras de 1 textura. Sem variantes.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform sampler2D imagem : source_color, filter_linear, repeat_disable;
// Quanto da imagem aparece.
uniform float forca : hint_range(0.0, 1.5) = 0.0;
// 0 = calma; 1 = tremendo, quase apagando.
uniform float tremor : hint_range(0.0, 1.0) = 0.0;
// Quanto do fundo escurece.
uniform float sombra : hint_range(0.0, 1.0) = 0.78;

void fragment() {
	vec2 uv = UV;
	uv.x += sin(uv.y * 26.0 + TIME * 2.3) * (0.0012 + 0.012 * tremor);
	uv.x += step(0.93, fract(sin(floor(uv.y * 40.0) + floor(TIME * 14.0)) * 43758.5)) * 0.03 * tremor;
	vec3 cor = texture(imagem, uv).rgb * 0.8;
	vec3 halo = vec3(0.0);
	for (int i = 0; i < 8; i++) {
		float a = float(i) * 0.7854;
		halo += texture(imagem, uv + vec2(cos(a) * 0.011, sin(a) * 0.02) * (1.0 + mod(float(i), 2.0))).rgb;
	}
	cor += halo * 0.05;
	vec2 borda = smoothstep(vec2(0.0), vec2(0.1, 0.14), UV) * smoothstep(vec2(0.0), vec2(0.1, 0.14), 1.0 - UV);
	float fogo = 0.92 + 0.05 * sin(TIME * 7.0) + 0.03 * sin(TIME * 17.0);
	fogo -= tremor * 0.45 * (0.5 + 0.5 * sin(TIME * 31.0));
	ALBEDO = cor * borda.x * borda.y * forca * fogo;
	ALPHA = borda.x * borda.y * forca * sombra;
}
