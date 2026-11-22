// Cel shading do cenário gerado por código (ConstrutorMalha: relevo, props, obstáculos).
// Mesma luz em 2 tons do toon.gdshader, mas a pintura vem das cores de vértice e cada vértice
// diz se a face é facetada (UV.y) e quanto emite (UV.x). O contorno continua sendo o
// contorno.gdshader como next_pass.
// Alvo: GL Compatibility (desktop e mobile). Custo: sem textura; 2 derivadas por fragmento.
shader_type spatial;

group_uniforms cor;
// Multiplica a cor de vértice (tinge o conjunto inteiro).
uniform vec4 tinta : source_color = vec4(1.0);
// Tom multiplicado pela luz no lado da sombra (sombra colorida, nunca preta).
uniform vec4 cor_sombra : source_color = vec4(0.52, 0.48, 0.72, 1.0);
// Brilho das partes marcadas como emissivas (UV.x = 1).
uniform float forca_emissao : hint_range(0.0, 8.0) = 2.0;

group_uniforms luz;
uniform float limiar : hint_range(-1.0, 1.0) = 0.05;
uniform float suavidade : hint_range(0.0, 0.3) = 0.03;
uniform float intensidade_rim : hint_range(0.0, 2.0) = 0.2;
uniform float largura_rim : hint_range(0.0, 1.0) = 0.74;

// Expoente da conversão sRGB -> linear da cor de vértice (gravada em sRGB de 8 bits).
const float GAMA = 2.2;

varying vec3 cor_linear;
varying float emissao_vertice;
varying float facetado;

void vertex() {
	cor_linear = pow(COLOR.rgb, vec3(GAMA));
	emissao_vertice = UV.x;
	facetado = UV.y;
}

void fragment() {
	// Normal da face a partir das derivadas da posição (dá o facetado sem duplicar vértices).
	vec3 normal_face = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
	normal_face = dot(normal_face, VIEW) < 0.0 ? -normal_face : normal_face;
	NORMAL = normalize(mix(NORMAL, normal_face, step(0.5, facetado)));
	ALBEDO = cor_linear * tinta.rgb;
	EMISSION = ALBEDO * emissao_vertice * forca_emissao;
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
