shader_type canvas_item;
// Texto do logo (LogoJogo): degradê dourado de cima para baixo, com uma faixa de brilho no meio; o contorno (cor
// escura) passa sem degradê. A cor do texto no Label precisa ser branca e a do contorno, escura.

uniform vec4 topo : source_color = vec4(1.0, 0.95, 0.72, 1.0);
uniform vec4 meio : source_color = vec4(1.0, 0.8, 0.36, 1.0);
uniform vec4 base : source_color = vec4(0.72, 0.42, 0.12, 1.0);
uniform float altura = 100.0;

varying float y;

void vertex() {
	y = VERTEX.y;
}

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	float e_texto = step(0.5, COLOR.r);
	float t = clamp(y / altura, 0.0, 1.0);
	vec3 ouro = t < 0.5 ? mix(topo.rgb, meio.rgb, t * 2.0) : mix(meio.rgb, base.rgb, (t - 0.5) * 2.0);
	// Brilho fino logo acima do meio (lê como metal polido).
	ouro += vec3(0.18) * smoothstep(0.06, 0.0, abs(t - 0.42));
	vec3 cor = mix(COLOR.rgb, ouro, e_texto);
	COLOR = vec4(cor, tex.a * COLOR.a);
}
