// Poça d'água no chão (frente H3): mancha de borda irregular, mais funda no meio, borda clara de espuma, anéis de
// marola que correm para fora e brilhos. Desenhada no plano (UV 0..1), antes do aviso (render_priority -1 no
// material), para nunca esconder o aviso do golpe seguinte. `alfa` some a poça; `encolher` (0..1) seca a borda.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_mix;

uniform vec4 cor_fundo : source_color = vec4(0.08, 0.3, 0.66, 1.0);
uniform vec4 cor_raso : source_color = vec4(0.4, 0.8, 1.0, 1.0);
uniform vec4 cor_espuma : source_color = vec4(0.95, 1.0, 1.0, 1.0);
uniform float alfa : hint_range(0.0, 1.0) = 0.85;
uniform float encolher : hint_range(0.0, 1.0) = 0.0;
// Quantos anéis de marola (0 = sem).
uniform float marolas = 3.0;
uniform float semente = 0.0;
// 0..1: redemoinho (poça que gira para o meio, a do abismo).
uniform float redemoinho = 0.0;

float ruido(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = fract(sin(dot(i, vec2(127.1, 311.7))) * 43758.55);
	float b = fract(sin(dot(i + vec2(1.0, 0.0), vec2(127.1, 311.7))) * 43758.55);
	float c = fract(sin(dot(i + vec2(0.0, 1.0), vec2(127.1, 311.7))) * 43758.55);
	float d = fract(sin(dot(i + vec2(1.0, 1.0), vec2(127.1, 311.7))) * 43758.55);
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float d = length(p);
	float ang = atan(p.y, p.x);
	// Borda irregular (lóbulos fixos pela semente) que seca com `encolher`.
	float lobo = ruido(vec2(ang * 2.2 + semente * 5.0, semente)) * 0.22 + ruido(vec2(ang * 6.0, semente + 3.0)) * 0.08;
	float borda = (0.82 - lobo) * (1.0 - encolher * 0.7);
	float dentro = 1.0 - smoothstep(borda - 0.03, borda, d);
	if (dentro <= 0.001) {
		discard;
	}
	float rel = d / max(borda, 0.001);
	// Fundo escuro só no miolo; o resto na cor viva da água (lê contra o chão claro).
	vec3 c = mix(cor_fundo.rgb, cor_raso.rgb, smoothstep(0.0, 0.55, rel));
	// Redemoinho: braços que giram para o meio.
	if (redemoinho > 0.0) {
		float braco = 0.5 + 0.5 * sin(ang * 3.0 + d * 10.0 + TIME * 6.0);
		c = mix(c, cor_raso.rgb, braco * redemoinho * 0.5 * smoothstep(0.0, 0.5, rel));
	}
	// Marolas: anéis claros que correm do meio para a borda.
	float m = 0.0;
	if (marolas > 0.0) {
		float onda = fract(rel * marolas - TIME * 0.9);
		m = smoothstep(0.82, 0.92, onda) * (1.0 - smoothstep(0.92, 1.0, onda)) * smoothstep(0.05, 0.3, rel);
	}
	c = mix(c, cor_raso.rgb * 1.3, m * 0.6);
	// Espuma na borda.
	float espuma = smoothstep(0.86, 0.98, rel) * mix(0.6, 1.0, step(0.45, ruido(vec2(ang * 9.0, semente))));
	c = mix(c, cor_espuma.rgb, espuma);
	// Brilhos de luz parados (a poça reflete o céu).
	float b = smoothstep(0.88, 0.96, ruido(p * 9.0 + semente * 11.0 + vec2(TIME * 0.3, 0.0)));
	c += vec3(b) * 0.8;
	float a = alfa * dentro * mix(0.85, 1.0, max(espuma, m));
	ALBEDO = c;
	ALPHA = clamp(a, 0.0, 1.0);
}
