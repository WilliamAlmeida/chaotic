// Redemoinhos de areia do Mar de Dunas (frente G5): um cone aberto e translúcido com faixas de areia girando, que
// balança e anda devagar em volta do próprio ponto. INSTANCE_CUSTOM: x = raio do passeio (m), y = velocidade do
// passeio (rad/s), z = fase (rad). UV.x = volta do cone (0..1), UV.y = altura (0 embaixo, 1 em cima).
// Alvo: GL Compatibility. Transparente, sem luz e sem sombra (a névoa da cena vale); uma chamada para todos.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

uniform vec4 cor : source_color = vec4(0.78, 0.58, 0.38, 1.0);
uniform float opacidade : hint_range(0.0, 1.0) = 0.8;
uniform float giro = 6.5;
// 1 = engrossa e afina devagar (paisagem); 0 = sempre cheio (o redemoinho das arenas).
uniform float pulsa : hint_range(0.0, 1.0) = 1.0;

varying float altura;
varying float volta;
varying float fase;

void vertex() {
	vec4 c = INSTANCE_CUSTOM;
	altura = UV.y;
	volta = UV.x;
	fase = c.z;
	// Balança (mais em cima) e passeia em volta do ponto da instância.
	VERTEX.xz += vec2(sin(TIME * 1.3 + UV.y * 3.0 + c.z), cos(TIME * 1.1 + UV.y * 2.5 + c.z)) * UV.y * 0.7;
	float a = c.z + TIME * c.y;
	VERTEX.xz += vec2(cos(a), sin(a)) * c.x;
}

void fragment() {
	float faixa = sin(volta * 6.2832 * 3.0 + TIME * giro - altura * 9.0 + fase);
	float riscos = smoothstep(0.0, 0.9, faixa) * 0.7 + 0.3;
	float pontas = smoothstep(0.0, 0.18, altura) * (1.0 - smoothstep(0.6, 1.0, altura));
	// Engrossa e afina devagar (cada um no seu tempo): não é um objeto fixo da paisagem.
	float vive = 0.45 + 0.55 * smoothstep(-0.9, -0.2, sin(TIME * 0.11 + fase * 2.0));
	vive = mix(1.0, vive, pulsa);
	ALBEDO = cor.rgb;
	ALPHA = opacidade * riscos * pontas * vive;
}
