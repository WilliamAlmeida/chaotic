// Piso do átrio do Salão da Rede: lajotas em anéis concêntricos, faixas de metal, filetes de luz e um emblema
// no centro, com a luz em 2 tons do projeto (mesma conta do toon.gdshader, sem brilho de borda).
// Alvo: GL Compatibility (Forward de 1 passe). Orçamento: nenhuma textura, nenhum laço; tudo é conta em
// coordenada polar do vértice local. Sem variantes.
shader_type spatial;

group_uniforms lajotas;
uniform vec4 cor_laje : source_color = vec4(0.19, 0.21, 0.37, 1.0);
uniform vec4 cor_laje_clara : source_color = vec4(0.27, 0.3, 0.48, 1.0);
uniform vec4 cor_junta : source_color = vec4(0.08, 0.09, 0.18, 1.0);
// Raio (m) do disco do emblema central; as lajotas começam depois dele.
uniform float raio_centro = 2.4;
// Largura (m) de cada anel de lajotas.
uniform float largura_anel = 2.0;
// Lajotas no primeiro anel; cada anel seguinte ganha a mesma quantidade.
uniform float lajes_por_anel = 8.0;
// Largura (m) da junta entre lajotas.
uniform float largura_junta = 0.04;

// true = piso quadrado (Anexo de Treino): lajes em fileiras e a borda pelos lados; sem o emblema do centro.
uniform bool quadrado = false;

group_uniforms faixas;
uniform vec4 cor_metal : source_color = vec4(0.8, 0.6, 0.26, 1.0);
uniform vec4 cor_brilho : source_color = vec4(0.35, 0.9, 1.0, 1.0);
uniform float forca_brilho = 0.9;
// Raio (m) da faixa de metal da borda (onde ficam a mureta e as colunas).
uniform float raio_borda = 14.2;
uniform vec4 cor_fora : source_color = vec4(0.13, 0.14, 0.26, 1.0);

group_uniforms luz;
uniform vec4 cor_sombra : source_color = vec4(0.52, 0.48, 0.72, 1.0);
uniform float limiar : hint_range(-1.0, 1.0) = 0.05;
uniform float suavidade : hint_range(0.0, 0.3) = 0.03;

// Largura (m) das faixas de metal e dos filetes de luz.
const float LARGURA_METAL = 0.28;
const float LARGURA_FILETE = 0.07;
// Afastamento (m) do filete de luz em relação à faixa de metal vizinha.
const float FOLGA_FILETE = 0.12;

varying vec2 plano;

float sorteio(vec2 celula) {
	return fract(sin(dot(celula, vec2(127.1, 311.7))) * 43758.5453);
}

// 1 dentro da faixa [de, ate] do raio, com a borda suavizada pela derivada (sem serrilhado ao longe).
float faixa(float r, float de, float ate, float aa) {
	return smoothstep(de - aa, de + aa, r) * (1.0 - smoothstep(ate - aa, ate + aa, r));
}

void vertex() {
	plano = VERTEX.xz;
}

void fragment() {
	float r = quadrado ? max(abs(plano.x), abs(plano.y)) : length(plano);
	float aa = fwidth(r) + 0.0005;
	float volta = atan(plano.y, plano.x) / TAU + 0.5;

	// Lajotas: anel pelo raio, laje pelo ângulo; anéis alternados ficam defasados em meia laje.
	float anel = max(floor((r - raio_centro) / largura_anel), 0.0);
	float n = lajes_por_anel * (anel + 1.0);
	float t = volta * n + anel * 0.5;
	float tom = sorteio(vec2(mod(floor(t), n), anel));
	vec3 base = mix(cor_laje.rgb, cor_laje_clara.rgb, tom * 0.75);
	float d_raio = (0.5 - abs(fract((r - raio_centro) / largura_anel) - 0.5)) * largura_anel;
	float d_angulo = (0.5 - abs(fract(t) - 0.5)) * (TAU * r / n);
	float d_junta = min(d_raio, d_angulo);
	if (quadrado) {
		// Fileiras de lajes desencontradas em meia laje.
		vec2 grade = plano / largura_anel;
		grade.x += 0.5 * mod(floor(grade.y), 2.0);
		tom = sorteio(floor(grade));
		vec2 ate = (0.5 - abs(fract(grade) - 0.5)) * largura_anel;
		d_junta = min(ate.x, ate.y);
		base = mix(cor_laje.rgb, cor_laje_clara.rgb, tom * 0.75);
	}
	// A junta some quando fica mais fina que um pixel (evita cintilar ao longe).
	float junta = (1.0 - smoothstep(largura_junta * 0.5, largura_junta * 0.5 + aa, d_junta))
			* clamp(largura_junta / (aa * 2.0), 0.0, 1.0);
	base = mix(base, cor_junta.rgb, junta);

	// Disco central: pedra escura com uma estrela de 4 pontas de metal e outra menor, girada, de luz.
	float no_centro = quadrado ? 0.0 : 1.0 - step(raio_centro - LARGURA_METAL, r);
	float ponta = abs(cos(volta * TAU * 2.0));
	float ponta_b = abs(sin(volta * TAU * 2.0));
	float estrela = 1.0 - smoothstep(-aa, aa, r - mix(0.42, 1.95, pow(ponta, 6.0)));
	float estrela_b = (1.0 - smoothstep(-aa, aa, r - mix(0.3, 1.15, pow(ponta_b, 6.0)))) * (1.0 - estrela);
	vec3 centro = mix(cor_junta.rgb * 1.5, cor_metal.rgb, estrela);
	base = mix(base, centro, no_centro);

	// Faixas de metal: em volta do disco central e na borda; depois da borda, pedra lisa mais escura.
	float metal = (quadrado ? 0.0 : faixa(r, raio_centro - LARGURA_METAL, raio_centro, aa))
			+ faixa(r, raio_borda - LARGURA_METAL, raio_borda, aa);
	base = mix(base, cor_fora.rgb, smoothstep(raio_borda - aa, raio_borda + aa, r));
	base = mix(base, cor_metal.rgb, clamp(metal, 0.0, 1.0));

	// Filetes de luz: junto das duas faixas de metal, mais a estrela menor do centro.
	float filete_centro = raio_centro + FOLGA_FILETE;
	float filete_borda = raio_borda - LARGURA_METAL - FOLGA_FILETE - LARGURA_FILETE;
	float luz = (quadrado ? 0.0 : faixa(r, filete_centro, filete_centro + LARGURA_FILETE, aa))
			+ faixa(r, filete_borda, filete_borda + LARGURA_FILETE, aa)
			+ estrela_b * no_centro;
	luz = clamp(luz, 0.0, 1.0);
	base = mix(base, cor_brilho.rgb * 0.5, luz);

	ALBEDO = base;
	EMISSION = cor_brilho.rgb * luz * forca_brilho * (0.82 + 0.18 * sin(TIME * 1.4));
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}

void light() {
	float sombra = LIGHT_IS_DIRECTIONAL ? smoothstep(0.35, 0.55, ATTENUATION) : 1.0;
	float queda = LIGHT_IS_DIRECTIONAL ? 1.0 : ATTENUATION;
	float iluminado = smoothstep(limiar - suavidade, limiar + suavidade, dot(NORMAL, LIGHT)) * sombra;
	DIFFUSE_LIGHT += mix(cor_sombra.rgb, vec3(1.0), iluminado) * LIGHT_COLOR * queda / PI;
}
