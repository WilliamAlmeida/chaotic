// Marcos altos do mundo de Teralume (vulcão, farol, espigão, arco de ossada, árvore-mãe), vistos de 200 m ou mais.
// Mesma pintura do cenario_toon (cor de vértice, UV.x = emissão, UV.y = facetado) e luz em 2 tons, mas a névoa do
// ambiente é trocada por uma "atmosfera" própria e mais fraca (FOG): o marco continua com silhueta legível de longe em
// vez de sumir na cor do céu. O ClimaTeralume atualiza `cor_ar` com a cor da névoa do momento.
// Alvo: GL Compatibility. Custo: igual ao cenario_toon (2 derivadas por fragmento), poucos objetos.
shader_type spatial;

group_uniforms cor;
uniform vec4 tinta : source_color = vec4(1.0);
uniform vec4 cor_sombra : source_color = vec4(0.5, 0.47, 0.66, 1.0);
uniform float forca_emissao : hint_range(0.0, 8.0) = 2.0;

group_uniforms atmosfera;
// Cor do ar (a da névoa do momento) e quanto dela entra a `distancia_ar` metros e além.
uniform vec4 cor_ar : source_color = vec4(0.75, 0.82, 0.88, 1.0);
uniform float ar_maximo : hint_range(0.0, 1.0) = 0.22;
uniform float distancia_ar = 260.0;

group_uniforms luz;
uniform float limiar : hint_range(-1.0, 1.0) = 0.05;
uniform float suavidade : hint_range(0.0, 0.3) = 0.03;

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
	vec3 normal_face = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
	normal_face = dot(normal_face, VIEW) < 0.0 ? -normal_face : normal_face;
	NORMAL = normalize(mix(NORMAL, normal_face, step(0.5, facetado)));
	ALBEDO = cor_linear * tinta.rgb;
	EMISSION = ALBEDO * emissao_vertice * forca_emissao;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	float ar = ar_maximo * smoothstep(0.0, distancia_ar, length(VERTEX));
	// A lava e as luzes do marco atravessam o ar (só metade da atmosfera nelas).
	ar *= mix(1.0, 0.5, step(0.5, emissao_vertice));
	FOG = vec4(cor_ar.rgb, ar);
}

void light() {
	float sombra = LIGHT_IS_DIRECTIONAL ? smoothstep(0.35, 0.55, ATTENUATION) : 1.0;
	float queda = LIGHT_IS_DIRECTIONAL ? 1.0 : ATTENUATION;
	float ndl = dot(NORMAL, LIGHT);
	float iluminado = smoothstep(limiar - suavidade, limiar + suavidade, ndl) * sombra;
	vec3 tom = mix(cor_sombra.rgb, vec3(1.0), iluminado);
	DIFFUSE_LIGHT += tom * LIGHT_COLOR * queda / PI;
}
