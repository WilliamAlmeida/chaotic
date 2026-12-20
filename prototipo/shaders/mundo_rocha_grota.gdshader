// Rocha da Grota Velha (frente H4; scripts/mundo/ambiente/rocha_grota.gd). Cel shading por cor de vértice como o
// cenario_toon (2 tons, sombra colorida, facetado pela derivada; UV.x = emissão dos cristais e fungos), mais:
// - linhas finas na base de cada estrato, pela altura no mundo (a mesma conta de RochaGrota._faixa);
// - musgo nas faces viradas para cima (beiradas dos estratos, crista, entulho), menos no que brilha;
// - um pontilhado que apaga a rocha bem perto da lente: o beiral e as saliências não têm colisão, então a câmera em
//   3ª pessoa pode entrar neles; assim ela nunca fica tapada.
// O contorno é o mundo_contorno_grota como next_pass (o contorno.gdshader com o mesmo apagar perto da lente).
// Alvo: GL Compatibility (desktop e mobile). Custo: sem textura; 2 derivadas e 1 ruído de valor por fragmento.
shader_type spatial;
render_mode cull_back, depth_draw_opaque;

group_uniforms cor;
// Tom multiplicado pela luz no lado da sombra (sombra colorida, nunca preta).
uniform vec4 cor_sombra : source_color = vec4(0.5, 0.47, 0.66, 1.0);
// Brilho das partes emissivas (UV.x = 1).
uniform float forca_emissao : hint_range(0.0, 8.0) = 2.4;
uniform vec4 cor_musgo : source_color = vec4(0.3, 0.47, 0.22, 1.0);
// Componente Y da normal da face (no mundo) a partir da qual nasce musgo.
uniform float limiar_musgo : hint_range(0.0, 1.0) = 0.68;

group_uniforms estratos;
// Altura (m) de cada estrato: tem de ser a mesma de AparenciaGrota.altura_estrato.
uniform float altura_estrato = 0.95;
// Espessura da linha na base de cada estrato (fração do estrato) e quanto ela escurece.
uniform float espessura_linha : hint_range(0.0, 0.3) = 0.07;
uniform float escuro_linha : hint_range(0.0, 1.0) = 0.3;

group_uniforms luz;
uniform float limiar : hint_range(-1.0, 1.0) = 0.05;
uniform float suavidade : hint_range(0.0, 0.3) = 0.03;
uniform float intensidade_rim : hint_range(0.0, 2.0) = 0.18;
uniform float largura_rim : hint_range(0.0, 1.0) = 0.74;

group_uniforms camera;
// Distância (m) da lente abaixo da qual a rocha some toda e acima da qual aparece toda (entre as duas, pontilhado).
uniform float apagar_ini = 0.6;
uniform float apagar_fim = 1.7;

// Expoente da conversão sRGB -> linear da cor de vértice (gravada em sRGB de 8 bits).
const float GAMA = 2.2;

varying vec3 cor_linear;
varying float emissao_vertice;
varying vec3 pos_mundo;

// Ruído de valor 2D (0..1), sem textura.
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

// Limiar do pontilhado por pixel (interleaved gradient noise, 0..1).
float pontilhado(vec2 pixel) {
	return fract(52.9829189 * fract(dot(pixel, vec2(0.06711056, 0.00583715))));
}

void vertex() {
	cor_linear = pow(COLOR.rgb, vec3(GAMA));
	emissao_vertice = UV.x;
	pos_mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	// Apagar perto da lente.
	float mostra = clamp((length(VERTEX) - apagar_ini) / (apagar_fim - apagar_ini), 0.0, 1.0);
	if (mostra < pontilhado(FRAGCOORD.xy)) {
		discard;
	}
	vec3 normal_face = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
	normal_face = dot(normal_face, VIEW) < 0.0 ? -normal_face : normal_face;
	NORMAL = normal_face;
	vec3 normal_mundo = (INV_VIEW_MATRIX * vec4(normal_face, 0.0)).xyz;
	float brilha = step(0.01, emissao_vertice);
	// Estratos: a camada mergulha de leve (mesma ondulação de RochaGrota._faixa).
	float faixa = (pos_mundo.y + 0.55 * sin(pos_mundo.x * 0.3) + 0.35 * sin(pos_mundo.z * 0.23)) / altura_estrato;
	float n = ruido(pos_mundo.xz * 1.3 + vec2(pos_mundo.y * 0.7));
	// A linha falha em trechos (não vira anel contínuo) e varia de espessura.
	float trecho = smoothstep(0.3, 0.55, ruido(pos_mundo.xz * 0.9 + vec2(floor(faixa) * 3.1)));
	float linha = (1.0 - smoothstep(0.0, espessura_linha * (0.6 + n), fract(faixa))) * trecho;
	vec3 albedo = cor_linear * (1.0 - linha * escuro_linha * (1.0 - brilha));
	float musgo = smoothstep(limiar_musgo, limiar_musgo + 0.15, normal_mundo.y + (n - 0.5) * 0.35) * (1.0 - brilha);
	albedo = mix(albedo, cor_musgo.rgb * (0.8 + 0.4 * n), musgo);
	ALBEDO = albedo;
	EMISSION = cor_linear * emissao_vertice * forca_emissao;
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

	float rim = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	rim = smoothstep(largura_rim - 0.03, largura_rim + 0.03, rim) * iluminado;
	DIFFUSE_LIGHT += rim * intensidade_rim * LIGHT_COLOR * queda / PI;
}
