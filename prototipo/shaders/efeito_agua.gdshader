// Água dos golpes de Maré (frente H3): corpo de água com fundo escuro, borda rasa e clara (fresnel), correnteza
// que corre pela malha, espuma branca na crista (UV.y alto) quebrada em flocos e brilhos de luz que piscam.
// A malha ondula no vértice. Sem luz própria (unshaded), como os outros efeitos; alfa controlado por `alfa`.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_mix;

uniform vec4 cor_fundo : source_color = vec4(0.07, 0.32, 0.72, 1.0);
uniform vec4 cor_raso : source_color = vec4(0.45, 0.85, 1.0, 1.0);
uniform vec4 cor_espuma : source_color = vec4(0.96, 1.0, 1.0, 1.0);
uniform float alfa : hint_range(0.0, 1.0) = 1.0;
uniform float brilho = 1.0;
// 0..1: quanto da malha (de cima para baixo, pelo UV.y) vira espuma.
uniform float espuma = 0.3;
// Velocidade da correnteza ao longo do UV.y (negativa = desce).
uniform float correnteza = 1.6;
// Ondulação do vértice (m, no espaço da malha).
uniform float ondular = 0.04;
// Transparência do miolo (0 = cheio, 1 = só a borda).
uniform float miolo_vazado = 0.25;
// Desloca o desenho entre duas peças iguais (não ficam em fase).
uniform float semente = 0.0;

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

void vertex() {
	float t = TIME * 3.0 + semente * 7.0;
	float o = sin(UV.x * 25.1 + t) * 0.6 + sin(UV.y * 9.0 - t * 1.3 + UV.x * 12.0) * 0.4;
	VERTEX += NORMAL * o * ondular;
}

void fragment() {
	float frente = clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0);
	float rim = pow(1.0 - frente, 1.6);
	vec2 uv = vec2(UV.x * 6.0 + semente, UV.y * 3.0 - TIME * correnteza);
	float fluxo = ruido(uv * vec2(1.0, 2.5));
	float veio = smoothstep(0.55, 0.85, ruido(uv * vec2(2.0, 5.0) + 3.1));
	// Corpo: fundo saturado no meio, borda rasa (fresnel) e correnteza clara; o branco fica para a espuma.
	vec3 c = mix(cor_fundo.rgb, cor_raso.rgb, clamp(rim * 1.1 + fluxo * 0.3, 0.0, 1.0));
	c = mix(c, cor_raso.rgb * 1.08, veio * 0.35);
	// Espuma na crista: faixa de cima quebrada em flocos que correm.
	float crista = smoothstep(1.0 - espuma - 0.08, 1.0 - espuma + 0.06, UV.y + (ruido(uv * 4.0) - 0.5) * 0.25);
	float flocos = step(0.42, ruido(uv * vec2(5.0, 7.0) + 9.0));
	float esp = crista * mix(0.35, 1.0, flocos);
	c = mix(c, cor_espuma.rgb, esp);
	// Brilho: pontos de luz que piscam na superfície.
	float b = ruido(vec2(UV.x * 40.0 + semente * 3.0, UV.y * 18.0 - TIME * 2.0));
	float brilho_luz = smoothstep(0.86, 0.95, b) * (0.5 + 0.5 * frente);
	c += vec3(brilho_luz) * 0.7;
	float a = alfa * cor_fundo.a * mix(1.0 - miolo_vazado, 1.0, rim);
	a = max(a, alfa * esp);
	a = max(a, alfa * brilho_luz);
	ALBEDO = c * brilho;
	ALPHA = clamp(a, 0.0, 1.0);
}
