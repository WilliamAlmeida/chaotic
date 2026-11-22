// Interior do Nó (portal de saída do Salão): redemoinho em duas espirais que giram em sentidos opostos,
// miolo claro e borda luminosa, em tons chapados (cel). Malha: um quad de pé; o disco é recortado pelo UV.
// Alvo: GL Compatibility, passe transparente. Orçamento: nenhuma textura, nenhum laço. Sem variantes.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_opaque;

uniform vec4 cor_fundo : source_color = vec4(0.03, 0.1, 0.3, 1.0);
uniform vec4 cor_meio : source_color = vec4(0.1, 0.55, 0.9, 1.0);
uniform vec4 cor_clara : source_color = vec4(0.7, 1.0, 1.0, 1.0);
// Braços de cada espiral e o quanto ela se enrola na direção do centro.
uniform float bracos = 3.0;
uniform float torcao = 2.6;
uniform float velocidade = 1.0;
uniform float energia = 1.5;

// Evita log(0) no centro.
const float RAIO_MINIMO = 0.04;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float angulo = atan(p.y, p.x);
	float enrolado = log(r + RAIO_MINIMO) * torcao;

	float espiral_a = 0.5 + 0.5 * sin(bracos * (angulo + enrolado) - TIME * 2.0 * velocidade);
	float espiral_b = 0.5 + 0.5 * sin((bracos + 2.0) * (angulo - enrolado * 0.7) + TIME * 1.3 * velocidade);
	// Tons chapados: cada espiral vira uma faixa de borda quase dura.
	float faixa_a = smoothstep(0.42, 0.58, espiral_a);
	float faixa_b = smoothstep(0.6, 0.72, espiral_a * espiral_b);

	vec3 cor = mix(cor_fundo.rgb, cor_meio.rgb, faixa_a * (0.35 + 0.65 * r));
	cor = mix(cor, cor_clara.rgb, faixa_b * 0.85);
	cor = mix(cor, cor_clara.rgb, (1.0 - smoothstep(0.0, 0.42, r)) * (0.75 + 0.25 * sin(TIME * 3.0)));
	cor += cor_clara.rgb * smoothstep(0.8, 1.0, r) * 0.6;

	ALBEDO = cor * energia;
	ALPHA = 1.0 - smoothstep(0.97, 1.0, r);
}
