// Energia dos golpes: núcleo na cor principal, borda (fresnel) na cor de detalhe, faixas que correm pela malha
// e núcleo clareado. Sem luz própria: o brilho vem da cor acima de 1 e do glow que as arenas já ligam.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_mix;

uniform vec4 cor : source_color = vec4(1.0, 0.6, 0.2, 1.0);
uniform vec4 cor_borda : source_color = vec4(1.0, 0.95, 0.7, 1.0);
uniform float alfa : hint_range(0.0, 1.0) = 1.0;
// Multiplica a cor final (acima de 1 alimenta o glow).
uniform float brilho = 1.4;
// Quantas faixas correm ao longo do UV.y (0 = sem faixas).
uniform float faixas = 0.0;
uniform float velocidade_faixas = 3.0;
uniform float potencia_rim = 2.0;
// 0..1: o miolo puxa para o branco (golpe "quente").
uniform float nucleo_branco = 0.0;
// 0..1: quanto o miolo fica transparente (bolha, onda).
uniform float miolo_vazado = 0.0;

void fragment() {
	float frente = clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0);
	float rim = pow(1.0 - frente, potencia_rim);
	vec3 c = mix(cor.rgb, cor_borda.rgb, rim);
	c = mix(c, vec3(1.0), nucleo_branco * frente * frente);
	float a = alfa * cor.a * mix(1.0 - miolo_vazado, 1.0, rim);
	if (faixas > 0.0) {
		float f = 0.5 + 0.5 * sin((UV.y * faixas - TIME * velocidade_faixas) * 6.2831853);
		a *= mix(0.45, 1.0, f);
		c = mix(c, cor_borda.rgb, f * 0.35);
	}
	ALBEDO = c * brilho;
	ALPHA = clamp(a, 0.0, 1.0);
}
