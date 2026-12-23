class_name PlanoDados
extends Resource
## Um plano de uma cena de câmera (design/conteudo/historia-e-cenas.md). Tudo é relativo a um alvo, em pares
## início/fim (x, y): o mesmo plano serve a qualquer região ou rival. Um só movimento cobre sobrevoo (alvo → alvo_fim),
## aproximação (distância), volta (ângulo) e dupla (alvo &"dupla").

## Alvo: &"marco", &"jogador", &"rival", &"lume" ou &"dupla" (meio entre o jogador e o rival); no Salão, também
## &"portao_<nome>", &"guardiao_<id>", &"visita_<id>" (no Observatório), &"ilha" (no projetor da Arena), &"briga" (meio entre a Duelista e a Andarilha) e &"luneta";
## pela luneta (CenaLuneta), &"ilha_1" a &"ilha_5"; na abertura, &"tablet" e &"relogio".
@export var alvo: StringName = &"jogador"
## Alvo no fim do plano; &"" = o mesmo.
@export var alvo_fim: StringName = &""
## Duração mínima (s); com voz, o plano espera ela acabar.
@export_range(0.2, 30.0) var duracao := 3.0
## Ângulo em volta do alvo (graus): 0 = de frente para ele, 180 = às costas.
@export var angulo := Vector2(0, 0)
## Distância no plano (m) do alvo à lente.
@export var distancia := Vector2(4, 4)
## Altura (m) da lente e do ponto olhado, acima da base do alvo.
@export var altura := Vector2(1.6, 1.6)
@export var olhar := Vector2(1.4, 1.4)
## Desvio lateral do ponto olhado (m, para a direita da imagem): tira o alvo do centro.
@export var lateral := Vector2.ZERO
@export var fov := Vector2(50, 50)
## Fração final do plano (0 a 1) em que a lente se funde com a câmera do jogo; 0 = não devolve.
@export_range(0.0, 1.0) var devolver := 0.0
@export var fala: FalaCenaDados
## Expressão do Lume durante o plano.
@export var expressao_lume: FiguraLume.Expressao = FiguraLume.Expressao.NEUTRO
## true = o plano não acaba sozinho nem com A: espera quem escuta o diretor chamar `avancar` (o jogador está agindo).
@export var esperar := false
## Aviso para quem escuta o DiretorCena quando o plano começa (ex.: &"materializar"); &"" = nenhum.
@export var evento: StringName = &""
