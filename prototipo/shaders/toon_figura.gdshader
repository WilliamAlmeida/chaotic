// Alvo: GL Compatibility, passe opaco; sem textura, sem laço, sem variantes.
// Cel shading das figuras dos rivais (ConstrutorDuelista): a mesma luz em 2 tons, borda e brilho do toon.gdshader,
// mas a cor vem do vértice (cada peça da figura grava a sua), porque a figura inteira é uma malha só com esqueleto
// (1 passada + o contorno, em vez de uma por peça como o Explorador).
// A cor do vértice é gravada em sRGB e o renderizador já a entrega em linear (8 bits por canal em sRGB não esmagam os
// tons escuros). O alfa guarda 1 - brilho: peças que acendem (vidro, fios de cobre, cristal) emitem com `forca_brilho`.
shader_type spatial;

uniform vec4 cor : source_color = vec4(1.0);
uniform vec4 cor_sombra : source_color = vec4(0.52, 0.48, 0.72, 1.0);
uniform float limiar : hint_range(-1.0, 1.0) = 0.05;
uniform float suavidade : hint_range(0.0, 0.3) = 0.03;
uniform float intensidade_rim : hint_range(0.0, 2.0) = 0.45;
uniform float largura_rim : hint_range(0.0, 1.0) = 0.72;
uniform float brilho_especular : hint_range(0.0, 1.0) = 0.2;
uniform float forca_brilho : hint_range(0.0, 4.0) = 1.2;
// 0..1: pisca branco (destaque ao ser escolhido).
uniform float flash : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec3 base = cor.rgb * COLOR.rgb;
	ALBEDO = mix(base, vec3(1.0), flash);
	EMISSION = base * (1.0 - COLOR.a) * forca_brilho + vec3(flash * 0.5);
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

	vec3 meio = normalize(LIGHT + VIEW);
	float especular = step(0.985, dot(NORMAL, meio)) * iluminado * brilho_especular;
	SPECULAR_LIGHT += especular * LIGHT_COLOR * queda / PI;
}
