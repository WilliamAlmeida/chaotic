// Chão do mundo de Teralume (TerrenoTeralume). Mesma luz em 2 tons do cenario_toon.gdshader; a cor base vem da
// cor de vértice (já misturada entre as regiões) e o detalhe de cada região é desenhado aqui, pesado pelos pesos
// das regiões que a malha grava em UV (cinzas, marés) e UV2 (rocha, dunas); o Bosque é o resto.
//   Bosque: manchas de grama.          Cinzas: rachaduras acesas no basalto.
//   Marés: areia molhada perto do mar. Rocha: lajes e estratos claros.  Dunas: ondulações da areia.
// Encostas íngremes ficam facetadas (cara de pedra talhada); o chão plano fica liso.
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

	// Bosque: manchas de grama clara e escura.
	float mancha = ruido(p * 0.16) * 0.65 + ruido(p * 0.9) * 0.35;
	cor *= mix(1.0, 0.82 + 0.36 * mancha, w_bosque);

	// Cinzas: rachaduras acesas no basalto, mais vivas no plano (nas encostas viram fissuras escuras).
	if (pesos.x > 0.01) {
		vec2 q = p * 0.2 + vec2(ruido(p * 0.11), ruido(p * 0.11 + 5.0)) * 1.4;
		float fissura = 1.0 - smoothstep(0.02, 0.06, borda_voronoi(q));
		float pulso = 0.75 + 0.25 * sin(TIME * 1.3 + ruido(p * 0.05) * 6.28);
		float plano = 1.0 - ingreme;
		// Só algumas manchas do chão têm as rachaduras acesas (o resto fica com fissuras escuras).
		float acesa = smoothstep(0.58, 0.68, ruido(p * 0.035 + 3.1));
		cor = mix(cor, cor * 0.7, fissura * pesos.x);
		emissao += fissura * pesos.x * plano * pulso * acesa;
	}

	// Marés: areia escura e molhada junto do mar; pontinhos de concha no seco.
	float molhado = (1.0 - smoothstep(nivel_mar - 0.1, nivel_mar + 0.8, pos_mundo.y)) * pesos.y;
	cor = mix(cor, cor * vec3(0.62, 0.64, 0.68), molhado);
	float concha = step(0.985, hash(floor(p * 3.0))) * pesos.y * (1.0 - molhado);
	cor = mix(cor, vec3(0.95, 0.85, 0.8), concha * 0.6);

	// Rocha: lajes no plano e estratos claros/escuros nas paredes das bancadas.
	if (pesos.z > 0.01) {
		vec2 laje = abs(fract(p / vec2(3.2, 2.4) + vec2(0.5 * step(0.5, fract(p.y / 4.8)), 0.0)) - 0.5);
		float junta = smoothstep(0.465, 0.495, max(laje.x, laje.y));
		float estrato = smoothstep(0.78, 0.9, fract(pos_mundo.y / 1.35 + ruido(p * 0.04) * 0.4));
		cor = mix(cor, cor * 0.8, junta * pesos.z * (1.0 - ingreme) * 0.8);
		cor = mix(cor, cor * 0.7, estrato * pesos.z * ingreme);
		cor *= 1.0 + (ruido(p * 0.3) - 0.5) * 0.12 * pesos.z;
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
	}

	ALBEDO = cor;
	EMISSION = cor_brasa.rgb * emissao * forca_brasa;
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
