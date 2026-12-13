// Anéis de ruído no chão em volta do Explorador (3 ondas que crescem e somem). Fica no mundo 3D com teste de
// profundidade: a parte de trás do anel some atrás das pernas, em vez de ser desenhada por cima da tela.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

uniform vec4 cor : source_color = vec4(0.36, 0.86, 0.96, 1.0);
// 0..1: força do ruído do ritmo atual (0 = parado, nada aparece).
uniform float nivel = 0.0;
// Metade do lado do plano, em metros (o raio máximo cabe dentro).
uniform float meio_lado = 2.9;
uniform float tempo = 0.0;

void fragment() {
	float d = length(UV - vec2(0.5)) * 2.0 * meio_lado;
	float raio_max = 0.8 + 2.0 * clamp(nivel, 0.0, 1.0);
	float a = 0.0;
	for (int i = 0; i < 3; i++) {
		float k = fract(tempo * 0.55 + float(i) / 3.0);
		float r = mix(0.45, raio_max, k);
		float faixa = 1.0 - smoothstep(0.0, 0.05, abs(d - r));
		a = max(a, faixa * (1.0 - k) * (0.35 + 0.45 * nivel));
	}
	ALBEDO = cor.rgb;
	ALPHA = a * step(0.001, nivel);
}
