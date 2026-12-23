shader_type canvas_item;
// Foto do lugar no painel do "Para onde?" (ColorRect): cobre a área sem distorcer e some para a esquerda e para baixo, no
// escuro da coluna. `apagada` tira a cor e a luz (região travada).

uniform sampler2D foto : source_color, filter_linear_mipmap, repeat_disable;
uniform float proporcao = 1.0;
uniform float apagada : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec2 t = vec2(textureSize(foto, 0));
	float relacao = proporcao / (t.x / t.y);
	vec2 corte = relacao < 1.0 ? vec2(relacao, 1.0) : vec2(1.0, 1.0 / relacao);
	vec3 c = texture(foto, (UV - 0.5) * corte + 0.5).rgb;
	c = mix(c, vec3(dot(c, vec3(0.299, 0.587, 0.114))) * vec3(0.32, 0.36, 0.5), apagada);
	float some = smoothstep(0.0, 0.3, UV.x) * (1.0 - smoothstep(0.5, 1.0, UV.y));
	COLOR = vec4(c, COLOR.a * some);
}
