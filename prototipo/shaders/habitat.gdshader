shader_type canvas_item;
// Fundo do Bestiário: o habitat 3D da espécie em foco, nítido no meio (onde ela está) e escuro e desfocado dos dois
// lados, onde ficam a grade e os dados. Espécie desconhecida: quase sem cor.

uniform sampler2D habitat : source_color, filter_linear, repeat_disable;
uniform float visivel : hint_range(0.0, 1.0) = 1.0;
uniform float desconhecida : hint_range(0.0, 1.0) = 0.0;
// Cor da luz sobre a cena (branco = como ela é).
uniform vec4 tinta : source_color = vec4(1.0);
uniform vec4 fundo : source_color = vec4(0.035, 0.05, 0.085, 1.0);
// Fração da largura em que cada lado escuro termina.
uniform float fim_esquerda = 0.5;
uniform float inicio_direita = 0.7;

void fragment() {
	float esquerda = 1.0 - smoothstep(fim_esquerda - 0.1, fim_esquerda + 0.03, UV.x);
	float direita = smoothstep(inicio_direita - 0.03, inicio_direita + 0.07, UV.x);
	float lado = max(esquerda, direita);
	vec3 c = texture(habitat, UV).rgb;
	if (lado > 0.01) {
		vec3 soma = c;
		for (int i = 0; i < 12; i++) {
			float a = float(i) * 2.39996;
			vec2 d = vec2(cos(a), sin(a)) * sqrt(float(i + 1) / 12.0) * 0.012 * lado;
			soma += texture(habitat, clamp(UV + d * vec2(0.5625, 1.0), 0.0, 1.0)).rgb;
		}
		c = soma / 13.0;
	}
	// Desconhecida: névoa azulada clara atrás do vulto (que é preto puro), para ele recortar até nos lugares escuros.
	float vulto = 1.0 - smoothstep(0.0, 0.03, max(c.r, max(c.g, c.b)));
	vec3 cinza = vec3(dot(c, vec3(0.299, 0.587, 0.114))) * vec3(0.55, 0.65, 0.85);
	float nevoa = exp(-length((UV - vec2(0.605, 0.47)) * vec2(1.7778, 1.0)) * 2.6);
	cinza += vec3(0.24, 0.34, 0.52) * nevoa * (1.0 - vulto);
	c = mix(c, cinza, desconhecida);
	c *= tinta.rgb;
	float borda = smoothstep(0.75, 1.05, UV.y) * 0.45 + smoothstep(0.12, -0.05, UV.y) * 0.3;
	c = mix(c, fundo.rgb, clamp(max(lado * 0.86, borda), 0.0, 1.0));
	COLOR = vec4(mix(fundo.rgb, c, visivel), COLOR.a);
}
