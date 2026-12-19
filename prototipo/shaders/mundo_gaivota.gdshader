// Gaivotas da Costa das Marés (frente G5): cada instância do MultiMesh voa em círculo em volta da própria posição,
// batendo as asas, sobe e desce devagar e inclina para dentro da curva. Tudo no vértice (sem script por quadro).
// INSTANCE_CUSTOM: x = raio do círculo (m), y = velocidade angular (rad/s; negativa = sentido contrário),
// z = fase (rad), w = quanto sobe e desce (m). A cor vem da cor de vértice (sRGB).
// Alvo: GL Compatibility. Sem luz (a névoa da cena ainda vale), sem sombra.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

// Batidas de asa (rad/s) e quanto a ponta da asa sobe e desce (m por m de envergadura).
uniform float bater = 7.5;
uniform float amplitude_asa = 0.5;
// Inclinação (rad) para dentro da curva.
uniform float inclinar = 0.35;

const float GAMA = 2.2;

varying vec3 cor_linear;

void vertex() {
	vec4 c = INSTANCE_CUSTOM;
	float ang = c.z + TIME * c.y;
	float asa = abs(VERTEX.x);
	// Bate as asas, com uma pausa planando de vez em quando.
	float plana = smoothstep(-0.2, 0.6, sin(TIME * 0.6 + c.z * 2.0));
	VERTEX.y += sin(TIME * bater + c.z * 3.0) * asa * amplitude_asa * smoothstep(0.05, 0.3, asa) * plana;
	float lado = c.y >= 0.0 ? 1.0 : -1.0;
	float rumo = c.y >= 0.0 ? PI - ang : -ang;
	float rolo = -inclinar * lado;
	mat3 giro_z = mat3(vec3(cos(rolo), sin(rolo), 0.0), vec3(-sin(rolo), cos(rolo), 0.0), vec3(0.0, 0.0, 1.0));
	mat3 giro_y = mat3(vec3(cos(rumo), 0.0, -sin(rumo)), vec3(0.0, 1.0, 0.0), vec3(sin(rumo), 0.0, cos(rumo)));
	VERTEX = giro_y * (giro_z * VERTEX) + vec3(cos(ang) * c.x, sin(TIME * 0.45 + c.z) * c.w, sin(ang) * c.x);
	cor_linear = pow(COLOR.rgb, vec3(GAMA));
}

void fragment() {
	ALBEDO = cor_linear;
}
