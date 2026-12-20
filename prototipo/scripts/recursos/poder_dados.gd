class_name PoderDados
extends Resource
## Carta de Poder (golpe). O arquétipo define como o golpe acontece na arena.

const ARQUETIPOS := {"projetil": "Projétil", "area": "Área", "investida": "Investida", "salto": "Salto", "basico": "Golpe"}

@export var nome := ""
## Pontos do orçamento do deck (20 no total).
@export_range(0, 5) var custo := 1
@export_enum("projetil", "area", "investida", "salto", "basico") var arquetipo := "projetil"
@export var dano_base := 5.0
## Dano extra por elemento, se o monstro tiver o elemento.
@export var bonus_elemento: Dictionary[String, int] = {}
## Projétil: m/s. Investida: m/s (0 usa 20). Área e Salto: não usado.
@export var velocidade := 0.0
## Projétil: raio da esfera. Área e Salto: o raio do golpe é tamanho x 2,2.
@export var tamanho := 0.0
@export var condicao: CondicaoDados
## Id da espécie dona (assinatura) ou &"rede" (carta comum).
@export var origem: StringName = &"rede"
## Carta exclusiva da espécie `origem` (poderes-assinatura.md, regra 11a): não é assinatura; é uma carta de deck que só
## a própria espécie pode levar, ganha ao escanear de novo uma criatura cujas assinaturas o jogador já tem.
@export var exclusiva := false
## Recarga base em segundos (0 = recarga padrão do deck).
@export var recarga_base := 0.0
## Efeito deixado no terreno (Marco B); null por padrão.
@export var efeito_terreno: EfeitoTerreno
@export var alcance_terreno := 0.0
@export var raio_terreno := 0.0
## Efeito de movimento (&"nenhum" por padrão; Marco B).
@export var efeito_movimento: StringName = &"nenhum"
## Clipe de animação próprio desta habilidade (ex.: &"clipe_001"), tocado pela criatura que o tiver no modelo;
## vazio (ou modelo sem o clipe) usa o clipe genérico do arquétipo. O id é só um número de registro: não muda quando
## a habilidade muda de nome, e criaturas diferentes podem ter cada uma a sua versão do mesmo clipe. A lista dos ids
## está em design/conteudo/criaturas-modelos.md ("Clipes de habilidade").
@export var clipe: StringName = &""

@export_group("Forma do golpe na luta")
## Teleguiado: quantos graus por segundo o golpe corrige o rumo para o alvo (0 = segue reto).
## Vale para projétil e investida (Combate.guiar).
@export var teleguiado := 0.0
## Distância máxima (m) em que o teleguiado enxerga o alvo (0 = sem limite).
@export var raio_teleguiado := 0.0
## Área: distância máxima (m) do lançamento; 0 = em volta do próprio lutador.
## Investida: distância percorrida (m); 0 = velocidade × Lutador.DURACAO_INVESTIDA.
@export var alcance := 0.0
## Tempo de aviso antes do golpe sair (s); 0 = padrão do arquétipo em AjustesCombate.
@export var preparo := 0.0
## Empurrão extra no acerto (mesma escala 1–10 do efeito "empurrar" das condições).
@export var empurrao := 0.0
## Atordoa o alvo por este tempo (s) ao acertar.
@export var atordoamento := 0.0

@export_group("Travessia no mundo")
## Uso de terreno da habilidade no mundo (poderes-assinatura.md, regra 5; travessia-e-bloqueios.md): &"incendiar",
## &"quebrar", &"encharcar", &"erguer", &"soprar" ou &"nenhum" (só as habilidades básicas da Rede, A8). Vale para o
## eco do explorador e para a criatura selvagem que usa a habilidade (R13d). O uso de movimento é efeito_movimento.
@export var uso_terreno: StringName = &"nenhum"

var id: String:
	get:
		return resource_path.get_file().get_basename()


## Raio de golpes de Área/Salto.
func raio() -> float:
	if tamanho > 0.0:
		return tamanho * 2.2
	return 4.5 if arquetipo == "area" else 3.5


## Velocidade da Investida (m/s).
func velocidade_investida() -> float:
	return velocidade if velocidade > 0.0 else 20.0


## Duração da Investida (s): alcance ÷ velocidade, ou duracao_padrao se o poder não define alcance.
func duracao_investida(duracao_padrao: float) -> float:
	return alcance / velocidade_investida() if alcance > 0.0 else duracao_padrao


## true se a Área cai num ponto à distância (com aviso no chão), e não em volta do lutador.
func area_lancada() -> bool:
	return arquetipo == "area" and alcance > 0.0


## Elemento principal ("" se o ataque não tiver bônus elemental).
func elemento_principal() -> String:
	for el in bonus_elemento:
		return el
	return ""


static func basico(dano: float) -> PoderDados:
	var atk := PoderDados.new()
	atk.nome = "Golpe"
	atk.arquetipo = "basico"
	atk.dano_base = dano
	return atk
