// Chão do mundo de Teralume (TerrenoTeralume). Mesma luz em 2 tons do cenario_toon.gdshader; a cor base vem da
// cor de vértice (já misturada entre as regiões) e o detalhe de cada região é desenhado aqui, pesado pelos pesos
// das regiões que a malha grava em UV (cinzas, marés) e UV2 (rocha, dunas); o Bosque é o resto.
//   Bosque: manchas de grama.          Cinzas: rachaduras acesas no basalto.
//   Marés: areia molhada perto do mar. Rocha: lajes e estratos claros.  Dunas: ondulações da areia.
// Encostas íngremes ficam facetadas (cara de pedra talhada); o chão plano fica liso.
// Detalhe de perto (frente G5, 2026-12-19; some com a distância para não cintilar): flores, fios de capim e terra
// batida no Bosque; cinza assentada e cascalho nas Cinzas; conchas redondas, marcas de onda e areia molhada morena
// nas Marés; cascalho e poeira de cristal que cintila na Rocha; seixos e ondulação fina nas Dunas.
// Alvo: GL Compatibility. Custo: sem textura; ruído de valor e um Voronoi 3x3 por fragmento.
// Os `if (peso > 0.01)` são de propósito: o peso muda devagar no espaço (coerente entre fragmentos vizinhos) e
// pulam o Voronoi e as lajes fora das Cinzas e da Rocha, que é a maior parte da tela.
shader_type spatial;

group_uniforms luz;
uniform vec4 cor_sombra : source_color = vec4(0.45, 0.45, 0.62, 1.0);
uniform float limiar : hint_range(-1.0, 1.0) = 0.05;
uniform float suavidade : hint_range(0.0, 0.3) = 0.05;

group_uniforms detalhe;
uniform vec4 cor_brasa : source_color = vec4(1.0, 0.34, 0.06, 1.0);
uniform float forca_brasa : hint_range(0.0, 8.0) = 1.5;
uniform float nivel_mar = -1.25;
// Inclinação (normal.y) abaixo da qual o chão fica facetado.
uniform float facetar_abaixo : hint_range(0.0, 1.0) = 0.86;

group_uniforms detalhe_de_perto;
// Distância (m) da câmera em que o detalhe miúdo começa a sumir e some de todo.
uniform float perto_ini = 22.0;
uniform float perto_fim = 55.0;
uniform vec4 cor_terra : source_color = vec4(0.45, 0.36, 0.24, 1.0);
uniform vec4 cor_flor_a : source_color = vec4(1.0, 0.96, 0.84, 1.0);
uniform vec4 cor_flor_b : source_color = vec4(1.0, 0.8, 0.22, 1.0);
uniform vec4 cor_flor_c : source_color = vec4(0.78, 0.58, 1.0, 1.0);
uniform vec4 cor_cinza_assentada : source_color = vec4(0.58, 0.54, 0.52, 1.0);
uniform vec4 cor_concha_a : source_color = vec4(0.97, 0.92, 0.86, 1.0);
uniform vec4 cor_concha_b : source_color = vec4(0.96, 0.66, 0.6, 1.0);
uniform vec4 cor_cristal : source_color = vec4(0.78, 0.56, 1.0, 1.0);

const float GAMA = 2.2;

varying vec3 cor_linear;
varying vec4 pesos;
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

// Pontinho (flor, seixo, concha): uma chance por célula de `tam` m, uma pinta oval de até `raio` m (tamanho e giro
// sorteados) num lugar sorteado da célula, com borda suave do tamanho de um pixel. `sorteio` devolve um número da
// célula (0..1) para a cor.
float pontinho(vec2 p, float tam, float chance, float raio, out float sorteio) {
	vec2 c = floor(p / tam);
	sorteio = hash(c + 11.3);
	if (hash(c + 3.7) > chance) {
		return 0.0;
	}
	vec2 centro = (c + 0.2 + 0.6 * vec2(hash(c + 1.1), hash(c + 2.9))) * tam;
	float a = hash(c + 7.7) * 3.1416;
	vec2 rel = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * (p - centro);
	float d = length(rel * vec2(1.0, 1.7));
	float r = raio * (0.5 + 0.5 * hash(c + 5.3));
	float aa = max(fwidth(d), 0.002);
	return 1.0 - smoothstep(r - aa, r + aa, d);
}

