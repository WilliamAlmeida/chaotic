// Holograma do Salão (monstro do oponente no pedestal do Desafiar, emblema da Rede): cor única, borda acesa
// (fresnel), linhas de varredura que sobem e uma tremida leve. Vale para qualquer malha: troca o material.
// Alvo: GL Compatibility, passe transparente; escreve profundidade para as peças de dentro não vazarem.
// Orçamento: nenhuma textura, nenhum laço. Sem variantes.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_always, cull_back, shadows_disabled;

uniform vec4 cor : source_color = vec4(1.0, 0.42, 0.3, 1.0);
uniform float opacidade : hint_range(0.0, 1.0) = 0.7;
// Brilho da borda e expoente (maior = borda mais fina).
uniform float forca_borda = 1.8;
uniform float potencia_borda = 2.0;
// Linhas de varredura por metro e velocidade (m/s) com que sobem.
uniform float linhas_por_metro = 26.0;
uniform float velocidade_linhas = 0.35;
uniform float energia = 1.15;
// Quanto do holograma aparece (o Núcleo dormindo fica quase invisível sem escurecer o fundo).
uniform float presenca : hint_range(0.0, 1.0) = 1.0;

varying float altura_mundo;

void vertex() {
	altura_mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
}

void fragment() {
	float borda = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), potencia_borda);
	float linha = smoothstep(0.35, 0.65, fract((altura_mundo - TIME * velocidade_linhas) * linhas_por_metro));
	float tremida = 0.92 + 0.08 * sin(TIME * 23.0) * sin(TIME * 7.3);
	ALBEDO = cor.rgb * energia * (0.45 + borda * forca_borda + linha * 0.25) * tremida;
	ALPHA = clamp(opacidade * (0.7 + 0.3 * linha) + borda * 0.5, 0.0, 1.0) * presenca;
}
