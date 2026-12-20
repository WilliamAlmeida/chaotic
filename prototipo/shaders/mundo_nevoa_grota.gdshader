// Névoa baixa da Grota Velha (frente H4; ArGrota.nevoa): duas camadas rentes ao chão (UV.x = camada) com manchas de
// ruído que correm devagar em direções diferentes. COLOR.a = máscara da borda. Mais rala perto da lente (não tapa a
// câmera nem o explorador) e quando vista de raspão (sem linha dura no horizonte).
// Alvo: GL Compatibility (desktop e mobile). Custo: sem textura; 2 ruídos de valor por fragmento.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

uniform vec4 cor : source_color = vec4(0.72, 0.86, 0.84, 1.0);
uniform float opacidade : hint_range(0.0, 1.0) = 0.32;
// Manchas por metro e velocidade (m/s) com que correm.
uniform float escala = 0.22;
uniform float velocidade = 0.06;
// Distância (m) da lente em que a névoa já está inteira.
uniform float apagar_perto = 3.5;

varying vec3 pos_mundo;
varying float camada;
varying float mascara;

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

float ruido(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash12(i), hash12(i + vec2(1.0, 0.0)), u.x),
			mix(hash12(i + vec2(0.0, 1.0)), hash12(i + vec2(1.0, 1.0)), u.x), u.y);
}

void vertex() {
	pos_mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	camada = UV.x;
	mascara = COLOR.a;
}

void fragment() {
	vec2 dir = mix(vec2(1.0, 0.4), vec2(-0.6, 0.8), camada);
	vec2 p = pos_mundo.xz * escala + dir * TIME * velocidade;
	float n = ruido(p) * 0.65 + ruido(p * 2.3 + 7.0) * 0.35;
	float densa = smoothstep(0.45, 0.85, n);
	float perto = smoothstep(apagar_perto * 0.35, apagar_perto, length(VERTEX));
	float rasante = smoothstep(0.03, 0.3, abs(dot(NORMAL, VIEW)));
	ALBEDO = cor.rgb;
	ALPHA = densa * opacidade * mascara * perto * rasante * mix(1.0, 0.6, camada);
}
