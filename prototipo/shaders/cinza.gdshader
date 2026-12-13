shader_type canvas_item;
// Tons de cinza para o que está indisponível no HUD (cartas em recarga): 0 = cor normal, 1 = cinza.
uniform float quanto : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec4 c = COLOR;
	float l = dot(c.rgb, vec3(0.299, 0.587, 0.114));
	COLOR = vec4(mix(c.rgb, vec3(l) * 0.85, quanto), c.a);
}
