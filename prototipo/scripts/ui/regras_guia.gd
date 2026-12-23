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
## O próximo rival da escada ainda não foi encontrado na região dele (plano de finalização v1, H1).
const PROCURAR: StringName = &"procurar"
const LIVRE: StringName = &"livre"
## Uma criatura do Bosque esqueceu de novo; o próximo Guardião só luta depois (RegrasRecaida).
const RECAIDA: StringName = &"recaida"

const SALAO: StringName = &"salao"
const REGIAO: StringName = &"regiao"

## Ação do Input Map de cada nome usado nos textos (o nome da tecla vem de NomesBotoes, lido do Input Map).
const ACOES := {
	&"mirar": &"expl_mirar", &"escanear": &"expl_escanear", &"provocar": &"expl_provocar",
	&"interagir": &"expl_interagir", &"correr": &"expl_correr",
}


## Objetivo atual. Chaves do estado: cena (SALAO/REGIAO), cartas (int), pasta_vista_cartas (int: quantas cartas o
## jogador tinha na última vez que abriu a Pasta), escada_completa (bool: todos os rivais da escada vencidos),
## marcada (bool), marcando (bool), criatura_perto (bool), provocou (bool: jogou pedra desde que marcou),
## registrados (int) e total (int). Nos textos: oponente e oponente_artigo (o próximo da escada), vencidos (int),
## especies e especies_total (int, jogo livre); oponente_onde ("na Colmeia de Rocha": o próximo ainda não foi
## encontrado na região dele, H1; vazio ou ausente = já conhecido), oponente_regiao (id dela) e regiao_atual (id da
## região onde o Explorador está; vazio ou ausente fora do mundo): com eles o objetivo diz para que lado ir. recaida =
## nome da espécie que esqueceu de novo no Bosque (vazio ou ausente = nenhuma).
## No Salão, depois da carta vista, o guia aponta o próximo rival da escada até o último (plano de finalização v1,
## F1); com a escada completa, vira jogo livre (completar as espécies).
static func objetivo(e: Dictionary) -> StringName:
	var cartas: int = int(e.get("cartas", 0))
	var carta_por_ver: bool = cartas > int(e.get("pasta_vista_cartas", 0))
	if StringName(e.get("cena", REGIAO)) == SALAO:
		if cartas <= 0:
			return IR_SAIDA
		if carta_por_ver:
			return ABRIR_PASTA
		if String(e.get("recaida", "")) != "":
			return RECAIDA
		if not bool(e.get("escada_completa", false)):
			return PROCURAR if String(e.get("oponente_onde", "")) != "" else DESAFIAR
		return LIVRE
	if bool(e.get("marcada", false)):
		if int(e.get("registrados", 0)) <= 0 and not bool(e.get("provocou", false)):
			return PROVOCAR
		return ACOMPANHAR
	if bool(e.get("marcando", false)):
		return MARCAR
	if String(e.get("recaida", "")) != "":
		return RECAIDA
	if carta_por_ver:
		return VOLTAR_NO
	if bool(e.get("criatura_perto", false)):
		return MARCAR
	# Sem criatura por perto, o objetivo do Salão continua na região: procurar o próximo rival.
	if cartas > 0 and String(e.get("oponente_onde", "")) != "" and StringName(e.get("regiao_atual", &"")) != &"":
		return PROCURAR
	return ENCONTRAR


## Nome da tecla/botão da ação no dispositivo (cai no teclado se o dispositivo for desconhecido).
static func tecla(acao: StringName, dispositivo: StringName) -> String:
	return NomesBotoes.nome(ACOES.get(acao, acao), dispositivo)


## Texto grande do objetivo, com os nomes das teclas (testes e leitura): o molde formatado.
static func texto(obj: StringName, dispositivo: StringName, e: Dictionary) -> String:
	return NomesBotoes.formatar(molde_texto(obj, e), dispositivo)


## Linha de apoio, com os nomes das teclas: o molde formatado.
static func dica(obj: StringName, dispositivo: StringName, e: Dictionary) -> String:
	return NomesBotoes.formatar(molde_dica(obj, e), dispositivo)


## Ação do Input Map como tag no molde ("{expl_mirar}"): a tela mostra o GlifoBotao no lugar (TextoComGlifos).
static func tag(acao: StringName) -> String:
	return "{%s}" % ACOES.get(acao, acao)


