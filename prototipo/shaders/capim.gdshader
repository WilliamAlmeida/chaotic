// Capim alto das moitas (MoitaCapim): lâminas finas num MultiMesh, no mesmo cel shading em 2 tons do
// cenario_toon.gdshader, sem contorno e sem sombras (não projeta e ignora a atenuação de sombra).
// A malha da lâmina é gerada pela MoitaCapim: UV.y vai de 0 na base a 1 na ponta, UV.x atravessa a lâmina.
// Por instância (INSTANCE_CUSTOM): rgb = cor da lâmina em sRGB (a cor da moita já variada), a = fase do vento.
// O vento e o afastamento do Explorador movem só a ponta (peso UV.y²); a base fica presa no chão.
// Alvo: GL Compatibility (desktop e mobile). Custo: sem textura; ~2 sin por vértice, 7 vértices por lâmina.
shader_type spatial;
render_mode cull_disabled, world_vertex_coords;

group_uniforms cor;
// Escurece a base (multiplica a cor da instância no pé da lâmina).
uniform float escuro_base : hint_range(0.0, 1.0) = 0.45;
// Clareia a ponta (multiplica a cor da instância na ponta).
uniform float claro_ponta : hint_range(1.0, 2.0) = 1.35;
// Tom multiplicado pela luz no lado da sombra (o mesmo do cenario_toon: sombra colorida, nunca preta).
uniform vec4 cor_sombra : source_color = vec4(0.52, 0.48, 0.72, 1.0);

group_uniforms luz;
uniform float limiar : hint_range(-1.0, 1.0) = 0.05;
uniform float suavidade : hint_range(0.0, 0.3) = 0.08;
// Quanto a normal da lâmina vira para cima (1 = luz de "tapete", sem listras de face).
uniform float normal_para_cima : hint_range(0.0, 1.0) = 0.65;

group_uniforms vento;
// Direção do vento no plano XZ do mundo.
uniform vec2 direcao_vento = vec2(0.8, 0.6);
// Deslocamento da ponta (m) no balanço e quanto ela fica inclinada a favor do vento sem balançar.
uniform float forca_vento : hint_range(0.0, 0.5) = 0.12;
uniform float inclinacao_vento : hint_range(0.0, 0.5) = 0.06;
// Velocidade (rad/s) e comprimento da onda (rad por metro) que passa pela moita.
uniform float velocidade_vento : hint_range(0.0, 8.0) = 1.8;
uniform float frequencia_vento : hint_range(0.0, 2.0) = 0.35;

group_uniforms explorador;
// Posição do Explorador no mundo (a MoitaCapim atualiza uma vez por quadro).
uniform vec3 posicao_explorador = vec3(0.0, -1000.0, 0.0);
// Raio (m) em que as lâminas se afastam e o quanto a ponta se afasta (m) junto do corpo.
uniform float raio_afastar : hint_range(0.0, 3.0) = 1.1;
uniform float forca_afastar : hint_range(0.0, 1.0) = 0.45;

// Expoente da conversão sRGB -> linear da cor da instância.
const float GAMA = 2.2;

varying vec3 cor_linear;
varying float altura_rel;

void vertex() {
	altura_rel = UV.y;
	cor_linear = pow(INSTANCE_CUSTOM.rgb, vec3(GAMA));
	// Com world_vertex_coords, VERTEX já está no mundo; a raiz é a origem da instância.
	vec3 raiz = MODEL_MATRIX[3].xyz;
	float comprimento = length(MODEL_MATRIX[1].xyz);
	float peso = UV.y * UV.y * comprimento;

	vec2 dir = normalize(direcao_vento);
	float fase = INSTANCE_CUSTOM.a * 6.2831853;
	float onda = sin(TIME * velocidade_vento + dot(raiz.xz, dir) * frequencia_vento * 6.2831853 + fase);
	onda += 0.35 * sin(TIME * velocidade_vento * 2.3 + fase * 1.7);
	vec2 desloca = dir * (onda * forca_vento + inclinacao_vento);

	// Afastamento: empurra a ponta para fora do Explorador (só perto dele e na altura do corpo).
	vec2 para_fora = raiz.xz - posicao_explorador.xz;
	float dist = length(para_fora);
	float perto = (1.0 - smoothstep(raio_afastar * 0.3, raio_afastar, dist))
			* step(abs(posicao_explorador.y - raiz.y), 2.5);
	vec2 fora = dist > 0.001 ? para_fora / dist : dir;
	desloca += fora * perto * forca_afastar;

	VERTEX.xz += desloca * peso;
	// Abaixa um pouco a ponta ao se inclinar (a lâmina não estica).
	VERTEX.y -= dot(desloca, desloca) * peso * 0.6;
}

void fragment() {
	vec3 cima = (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz;
	NORMAL = normalize(mix(NORMAL, cima, normal_para_cima));
	float t = smoothstep(0.0, 1.0, altura_rel);
	ALBEDO = cor_linear * mix(escuro_base, claro_ponta, t);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}

void light() {
	float queda = LIGHT_IS_DIRECTIONAL ? 1.0 : ATTENUATION;
	float ndl = dot(NORMAL, LIGHT);
	float iluminado = smoothstep(limiar - suavidade, limiar + suavidade, ndl);
	vec3 tom = mix(cor_sombra.rgb, vec3(1.0), iluminado);
	DIFFUSE_LIGHT += tom * LIGHT_COLOR * queda / PI;
}
