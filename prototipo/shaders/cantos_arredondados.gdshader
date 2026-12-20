shader_type canvas_item;
// Recorta o item em um retângulo de cantos arredondados (imagem dentro de uma moldura com raio): a parte fora do
// canto fica transparente, com 1 px de suavização. `tamanho` é o tamanho do item em px (o script atualiza).

uniform vec2 tamanho = vec2(100.0, 100.0);
uniform float raio = 8.0;

varying vec2 local;

void vertex() {
	local = VERTEX;
}

void fragment() {
	vec2 meio = tamanho * 0.5;
	vec2 q = abs(local - meio) - (meio - vec2(raio));
	float d = length(max(q, vec2(0.0))) + min(max(q.x, q.y), 0.0) - raio;
	COLOR = texture(TEXTURE, UV) * COLOR;
	COLOR.a *= clamp(0.5 - d, 0.0, 1.0);
}
