// Chão da Grota Velha (frente H4; scripts/mundo/ambiente/chao_grota.gd). Na pele (COLOR.a = 0): lajes rachadas
// (células de Worley pela posição no mundo), terra úmida e escura perto da parede (COLOR.r), manchas de musgo,
// cascalho, e a borda recortada por ruído onde a máscara (COLOR.g) cai, para a pele sumir no capim sem linha reta.
// Nas peças (COLOR.a = 1, os seixos): a cor de vértice, facetada. Luz em 2 tons como o cenario_toon.
// Alvo: GL Compatibility (desktop e mobile). Custo: sem textura; 9 células de Worley e 3 ruídos por fragmento.
shader_type spatial;
render_mode cull_back, depth_draw_opaque;

group_uniforms cor;
uniform vec4 cor_laje : source_color = vec4(0.37, 0.36, 0.34, 1.0);
uniform vec4 cor_terra : source_color = vec4(0.27, 0.23, 0.19, 1.0);
uniform vec4 cor_umida : source_color = vec4(0.15, 0.15, 0.17, 1.0);
uniform vec4 cor_musgo : source_color = vec4(0.22, 0.38, 0.17, 1.0);
uniform vec4 cor_rachadura : source_color = vec4(0.11, 0.09, 0.1, 1.0);
uniform vec4 cor_sombra : source_color = vec4(0.5, 0.47, 0.66, 1.0);

group_uniforms desenho;
// Células (lajes) por metro e largura da rachadura entre elas (na unidade das células).
uniform float escala_laje = 1.5;
uniform float largura_rachadura : hint_range(0.0, 0.3) = 0.05;
// Escala (por metro) das manchas de musgo e quanto do chão elas cobrem (maior = menos musgo).
uniform float escala_musgo = 0.33;
uniform float limiar_musgo : hint_range(0.0, 1.0) = 0.52;

group_uniforms luz;
uniform float limiar : hint_range(-1.0, 1.0) = 0.05;
uniform float suavidade : hint_range(0.0, 0.3) = 0.03;

const float GAMA = 2.2;

varying vec3 cor_linear;
varying float peca;
varying float perto;
varying float mascara;
varying vec3 pos_mundo;

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

vec2 hash22(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * vec3(0.1031, 0.103, 0.0973));
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.xx + p3.yz) * p3.zy);
}

float ruido(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash12(i), hash12(i + vec2(1.0, 0.0)), u.x),
			mix(hash12(i + vec2(0.0, 1.0)), hash12(i + vec2(1.0, 1.0)), u.x), u.y);
}

// Worley: (distância à célula mais perto, à segunda, sorteio da célula mais perto).
vec3 worley(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	float d1 = 8.0;
	float d2 = 8.0;
	float id = 0.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 g = vec2(float(x), float(y));
			vec2 o = hash22(i + g);
			float d = length(g + o - f);
			float menor = step(d, d1);
			d2 = mix(min(d2, d), d1, menor);
			id = mix(id, hash12(i + g + 17.0), menor);
			d1 = min(d1, d);
		}
	}
	return vec3(d1, d2, id);
}

void vertex() {
	peca = step(0.5, COLOR.a);
	cor_linear = pow(COLOR.rgb, vec3(GAMA));
	perto = COLOR.r;
	mascara = COLOR.g;
	pos_mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	// Borda recortada da pele (as peças nunca somem).
	float corte = (ruido(pos_mundo.xz * 1.7) * 0.75 + ruido(pos_mundo.xz * 5.0) * 0.25) * 0.85 + 0.08;
	if (peca < 0.5 && mascara < corte) {
		discard;
	}
	// Células tortas (o ruído entorta o plano antes do Worley): lajes e torrões, não calçada.
	vec2 torto = pos_mundo.xz + (vec2(ruido(pos_mundo.xz * 0.6), ruido(pos_mundo.xz * 0.6 + 9.0)) - 0.5) * 1.1;
	vec3 cel = worley(torto * escala_laje);
	float n = ruido(pos_mundo.xz * escala_musgo);
	float fino = ruido(pos_mundo.xz * 4.5);
	vec3 base = mix(cor_terra.rgb, cor_laje.rgb, smoothstep(0.25, 0.75, cel.z)) * (0.86 + 0.26 * cel.z);
	base = mix(base, cor_umida.rgb, perto * 0.6);
	float musgo = smoothstep(limiar_musgo, limiar_musgo + 0.12, n + (1.0 - perto) * 0.1 + (fino - 0.5) * 0.12);
	base = mix(base, cor_musgo.rgb * (0.8 + 0.35 * fino), musgo * 0.9);
	float rachadura = 1.0 - smoothstep(0.0, largura_rachadura, cel.y - cel.x);
	base = mix(base, cor_rachadura.rgb, rachadura * (0.6 - musgo * 0.4));
	// Cascalho: pontinhos claros.
	base *= 0.97 + 0.1 * step(0.88, hash12(floor(pos_mundo.xz * 14.0)));
	vec3 normal_face = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
	normal_face = dot(normal_face, VIEW) < 0.0 ? -normal_face : normal_face;
	NORMAL = normalize(mix(NORMAL, normal_face, peca));
	ALBEDO = mix(base, cor_linear, peca);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}

void light() {
	float sombra = LIGHT_IS_DIRECTIONAL ? smoothstep(0.35, 0.55, ATTENUATION) : 1.0;
	float queda = LIGHT_IS_DIRECTIONAL ? 1.0 : ATTENUATION;
	float iluminado = smoothstep(limiar - suavidade, limiar + suavidade, dot(NORMAL, LIGHT)) * sombra;
	DIFFUSE_LIGHT += mix(cor_sombra.rgb, vec3(1.0), iluminado) * LIGHT_COLOR * queda / PI;
}