vec3 linear(vec3 c) {
	return pow(c, vec3(GAMA));
}

// Distância até a borda da célula de Voronoi mais próxima (rachaduras).
float borda_voronoi(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	float d1 = 8.0;
	float d2 = 8.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 c = vec2(float(x), float(y));
			vec2 o = vec2(hash(i + c), hash(i + c + 17.3));
			float d = length(c + o - f);
			if (d < d1) {
				d2 = d1;
				d1 = d;
			} else if (d < d2) {
				d2 = d;
			}
		}
	}
	return d2 - d1;
}

void vertex() {
	cor_linear = pow(COLOR.rgb, vec3(GAMA));
	pesos = vec4(UV, UV2);
	pos_mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 normal_face = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
	normal_face = dot(normal_face, VIEW) < 0.0 ? -normal_face : normal_face;
	vec3 normal_mundo = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
	float ingreme = 1.0 - smoothstep(facetar_abaixo - 0.04, facetar_abaixo + 0.04, normal_mundo.y);
	NORMAL = normalize(mix(NORMAL, normal_face, ingreme));

	vec2 p = pos_mundo.xz;
	float w_bosque = clamp(1.0 - pesos.x - pesos.y - pesos.z - pesos.w, 0.0, 1.0);
	vec3 cor = cor_linear;
	float emissao = 0.0;
	vec3 brilho_extra = vec3(0.0);
	float plano = 1.0 - ingreme;
	// 1 perto da câmera, 0 longe: o detalhe miúdo some antes de virar cintilação.
	float perto = 1.0 - smoothstep(perto_ini, perto_fim, length(VERTEX));
	float sorteio = 0.0;

	// Bosque: manchas de grama clara e escura.
	float mancha = ruido(p * 0.16) * 0.65 + ruido(p * 0.9) * 0.35;
	cor *= mix(1.0, 0.82 + 0.36 * mancha, w_bosque);
	if (w_bosque > 0.01) {
		// Fios de capim: listras finas cuja direção muda em manchas.
		float ang = ruido(p * 0.08) * 6.2832;
		float fio = sin(dot(p, vec2(cos(ang), sin(ang))) * 21.0 + ruido(p * 1.7) * 5.0);
		cor *= 1.0 + fio * 0.05 * w_bosque * perto * plano;
		// Terra batida em manchas (clareiras, pé das árvores).
		float terra = smoothstep(0.68, 0.82, ruido(p * 0.045 + 7.3) * 0.75 + ruido(p * 0.42) * 0.25);
		cor = mix(cor, linear(cor_terra.rgb) * (0.8 + 0.4 * ruido(p * 1.3)), terra * w_bosque * plano * 0.6);
		// Flores em moitas: brancas, amarelas e lilases.
		float moita = smoothstep(0.42, 0.68, ruido(p * 0.11 + 2.0));
		float flor = pontinho(p, 0.45, 0.8 * moita, 0.075, sorteio);
		vec3 cor_flor = sorteio < 0.45 ? cor_flor_a.rgb : (sorteio < 0.78 ? cor_flor_b.rgb : cor_flor_c.rgb);
		cor = mix(cor, linear(cor_flor), flor * w_bosque * plano * (1.0 - terra) * perto);
	}

	// Cinzas: rachaduras acesas no basalto, mais vivas no plano (nas encostas viram fissuras escuras).
	if (pesos.x > 0.01) {
		vec2 q = p * 0.2 + vec2(ruido(p * 0.11), ruido(p * 0.11 + 5.0)) * 1.4;
		float fissura = 1.0 - smoothstep(0.02, 0.06, borda_voronoi(q));
		float pulso = 0.75 + 0.25 * sin(TIME * 1.3 + ruido(p * 0.05) * 6.28);
		// Só algumas manchas do chão têm as rachaduras acesas (o resto fica com fissuras escuras).
		float acesa = smoothstep(0.58, 0.68, ruido(p * 0.035 + 3.1));
		cor = mix(cor, cor * 0.7, fissura * pesos.x);
		// Cinza assentada em manchas claras (apaga as rachaduras acesas por baixo dela).
		float assentada = smoothstep(0.56, 0.74, ruido(p * 0.05 + 9.1) * 0.7 + ruido(p * 0.5) * 0.3) * plano;
		cor = mix(cor, linear(cor_cinza_assentada.rgb) * (0.85 + 0.3 * ruido(p * 2.1)), assentada * pesos.x * 0.55);
		emissao += fissura * pesos.x * plano * pulso * acesa * (1.0 - assentada);
		// Cascalho de basalto e grão fino de perto.
		float seixo = pontinho(p, 0.45, 0.24, 0.08, sorteio);
		cor = mix(cor, cor * (sorteio < 0.7 ? 0.55 : 1.22), seixo * pesos.x * perto);
		cor *= 1.0 + (ruido(p * 7.0) - 0.5) * 0.14 * pesos.x * perto;
	}

	// Marés: areia morena e molhada junto do mar; conchas redondas, marcas de onda e manchas de areia mais clara e
	// mais escura no seco.
	float molhado = (1.0 - smoothstep(nivel_mar - 0.1, nivel_mar + 0.8, pos_mundo.y)) * pesos.y;
	cor = mix(cor, cor * vec3(0.74, 0.66, 0.55), molhado);
	if (pesos.y > 0.01) {
		float seco = 1.0 - molhado;
		cor *= 1.0 + (ruido(p * 0.03 + 1.7) - 0.5) * 0.22 * pesos.y;
		float marca = sin(p.x * 2.3 + p.y * 0.7 + ruido(p * 0.2) * 6.0);
		cor *= 1.0 + marca * 0.05 * pesos.y * plano * perto;
		float concha = pontinho(p, 0.8, 0.09, 0.055, sorteio) * pesos.y * seco * perto;
		cor = mix(cor, linear(sorteio < 0.6 ? cor_concha_a.rgb : cor_concha_b.rgb), concha);
	}

	// Rocha: lajes no plano e estratos claros/escuros nas paredes das bancadas.
	if (pesos.z > 0.01) {
		vec2 laje = abs(fract(p / vec2(3.2, 2.4) + vec2(0.5 * step(0.5, fract(p.y / 4.8)), 0.0)) - 0.5);
		float junta = smoothstep(0.465, 0.495, max(laje.x, laje.y));
		float estrato = smoothstep(0.78, 0.9, fract(pos_mundo.y / 1.35 + ruido(p * 0.04) * 0.4));
		cor = mix(cor, cor * 0.8, junta * pesos.z * (1.0 - ingreme) * 0.8);
		cor = mix(cor, cor * 0.7, estrato * pesos.z * ingreme);
		cor *= 1.0 + (ruido(p * 0.3) - 0.5) * 0.12 * pesos.z;
		// Cascalho claro e escuro e a poeira de cristal da Colmeia, que cintila de perto.
		float seixo = pontinho(p, 0.6, 0.2, 0.085, sorteio);
		cor = mix(cor, cor * (sorteio < 0.55 ? 0.7 : 1.18), seixo * pesos.z * plano * perto);
		float cristal = pontinho(p + 0.37, 1.2, 0.14, 0.045, sorteio) * pesos.z * plano * perto;
		cor = mix(cor, linear(cor_cristal.rgb), cristal);
		brilho_extra += linear(cor_cristal.rgb) * cristal * (0.6 + 0.6 * sin(TIME * 2.4 + sorteio * 40.0));
	}

	// Dunas: ondulações finas da areia (perpendiculares ao vento), crista clara, encosta de sotavento (oeste, contra
	// o vento) mais escura e fria, e manchas grandes de areia avermelhada e de areia pálida para quebrar o laranja.
	if (pesos.w > 0.01) {
		float onda = sin(p.x * 1.9 + ruido(p * 0.07) * 7.0 + p.y * 0.25);
		cor *= 1.0 + onda * 0.07 * pesos.w * (1.0 - ingreme);
		float crista = smoothstep(0.82, 0.99, normal_mundo.y);
		cor = mix(cor, cor * vec3(1.1, 1.08, 1.04), crista * pesos.w * 0.45);
		float sotavento = clamp(-normal_mundo.x * 4.0, 0.0, 1.0);
		cor = mix(cor, cor * vec3(0.66, 0.6, 0.7), sotavento * pesos.w);
		float mancha = ruido(p * 0.018) * 0.7 + ruido(p * 0.05) * 0.3;
		cor = mix(cor, cor * vec3(1.02, 0.82, 0.7), smoothstep(0.58, 0.78, mancha) * pesos.w * 0.75);
		cor = mix(cor, cor * vec3(1.0, 1.0, 1.06) * 1.08, smoothstep(0.4, 0.22, mancha) * pesos.w * 0.6);
		// De longe (segunda passada da G5): faixas largas de vento, claras e escuras, e a cor pela altura (vale
		// avermelhado e mais escuro, crista pálida), para a areia não ser uma cor só até o horizonte.
		float faixa = smoothstep(-0.5, 0.5, sin(p.x * 0.26 + p.y * 0.08 + ruido(p * 0.02) * 7.0));
		vec3 tom_faixa = mix(vec3(0.8, 0.7, 0.64), vec3(1.1, 1.08, 1.04), faixa);
		cor = mix(cor, cor * tom_faixa, pesos.w * (1.0 - ingreme * 0.5));
		float alto_d = smoothstep(-0.8, 3.5, pos_mundo.y);
		vec3 por_altura = mix(cor * vec3(0.96, 0.78, 0.66), cor * vec3(1.08, 1.06, 1.03), alto_d);
		cor = mix(cor, por_altura, pesos.w * 0.85);
		// Manchas de vidro fundido: chão vidrado azul-esverdeado com as rachaduras do resfriamento e brilhos.
		float vidro = smoothstep(0.76, 0.82, ruido(p * 0.03 + 20.0)) * plano * pesos.w;
		if (vidro > 0.01) {
			float racha = 1.0 - smoothstep(0.02, 0.07, borda_voronoi(p * 0.7));
			vec3 vidrado = mix(linear(vec3(0.5, 0.78, 0.78)), linear(vec3(0.2, 0.36, 0.4)), racha);
			cor = mix(cor, vidrado, vidro * 0.8);
			brilho_extra += linear(vec3(0.6, 0.95, 1.0)) * vidro * pontinho(p, 0.9, 0.3, 0.05, sorteio) * perto
					* (0.5 + 0.5 * sin(TIME * 3.0 + sorteio * 30.0));
		}
		// De perto: ondulação fina por cima da grossa e seixos escuros raros.
		float onda2 = sin(p.x * 5.6 + p.y * 0.6 + ruido(p * 0.3) * 4.0);
		cor *= 1.0 + onda2 * 0.025 * pesos.w * (1.0 - ingreme) * perto;
		float seixo = pontinho(p, 1.0, 0.08, 0.06, sorteio);
		cor = mix(cor, cor * (sorteio < 0.6 ? 0.45 : 0.7), seixo * pesos.w * perto);
	}

	ALBEDO = cor;
	EMISSION = cor_brasa.rgb * emissao * forca_brasa + brilho_extra;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}

void light() {
	float sombra = LIGHT_IS_DIRECTIONAL ? smoothstep(0.35, 0.55, ATTENUATION) : 1.0;
	float queda = LIGHT_IS_DIRECTIONAL ? 1.0 : ATTENUATION;
	float ndl = dot(NORMAL, LIGHT);
	float iluminado = smoothstep(limiar - suavidade, limiar + suavidade, ndl) * sombra;
	vec3 tom = mix(cor_sombra.rgb, vec3(1.0), iluminado);
	DIFFUSE_LIGHT += tom * LIGHT_COLOR * queda / PI;
}
