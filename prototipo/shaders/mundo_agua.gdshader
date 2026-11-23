// Água do mundo de Teralume (lagoa e mar da Costa, lago do Bosque, poças de maré). A malha (CenarioTeralume) grava
// em UV.x a profundidade da água em cada vértice (nível da água − altura do chão) e em UV.y a distância até a margem
// seca (m): a água rasa fica transparente e
// clara, deixando a areia aparecer (água na canela), e escurece e fecha com a profundidade. A espuma fica só numa
// faixa estreita na margem (praia, beira das poças e arrebentação no recife); a água funda tem veios
// suaves que andam. Luz em 2 tons como o cenario_toon, para a água não brilhar sozinha à noite.
// Alvo: GL Compatibility. Custo: transparente (uma camada), ruído de valor, sem textura nem leitura de profundidade.
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, specular_disabled;

group_uniforms cor;
uniform vec4 cor_rasa : source_color = vec4(0.42, 0.78, 0.8, 1.0);
uniform vec4 cor_funda : source_color = vec4(0.06, 0.28, 0.52, 1.0);
uniform vec4 cor_espuma : source_color = vec4(0.94, 0.98, 1.0, 1.0);
uniform vec4 cor_sombra : source_color = vec4(0.4, 0.5, 0.7, 1.0);
// Profundidade (m) em que a água já tem a cor e a opacidade da funda.
uniform float profundidade_funda : hint_range(0.5, 10.0) = 2.6;
// Opacidade na beira (rasa) e no fundo.
uniform float alfa_raso : hint_range(0.0, 1.0) = 0.16;
uniform float alfa_fundo : hint_range(0.0, 1.0) = 0.9;

group_uniforms espuma_e_veios;
// Largura (m na horizontal, até a margem seca) da faixa de espuma.
uniform float largura_espuma : hint_range(0.1, 6.0) = 1.4;
uniform float forca_espuma : hint_range(0.0, 1.0) = 0.85;
// Veios da água funda (0 = sem veios) e o desenho deles.
uniform float forca_veios : hint_range(0.0, 1.0) = 0.28;
uniform float escala : hint_range(0.01, 2.0) = 0.22;
uniform float velocidade : hint_range(0.0, 2.0) = 0.18;

varying float profundidade;
varying float margem;
varying vec3 pos_mundo;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float ruido(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

void vertex() {
	profundidade = UV.x;
	margem = UV.y;
	pos_mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	// Ondulação bem leve só onde é fundo (a beira fica parada, sem descolar da areia).
	float k = smoothstep(0.5, 3.0, UV.x);
	VERTEX.y += sin(pos_mundo.x * 0.35 + TIME * 1.1) * cos(pos_mundo.z * 0.3 + TIME * 0.8) * 0.06 * k;
}

void fragment() {
	float k = smoothstep(0.0, profundidade_funda, profundidade);
	vec3 cor = mix(cor_rasa.rgb, cor_funda.rgb, k);
	vec2 q = pos_mundo.xz * escala;
	float onda = ruido(q + vec2(TIME * velocidade, TIME * velocidade * 0.6)) * 0.6
			+ ruido(q * 2.3 - vec2(TIME * velocidade * 0.8, 0.0)) * 0.4;
	float veio = smoothstep(0.6, 0.68, onda) * (1.0 - smoothstep(0.68, 0.78, onda)) * forca_veios * k;
	// Espuma: faixa na borda, recortada por um ruído que anda (ondas quebrando).
	float borda = 1.0 - smoothstep(0.0, largura_espuma, margem);
	float quebra = smoothstep(0.35, 0.55, ruido(pos_mundo.xz * 0.9 + vec2(TIME * 0.5, -TIME * 0.3)));
	float espuma = borda * mix(0.45, 1.0, quebra) * forca_espuma;
	cor = mix(cor, cor_espuma.rgb, clamp(espuma + veio, 0.0, 1.0));
	ALBEDO = cor;
	// Opacidade sobe devagar no raso (k²): a areia aparece bem por baixo da água na canela.
	ALPHA = clamp(max(mix(alfa_raso, alfa_fundo, k * k), espuma * 0.95), 0.0, 1.0);
	ROUGHNESS = 0.6;
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	float iluminado = smoothstep(-0.05, 0.05, ndl);
	vec3 tom = mix(cor_sombra.rgb, vec3(1.0), iluminado);
	DIFFUSE_LIGHT += tom * LIGHT_COLOR * ATTENUATION / PI;
}