## Molde do texto grande do objetivo ({acao} = tag do botão; auditoria de interface de 2026-12-19).
static func molde_texto(obj: StringName, e: Dictionary) -> String:
	match obj:
		IR_SAIDA:
			return "Vá até o Portal"
		ENCONTRAR:
			return "Encontre uma criatura"
		MARCAR:
			return "Mire com %s e segure %s para MARCAR" % [tag(&"mirar"), tag(&"escanear")]
		PROVOCAR:
			return "Jogue a pedra com %s para provocar" % tag(&"provocar")
		ACOMPANHAR:
			return "Mantenha na tela: habilidades %d/%d" % [int(e.get("registrados", 0)), int(e.get("total", 2))]
		VOLTAR_NO:
			return "Volte ao Portal azul"
		ABRIR_PASTA:
			return "Abra o Acervo"
		DESAFIAR:
			return "Desafie %s %s" % [String(e.get("oponente_artigo", "o")), String(e.get("oponente", "Novato"))]
		LIVRE:
			return "Jogo livre: espécies %d/%d" % [int(e.get("especies", 0)), int(e.get("especies_total", 15))]
		PROCURAR:
			return "Procure %s %s %s" % [String(e.get("oponente_artigo", "o")), String(e.get("oponente", "")),
				_onde_procurar(e)]
		RECAIDA:
			var aqui := StringName(e.get("regiao_atual", &""))
			if aqui == RegrasOrientacao.CENTRO:
				return "Encontre o %s perdido" % String(e["recaida"])
			return "Volte ao Bosque" if aqui == &"" else "Volte ao Bosque, %s" % RegrasOrientacao.lado(aqui, RegrasOrientacao.CENTRO)
	return ""


## Molde da linha de apoio, menor, embaixo do objetivo.
static func molde_dica(obj: StringName, e: Dictionary) -> String:
	var interagir := tag(&"interagir")
	var provocar := tag(&"provocar")
	match obj:
		IR_SAIDA:
			return "Siga as setas de luz até o portal e aperte %s para ir à Região." % interagir
		ENCONTRAR:
			return "Explore a Região. %s liga e desliga a corrida." % tag(&"correr")
		MARCAR:
			return "O visor [ ] fica verde quando a criatura está enquadrada. Encha a barra."
		PROVOCAR:
			return "Segure %s para ver o arco e solte: nela ou bem perto. A pedra não fere." % provocar
		ACOMPANHAR:
			return "Não precisa mirar. Jogue outra pedra com %s para ela usar a próxima habilidade." % provocar
		VOLTAR_NO:
			return "Siga as setas de luz até o portal e aperte %s. Ou escaneie a outra criatura: as habilidades dela viram cartas do seu deck." % interagir
		ABRIR_PASTA:
			return "Carta nova! Siga as setas de luz até o Acervo e aperte %s para montar o deck." % interagir
		DESAFIAR:
			if int(e.get("vencidos", 0)) <= 0:
				return "Siga as setas de luz até a Arena de Desafios e fale com o guardião (%s)." % interagir
			return "Fale com o guardião na Arena (%s). Perdeu? Criaturas novas na Região reforçam o deck." % interagir
		LIVRE:
			return "Título conquistado! Revanches na Arena; o Portal leva às espécies que faltam."
		PROCURAR:
			var pronome := "ela" if String(e.get("oponente_artigo", "o")) == "a" else "ele"
			if StringName(e.get("regiao_atual", &"")) != &"":
				return _dica_procurar(e, pronome)
			var lugar := RegrasOrientacao.onde_fica(StringName(e.get("oponente_regiao", &"")))
			return "Vá até o Portal e converse com %s lá%s; só depois %s aceita o desafio." % [pronome,
				"" if lugar == "" else ", " + lugar, pronome]
		RECAIDA:
			if StringName(e.get("regiao_atual", &"")) == RegrasOrientacao.CENTRO:
				return "Ele está sem cor e não percebe você. Leia de novo para ele lembrar. A bússola mostra onde."
			return "Uma criatura que você leu esqueceu de novo. O Vigia só luta depois que ela lembrar."
	return ""


## Onde procurar o rival, a partir de onde o Explorador está: "no Mar de Dunas, a Leste"; "por aqui" na região dele.
static func _onde_procurar(e: Dictionary) -> String:
	var onde := String(e.get("oponente_onde", ""))
	var aqui := StringName(e.get("regiao_atual", &""))
	var la := StringName(e.get("oponente_regiao", &""))
	if aqui == &"" or la == &"":
		return onde
	if aqui == la:
		return "por aqui"
	if RegrasOrientacao.passa_pelo_bosque(aqui, la):
		return "%s, pelo Bosque" % onde
	return "%s, %s" % [onde, RegrasOrientacao.lado(aqui, la)]


static func _dica_procurar(e: Dictionary, pronome: String) -> String:
	var aqui := StringName(e.get("regiao_atual", &""))
	var la := StringName(e.get("oponente_regiao", &""))
	if aqui == la:
		return "Um estandarte marca o acampamento. Chegue perto e converse com %s." % pronome
	if RegrasOrientacao.passa_pelo_bosque(aqui, la):
		return "O Bosque fica %s daqui. De lá, siga %s." % [RegrasOrientacao.lado(aqui, la),
			RegrasOrientacao.lado(RegrasOrientacao.CENTRO, la)]
	return "Siga a bússola no alto da tela e converse com %s lá." % pronome
