shader_type canvas_item;
// Criatura saindo do holograma do scanner (Carta nova): uma linha de luz sobe e, por onde passa, o holograma ciano
// vira a criatura de verdade. Acima da linha, só o fantasma com as linhas de varredura.

uniform float revelar : hint_range(0.0, 1.0) = 1.0;
uniform vec4 ciano : source_color = vec4(0.25, 0.85, 1.0, 1.0);

void fragment() {
	vec4 t = texture(TEXTURE, UV);
	// A linha vai de baixo (1) até acima do topo (-0.1).
	float linha = mix(1.05, -0.12, revelar);
	float acima = smoothstep(linha + 0.004, linha - 0.004, UV.y);
	float varredura = 0.55 + 0.45 * sin(UV.y * 420.0 - TIME * 9.0);
	float luz = dot(t.rgb, vec3(0.3, 0.59, 0.11));
	vec3 fantasma = ciano.rgb * (0.35 + luz);
	float perto = exp(-abs(UV.y - linha) * 38.0);
	// Um resto de ciano logo abaixo da linha, que some conforme ela se afasta.
	float quente = exp(-max(UV.y - linha, 0.0) * 9.0) * (1.0 - smoothstep(0.92, 1.0, revelar));
	vec3 real = mix(t.rgb, t.rgb * 0.6 + ciano.rgb * 0.55, quente * 0.7);
	vec3 cor = mix(real, fantasma, acima) + ciano.rgb * perto * 0.9;
	float a = t.a * mix(1.0, 0.42 * varredura, acima);
	COLOR = vec4(cor, a * COLOR.a);
}
