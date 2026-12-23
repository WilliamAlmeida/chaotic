// Tela do tablet da abertura: por cima da página, a estática cresce (`estatica`), dois olhos aparecem no meio dela
// (`olhos`) e tudo vira branco (`clarao`). Parada, é transparente e a página aparece.
// Alvo: GL Compatibility, passe transparente. Orçamento: nenhuma textura, nenhum laço. Sem variantes.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled;

uniform float estatica : hint_range(0.0, 1.0) = 0.0;
uniform float olhos : hint_range(0.0, 1.0) = 0.0;
uniform float clarao : hint_range(0.0, 1.0) = 0.0;
// 1 = tela apagada (as três piscadas do final).
uniform float apagada : hint_range(0.0, 1.0) = 0.0;

float sorteio(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

float olho(vec2 p, float x) {
	vec2 d = (p - vec2(x, 0.0)) / vec2(0.055, 0.13);
	return 1.0 - smoothstep(0.75, 1.15, length(d));
}

void fragment() {
	// O chiado muda 18 vezes por segundo (devagar o bastante para não piscar forte).
	float quadro = floor(TIME * 18.0);
	vec2 grade = floor(UV * vec2(120.0, 77.0));
	float ruido = sorteio(grade + quadro * vec2(1.7, 3.1));
	float faixa = sorteio(vec2(floor(UV.y * 24.0), quadro));
	// Faixas que escorregam para os lados.
	float corte = step(0.86, faixa) * 0.05 * (sorteio(vec2(quadro, floor(UV.y * 24.0))) - 0.5);
	vec2 p = (UV + vec2(corte, 0.0) - 0.5) * vec2(1.55, 1.0);
	float rosto = clamp(olho(p, -0.16) + olho(p, 0.16), 0.0, 1.0) * olhos * (0.75 + 0.25 * ruido);
	vec3 chiado = mix(vec3(0.03, 0.06, 0.14), vec3(0.42, 0.62, 0.74), ruido * 0.7 + faixa * 0.15);
	vec3 c = mix(chiado, vec3(0.45, 0.95, 1.0), rosto);
	ALBEDO = mix(mix(c, vec3(1.0), clarao), vec3(0.02, 0.025, 0.06), apagada);
	// Antes de tomar a tela, a estática entra em blocos.
	float bloco = step(1.0 - estatica, sorteio(floor(UV * vec2(14.0, 9.0)) + floor(TIME * 7.0)) * 0.98 + 0.02 * estatica);
	ALPHA = clamp(max(max(bloco, clarao), apagada), 0.0, 1.0);
}
