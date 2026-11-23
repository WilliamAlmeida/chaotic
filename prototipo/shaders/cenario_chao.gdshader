// Chão da arena com desenho por tema: manchas, lajotas (grade ou radiais), rachaduras, ondas de
// areia, grade técnica, anéis e emblema. Cada desenho tem um peso 0..1 (sem ramificação).
// Marca sempre o limite da luta (raio_limite): linha grossa, tracejado por dentro e faixa
// escurecida por fora. Luz em 2 tons como o toon.gdshader, para receber sombra.
// Alvo: GL Compatibility (desktop e mobile). Custo: 4 ruídos de valor + 1 Voronoi 3x3 por
// fragmento, só no disco do chão; sem textura.
shader_type spatial;

group_uniforms cores;
uniform vec4 cor : source_color = vec4(0.4, 0.4, 0.4, 1.0);
// Segundo tom (manchas, ondas).
uniform vec4 cor_b : source_color = vec4(0.5, 0.5, 0.5, 1.0);
uniform vec4 cor_junta : source_color = vec4(0.2, 0.2, 0.2, 1.0);
uniform vec4 cor_lateral : source_color = vec4(0.25, 0.25, 0.25, 1.0);
uniform vec4 cor_sombra : source_color = vec4(0.52, 0.48, 0.72, 1.0);

group_uniforms limite;
uniform float raio_limite = 20.0;
uniform float largura_limite = 0.32;
uniform vec4 cor_limite : source_color = vec4(1.0, 0.85, 0.35, 1.0);
uniform float emissao_limite : hint_range(0.0, 4.0) = 0.5;
// Tom da faixa além do limite.
uniform vec4 cor_fora : source_color = vec4(0.15, 0.15, 0.15, 1.0);
// Quanto a faixa de fora cobre o chão (0 a 1).
uniform float forca_fora : hint_range(0.0, 1.0) = 0.8;
// Brilho suave da cor do limite por dentro (0 = sem), numa faixa de `largura_brilho` metros.
uniform float brilho_borda : hint_range(0.0, 1.0) = 0.0;
uniform float largura_brilho = 1.6;

group_uniforms manchas;
uniform float manchas : hint_range(0.0, 1.0) = 0.6;
uniform float escala_manchas = 0.16;
uniform float ondas : hint_range(0.0, 1.0) = 0.0;
uniform float frequencia_ondas = 3.0;

group_uniforms lajotas;
uniform float lajotas : hint_range(0.0, 1.0) = 0.0;
uniform float tamanho_lajota = 2.0;
uniform float lajotas_radiais : hint_range(0.0, 1.0) = 0.0;
uniform float largura_anel = 2.5;
// Quanto cada lajota varia de tom em relação às vizinhas.
uniform float variacao_lajota : hint_range(0.0, 0.6) = 0.22;

group_uniforms rachaduras;
uniform float rachaduras : hint_range(0.0, 1.0) = 0.0;
uniform float escala_rachadura = 0.3;
uniform float largura_rachadura : hint_range(0.002, 0.3) = 0.02;
// 0 = rachado por igual; 1 = só em manchas.
uniform float mascara_rachadura : hint_range(0.0, 1.0) = 0.5;
uniform vec4 cor_rachadura : source_color = vec4(0.1, 0.1, 0.1, 1.0);
uniform float emissao_rachadura : hint_range(0.0, 6.0) = 0.0;

group_uniforms linhas;
uniform vec4 cor_linha : source_color = vec4(0.4, 0.9, 1.0, 1.0);
uniform float emissao_linha : hint_range(0.0, 6.0) = 0.0;
uniform float grade : hint_range(0.0, 1.0) = 0.0;
uniform float tamanho_grade = 2.5;
uniform float aneis : hint_range(0.0, 1.0) = 0.0;
uniform vec2 raios_aneis = vec2(6.0, 13.0);
uniform float emblema : hint_range(0.0, 1.0) = 0.0;

// Meia largura (m) das juntas e das linhas, e a faixa de suavização (antisserrilhado).
const float MEIA_JUNTA = 0.035;
const float MEIA_LINHA = 0.06;
const float SUAVE = 0.04;
// Segmentos do tracejado de aviso, 0,7 m por dentro do limite.
const float TRACOS = 72.0;
const float RECUO_TRACEJADO = 0.7;

varying vec3 pos;
varying vec3 normal_local;

float acaso(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

vec2 acaso2(vec2 p) {
	return fract(sin(vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)))) * 43758.5453);
}

float ruido(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(acaso(i), acaso(i + vec2(1.0, 0.0)), f.x),
			mix(acaso(i + vec2(0.0, 1.0)), acaso(i + vec2(1.0, 1.0)), f.x), f.y);
}

// Distância entre as duas células de Voronoi mais próximas: perto de 0 nas divisas (rachaduras).
float divisa_celulas(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	float f1 = 8.0;
	float f2 = 8.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 g = vec2(float(x), float(y));
			float d = length(g + acaso2(i + g) - f);
			f2 = min(f2, max(d, f1));
			f1 = min(f1, d);
		}
	}
	return f2 - f1;
}

// 1 em cima da linha (a `d` metros dela), 0 fora.
float traco(float d, float meia_largura) {
	return 1.0 - smoothstep(meia_largura, meia_largura + SUAVE, d);
}

