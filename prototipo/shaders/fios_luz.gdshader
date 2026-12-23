// Fios de luz que saem de Teralume e vão até as ilhas da luneta (FiosDeLuz): uma linha fraca com pontos de luz correndo
// por ela. UV.x = do começo ao fim do fio; UV.y = de um lado ao outro; UV2.x = fase de cada fio.
// Alvo: GL Compatibility, passe aditivo. Orçamento: nenhuma textura, nenhum laço.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;

// Até onde os fios já cresceram (0 = nada, 1 = chegaram às ilhas).
uniform float ate : hint_range(0.0, 1.2) = 1.2;

varying float fase;

void vertex() {
	fase = UV2.x;
}

void fragment() {
	float miolo = pow(1.0 - abs(UV.y * 2.0 - 1.0), 1.5);
	// Cada ponto corre para a ilha e deixa um rastro curto atrás.
	float corrida = fract(UV.x * 2.6 - TIME * 0.22 + fase);
	float ponto = smoothstep(0.72, 1.0, corrida) * smoothstep(1.0, 0.985, corrida);
	float visivel = smoothstep(0.0, 0.12, UV.x) * smoothstep(ate, ate - 0.12, UV.x);
	ALBEDO = COLOR.rgb;
	ALPHA = clamp(miolo * (0.16 + 1.3 * ponto) * visivel, 0.0, 1.0);
}
