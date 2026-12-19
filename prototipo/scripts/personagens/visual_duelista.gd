class_name VisualDuelista
extends Resource
## Aparência de um rival da Rede (plano de finalização v1, G1): o roteiro é o campo `aparencia` do NpcDados. O
## ConstrutorDuelista lê este recurso e monta a figura 3D (humanoide de blocos no estilo do Explorador). Um arquivo por
## rival em res://dados/npcs/visuais/<id do NPC>.tres, ligado pelo id (VisualDuelista.do_npc).

const PASTA := "res://dados/npcs/visuais/"

@export_group("Corpo")
## Escala da figura inteira (1 = altura do Explorador).
@export_range(0.8, 1.2) var altura := 1.0
## Largura de ombros e tronco (1 = Explorador).
@export_range(0.8, 1.3) var largura := 1.0
@export var pele := Color(0.9, 0.66, 0.5)
@export var cor_olhos := Color(0.12, 0.1, 0.16)
## Sobrancelhas e olhos: "alegre" (arqueadas), "bravo" (para baixo no meio), "calmo" (olhos semicerrados), "neutro".
@export_enum("neutro", "alegre", "bravo", "calmo") var expressao := "neutro"

@export_group("Cabelo e cabeça")
@export_enum("espetado", "curto", "preso_baixo", "rabo_alto", "coberto") var cabelo := "curto"
@export var cor_cabelo := Color(0.27, 0.17, 0.16)
@export var barba := false
## O que vai na cabeça: boné virado, faixa na testa, capuz, chapéu de aba larga ou tiara.
@export_enum("nenhuma", "bone", "faixa", "capuz", "chapeu", "tiara") var cobertura := "nenhuma"
@export var cor_cobertura := Color(0.5, 0.5, 0.5)
## Lenço cobrindo nariz e boca (a cor é a da cobertura).
@export var lenco_rosto := false
## Óculos de proteção na testa.
@export var oculos := false

@export_group("Roupa")
## Peça de cima: jaqueta com capuz nas costas, túnica com faixa ou peitoral de armadura.
@export_enum("jaqueta", "tunica", "armadura") var tronco := "jaqueta"
@export var cor_roupa := Color(0.5, 0.52, 0.56)
## Barra, punhos, zíper, faixa da cintura.
@export var cor_roupa_detalhe := Color(0.3, 0.32, 0.36)
@export var cor_calca := Color(0.2, 0.22, 0.32)
@export var cor_botas := Color(0.3, 0.19, 0.15)
## Cor das mãos (luva); igual à pele = sem luva.
@export var cor_maos := Color(0.9, 0.66, 0.5)
## Casaco que desce até os joelhos (aba presa ao quadril).
@export var casaco_longo := false
## Por cima: manto curto nos ombros, capa até a cintura ou capa até os tornozelos.
@export_enum("nenhum", "ombros", "capa", "capa_longa") var manto := "nenhum"
@export var cor_manto := Color(0.6, 0.2, 0.15)
## Botas que acendem (vidro fosco): 0 = couro comum.
@export_range(0.0, 1.0) var brilho_botas := 0.0

@export_group("Acessórios")
## Braçadeiras grossas de pedra polida nos antebraços.
@export var bracadeiras_pedra := false
## Braçadeira no braço direito com N marcas douradas (0 = sem).
@export_range(0, 8) var marcas_bracadeira := 0
## Fios de cobre costurados na capa e na roupa (acendem de leve).
@export var fios_cobre := false
## Ombreira de metal no ombro esquerdo.
@export var ombreira := false
## Objeto na mão direita, sempre em pé: cajado com cristal na ponta.
@export_enum("nenhum", "cajado") var objeto := "nenhum"
## Cor de destaque (lenço, faixas, cristal). Com `usar_cor_faccao`, vem da facção da criatura do rival.
@export var cor_destaque := Color(0.96, 0.38, 0.26)
@export var usar_cor_faccao := true

@export_group("Gestos")
## Espera (parado): cada rival tem a sua.
@export_enum("animado", "bracos_cruzados", "inquieta", "apoiado", "maos_atras", "mao_na_cintura")
var espera := "animado"
## Gesto ao ser escolhido (FiguraDuelista.gesto_escolhido).
@export_enum("punho_ao_alto", "soco_na_palma", "saudacao", "bastao_ao_chao", "reverencia", "apontar")
var gesto := "punho_ao_alto"
## Segundos entre um gesto pequeno de espera e o próximo.
@export_range(2.0, 12.0) var intervalo_tique := 5.0


## Visual do rival pelo id do NPC (null se não existe o arquivo).
static func do_id(id: String) -> VisualDuelista:
	var caminho := PASTA + id + ".tres"
	if not ResourceLoader.exists(caminho):
		return null
	return load(caminho) as VisualDuelista


## Visual do rival (null se não existe).
static func do_npc(npc: NpcDados) -> VisualDuelista:
	return do_id(npc.id) if npc != null else null


## Cor de destaque de um rival: a da facção da criatura dele quando `usar_cor_faccao`, senão `cor_destaque`.
static func cor_do_npc(npc: NpcDados, visual: VisualDuelista) -> Color:
	var cor := visual.cor_destaque if visual != null else Color(0.96, 0.38, 0.26)
	if visual != null and not visual.usar_cor_faccao:
		return cor
	if npc != null and npc.monstro != null:
		var especie := Dados.monstro(npc.monstro.especie_id)
		if especie != null and especie.faccao != null:
			return especie.faccao.cor
	return cor