void vertex() {
	pos = VERTEX;
	normal_local = NORMAL;
}

void fragment() {
	vec2 p = pos.xz;
	float r = length(p);
	float angulo = atan(p.y, p.x) / TAU + 0.5;
	float topo = step(0.5, normal_local.y);

	// Manchas em dois tons e ondas de areia.
	float m = ruido(p * escala_manchas) * 0.65 + ruido(p * escala_manchas * 2.9 + 17.0) * 0.35;
	vec3 base = mix(cor.rgb, cor_b.rgb, smoothstep(0.47, 0.53, m) * manchas);
	float onda = sin((p.x * 0.8 + p.y * 0.3) * frequencia_ondas + ruido(p * 0.25) * 7.0);
	base = mix(base, cor_b.rgb, smoothstep(0.3, 0.5, onda) * ondas);

	// Lajotas em grade (fiadas desencontradas).
	vec2 q = p / tamanho_lajota;
	q.x += 0.5 * floor(q.y);
	vec2 fq = abs(fract(q) - 0.5);
	float junta = traco((0.5 - max(fq.x, fq.y)) * tamanho_lajota, MEIA_JUNTA) * lajotas;
	float tom = (acaso(floor(q)) - 0.5) * lajotas;

	// Lajotas radiais: anéis divididos em gomos de arco parecido.
	float indice_anel = floor(r / largura_anel);
	float gomos = 6.0 * (indice_anel + 1.0);
	float a = angulo * gomos + acaso(vec2(indice_anel, 3.0));
	float dist_anel = (0.5 - abs(fract(r / largura_anel) - 0.5)) * largura_anel;
	float dist_gomo = (0.5 - abs(fract(a) - 0.5)) * (TAU * r / gomos);
	junta = max(junta, traco(min(dist_anel, dist_gomo), MEIA_JUNTA) * lajotas_radiais);
	tom += (acaso(vec2(indice_anel, floor(a))) - 0.5) * lajotas_radiais;

	base *= 1.0 + tom * variacao_lajota;
	base = mix(base, cor_junta.rgb, junta);

	// Rachaduras (podem brilhar: lava por baixo).
	float mascara = mix(1.0, smoothstep(0.4, 0.6, ruido(p * 0.11 + 5.0)), mascara_rachadura);
	float divisa = divisa_celulas(p * escala_rachadura);
	float rachadura = (1.0 - smoothstep(largura_rachadura, largura_rachadura * 1.7, divisa)) * rachaduras * mascara;
	base = mix(base, cor_rachadura.rgb, rachadura);

	// Linhas: grade técnica, anéis decorativos e emblema central.
	vec2 gq = (0.5 - abs(fract(p / tamanho_grade) - 0.5)) * tamanho_grade;
	float linha = traco(min(gq.x, gq.y), MEIA_LINHA * 0.6) * grade;
	linha += traco(min(abs(r - raios_aneis.x), abs(r - raios_aneis.y)), MEIA_LINHA) * aneis;
	float losango = abs(p.x) + abs(p.y);
	float desenho = traco(abs(losango - 2.6), MEIA_LINHA * 1.6) + traco(abs(r - 3.6), MEIA_LINHA * 1.6)
			+ traco(abs(losango - 1.2), MEIA_LINHA);
	linha = clamp(linha + desenho * emblema, 0.0, 1.0);
	base = mix(base, cor_linha.rgb, linha);

	// Limite da luta: faixa de fora, linha e tracejado de aviso.
	float fora = smoothstep(raio_limite, raio_limite + 0.15, r);
	float dentro_brilho = (1.0 - fora) * smoothstep(raio_limite - largura_brilho, raio_limite, r);
	base = mix(base, cor_fora.rgb, fora * forca_fora);
	base = mix(base, cor_limite.rgb, dentro_brilho * brilho_borda * 0.55);
	float limite = traco(abs(r - raio_limite), largura_limite * 0.5);
	float tracejado = step(0.5, fract(angulo * TRACOS)) * traco(abs(r - (raio_limite - RECUO_TRACEJADO)), MEIA_LINHA);
	base = mix(base, cor_limite.rgb, max(limite, tracejado * 0.7));

	// Lateral da plataforma: camadas horizontais.
	vec3 lateral = cor_lateral.rgb * (0.82 + 0.18 * step(0.5, fract(pos.y * 3.0)));
	ALBEDO = mix(lateral, base, topo);
	EMISSION = (cor_rachadura.rgb * rachadura * emissao_rachadura * (1.0 - fora)
			+ cor_linha.rgb * linha * emissao_linha * (1.0 - fora)
			+ cor_limite.rgb * (limite + dentro_brilho * brilho_borda * 0.5) * emissao_limite) * topo;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}

void light() {
	float sombra = LIGHT_IS_DIRECTIONAL ? smoothstep(0.35, 0.55, ATTENUATION) : 1.0;
	float queda = LIGHT_IS_DIRECTIONAL ? 1.0 : ATTENUATION;
	float iluminado = smoothstep(0.02, 0.08, dot(NORMAL, LIGHT)) * sombra;
	DIFFUSE_LIGHT += mix(cor_sombra.rgb, vec3(1.0), iluminado) * LIGHT_COLOR * queda / PI;
}
