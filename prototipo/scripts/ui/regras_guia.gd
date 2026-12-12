class_name RegrasGuia
extends RefCounted
## Regras puras do Guia de objetivos (playtest do Marco A, 2026-11-21: "falta um objetivo guiado passo a passo").
## Um objetivo por vez, decidido só pelo estado recebido (sem autoload): o GuiaObjetivos monta o estado e mostra.

const IR_SAIDA: StringName = &"ir_saida"
const ENCONTRAR: StringName = &"encontrar"
const MARCAR: StringName = &"marcar"
const PROVOCAR: StringName = &"provocar"
const ACOMPANHAR: StringName = &"acompanhar"
const VOLTAR_NO: StringName = &"voltar_no"
const ABRIR_PASTA: StringName = &"abrir_pasta"
const DESAFIAR: StringName = &"desafiar"
const LIVRE: StringName = &"livre"

const SALAO: StringName = &"salao"
const REGIAO: StringName = &"regiao"

## Nome mostrado de cada ação, por dispositivo (Entrada.TECLADO_MOUSE / Entrada.CONTROLE).
const TECLAS := {
	&"teclado_mouse": {
		&"mirar": "botão direito", &"escanear": "o esquerdo", &"provocar": "F", &"interagir": "E",
		&"correr": "Shift",
	},
	&"controle": {
		&"mirar": "LT", &"escanear": "RT", &"provocar": "Y", &"interagir": "X", &"correr": "L3",
	},
}


## Objetivo atual. Chaves do estado: cena (SALAO/REGIAO), cartas (int), pasta_vista_cartas (int: quantas cartas o
## jogador tinha na última vez que abriu a Pasta), oponente_vencido (bool), marcada (bool), marcando (bool),
## criatura_perto (bool), provocou (bool: jogou pedra desde que marcou), registrados (int) e total (int).
static func objetivo(e: Dictionary) -> StringName:
	var cartas: int = int(e.get("cartas", 0))
	var carta_por_ver: bool = cartas > int(e.get("pasta_vista_cartas", 0))
	if StringName(e.get("cena", REGIAO)) == SALAO:
		if cartas <= 0:
			return IR_SAIDA
		if carta_por_ver:
			return ABRIR_PASTA
		if not bool(e.get("oponente_vencido", false)):
			return DESAFIAR
		return LIVRE
	if bool(e.get("marcada", false)):
		if int(e.get("registrados", 0)) <= 0 and not bool(e.get("provocou", false)):
			return PROVOCAR
		return ACOMPANHAR
	if bool(e.get("marcando", false)):
		return MARCAR
	if carta_por_ver:
		return VOLTAR_NO
	if bool(e.get("criatura_perto", false)):
		return MARCAR
	return ENCONTRAR


## Nome da tecla/botão da ação no dispositivo (cai no teclado se o dispositivo for desconhecido).
static func tecla(acao: StringName, dispositivo: StringName) -> String:
	var mapa: Dictionary = TECLAS.get(dispositivo, TECLAS[&"teclado_mouse"])
	return String(mapa.get(acao, ""))


## Texto grande do objetivo.
static func texto(obj: StringName, dispositivo: StringName, e: Dictionary) -> String:
	match obj:
		IR_SAIDA:
			return "Vá até a Saída"
		ENCONTRAR:
			return "Encontre uma criatura"
		MARCAR:
			return "Mire (%s) e segure %s para MARCAR" % [tecla(&"mirar", dispositivo),
					tecla(&"escanear", dispositivo)]
		PROVOCAR:
			return "Jogue a pedra (%s) para provocar" % tecla(&"provocar", dispositivo)
		ACOMPANHAR:
			return "Mantenha na tela: habilidades %d/%d" % [int(e.get("registrados", 0)), int(e.get("total", 2))]
		VOLTAR_NO:
			return "Volte ao Portal azul"
		ABRIR_PASTA:
			return "Abra o Acervo"
		DESAFIAR:
			return "Desafie o %s" % String(e.get("oponente", "Novato"))
		LIVRE:
			return "Escaneie mais criaturas"
	return ""


## Linha de apoio, menor, embaixo do objetivo.
static func dica(obj: StringName, dispositivo: StringName, _e: Dictionary) -> String:
	var interagir: String = tecla(&"interagir", dispositivo)
	var provocar: String = tecla(&"provocar", dispositivo)
	match obj:
		IR_SAIDA:
			return "Siga os passos de luz até o portal e aperte %s: ele leva à Região." % interagir
		ENCONTRAR:
			return "Explore a Região. %s liga e desliga a corrida." % tecla(&"correr", dispositivo)
		MARCAR:
			return "O visor [ ] fica verde quando a criatura está enquadrada. Encha a barra."
		PROVOCAR:
			return "Segure %s para ver o arco e solte: nela ou bem perto. A pedra não fere." % provocar
		ACOMPANHAR:
			return "Não precisa mirar. Jogue outra pedra (%s) para ela usar a próxima habilidade." % provocar
		VOLTAR_NO:
			return "Siga os passos de luz até o portal e aperte %s. Ou escaneie a outra criatura: as habilidades dela viram cartas do seu deck." % interagir
		ABRIR_PASTA:
			return "Carta nova! Siga os passos de luz até o Acervo e aperte %s para montar o deck." % interagir
		DESAFIAR:
			return "Siga os passos de luz até a estação Desafiar e aperte %s." % interagir
		LIVRE:
			return "Saia pela Saída: habilidades de outras espécies viram cartas do seu deck."
	return ""
