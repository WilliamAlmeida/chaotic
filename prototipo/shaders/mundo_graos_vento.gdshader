// Grãos de areia levados pelo vento no Mar de Dunas (frente G5): riscos curtos e finos que correm baixos, rentes ao
// chão, numa caixa que acompanha o jogador (GraosVento move o nó). Cada instância parte de um ponto da caixa
// (INSTANCE_CUSTOM.xyz, 0..1) e corre na direção do vento com a velocidade INSTANCE_CUSTOM.w, dando a volta na caixa.
// Alvo: GL Compatibility. Transparente, sem luz e sem sombra; dois triângulos por grão, uma chamada para todos.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

uniform vec4 cor : source_color = vec4(1.0, 0.9, 0.68, 1.0);
uniform float opacidade : hint_range(0.0, 1.0) = 0.55;
// Caixa (m) em volta do jogador e direção do vento (no plano).
uniform vec3 caixa = vec3(30.0, 1.6, 30.0);
uniform vec2 vento = vec2(1.0, 0.35);
// Posição do nó no mundo (o script põe): os grãos ficam presos ao mundo e a caixa só decide onde reaparecem.
uniform vec3 origem = vec3(0.0);

varying float borda;

void vertex() {
	vec4 c = INSTANCE_CUSTOM;
	vec2 dir = normalize(vento);
	vec3 corre = vec3(dir.x, 0.0, dir.y) * TIME * c.w;
	vec3 inicio = c.xyz * caixa;
	// Posição no mundo dentro de uma grade de caixas; o nó fica em `origem`, então descontamos.
	vec3 p = mod(inicio + corre - origem + caixa * 0.5, caixa) - caixa * 0.5;
	p.y = c.y * caixa.y + 0.1 + sin(TIME * 2.0 + c.x * 20.0) * 0.08;
	// O risco fica deitado na direção do vento.
	vec3 lado = vec3(dir.x, 0.0, dir.y);
	vec3 fino = vec3(0.0, 1.0, 0.0);
	VERTEX = p + lado * VERTEX.x + fino * VERTEX.y;
	// Some perto das bordas da caixa (não pisca ao dar a volta).
	vec2 rel = abs(p.xz) / (caixa.xz * 0.5);
	borda = 1.0 - smoothstep(0.7, 1.0, max(rel.x, rel.y));
}

void fragment() {
	ALBEDO = cor.rgb;
	ALPHA = opacidade * borda;
}
