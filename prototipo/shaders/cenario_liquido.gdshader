// Líquido animado do cenário: lava e água, nas poças de perigo da arena e nos planos da
// paisagem (mar, rios de lava). Duas camadas de ruído correndo em direções diferentes; onde
// elas se cruzam aparecem os "veios" claros (reflexos na água, rachaduras brilhantes na lava).
// Luz em 2 tons como o toon.gdshader, para receber a sombra dos lutadores.
// Alvo: GL Compatibility (desktop e mobile). Custo: 3 ruídos de valor por fragmento, sem textura.
shader_type spatial;

group_uniforms cores;
uniform vec4 cor_funda : source_color = vec4(0.05, 0.2, 0.45, 1.0);
uniform vec4 cor_rasa : source_color = vec4(0.12, 0.42, 0.7, 1.0);
uniform vec4 cor_veio : source_color = vec4(0.75, 0.93, 1.0, 1.0);
// Espuma (água) ou crosta (lava) na beirada da poça.
uniform vec4 cor_borda : source_color = vec4(1.0);
uniform vec4 cor_sombra : source_color = vec4(0.52, 0.48, 0.72, 1.0);
// Brilho próprio da base e dos veios (lava alta; água baixa).
uniform float emissao : hint_range(0.0, 4.0) = 0.0;
uniform float emissao_veio : hint_range(0.0, 6.0) = 0.3;

group_uniforms padrao;
// Tamanho do desenho (ciclos por metro) e velocidade da correnteza.
uniform float escala = 0.35;
uniform float velocidade = 0.12;
uniform float largura_veio : hint_range(0.01, 0.5) = 0.08;

group_uniforms borda;
// Raio da poça (0 = plano da paisagem, sem beirada) e largura da espuma/crosta, em metros.
uniform float raio_borda = 0.0;
uniform float largura_borda = 0.25;

group_uniforms distancia;
// O desenho some entre estas distâncias da câmera (m), para não cintilar no horizonte.
uniform float sumir_inicio = 60.0;
uniform float sumir_fim = 170.0;

varying vec3 pos_mundo;
varying vec3 pos_local;

float acaso(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

// Ruído de valor suavizado (0..1).
float ruido(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = acaso(i);
	float b = acaso(i + vec2(1.0, 0.0));
	float c = acaso(i + vec2(0.0, 1.0));
	float d = acaso(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

void vertex() {
	pos_local = VERTEX;
	pos_mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = pos_mundo.xz * escala;
	float t = TIME * velocidade;
	float n1 = ruido(p + vec2(t, t * 0.6));
	float n2 = ruido(p * 1.7 + vec2(-t * 0.8, t * 0.5) + n1 * 0.8);
	float perto = 1.0 - smoothstep(sumir_inicio, sumir_fim, length(VERTEX));
	float veio = (1.0 - smoothstep(largura_veio * 0.6, largura_veio, abs(n1 - n2))) * perto;
	float mancha = smoothstep(0.46, 0.54, ruido(p * 0.45 - vec2(t * 0.3)));
	vec3 base = mix(cor_funda.rgb, cor_rasa.rgb, mix(0.35, mancha, perto) * 0.7);
	// Beirada ondulando de leve.
	float d = length(pos_local.xz) + (n1 - 0.5) * largura_borda * 0.8;
	float borda = smoothstep(raio_borda - largura_borda, raio_borda - largura_borda * 0.75, d) * step(0.001, raio_borda);
	ALBEDO = mix(mix(base, cor_veio.rgb, veio), cor_borda.rgb, borda);
	EMISSION = (base * emissao + cor_veio.rgb * veio * emissao_veio) * (1.0 - borda);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}

void light() {
	float sombra = LIGHT_IS_DIRECTIONAL ? smoothstep(0.35, 0.55, ATTENUATION) : 1.0;
	float queda = LIGHT_IS_DIRECTIONAL ? 1.0 : ATTENUATION;
	float iluminado = smoothstep(0.02, 0.08, dot(NORMAL, LIGHT)) * sombra;
	DIFFUSE_LIGHT += mix(cor_sombra.rgb, vec3(1.0), iluminado) * LIGHT_COLOR * queda / PI;
}
