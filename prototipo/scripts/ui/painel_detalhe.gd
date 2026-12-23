class_name PainelDetalhe
extends PanelContainer
## Painel de detalhe da Tela da pasta (cena painel_detalhe.tscn): o texto completo da carta em foco ou sob o
## mouse (poder, monstro, equipamento ou Local), em letra legível. Sem carta em foco, mostra o resumo do time.
## Não repete a arte da carta, que já está na tela: só ícone, nome e texto.
## O corpo nunca corta texto: a letra encolhe até caber (TAMANHOS) e, se nem assim couber, o corpo rola, com o
## indicador ao lado.

const COR_ROTULO := "#ffe3a0"
const COR_DECK := "#4fd27a"
const COR_SUAVE := "#a9b4c4"
const COR_ALERTA := "#ffb454"
## Tamanhos de letra do corpo, do preferido ao menor aceito.
const TAMANHOS: Array[int] = [22, 21, 20, 19, 18]

## O que o painel mostra agora: &"poder", &"monstro", &"equipamento", &"local" ou &"resumo".
var assunto: StringName = &""

var _recurso: Resource
var _ajuste_pendente := false


func _ready() -> void:
	add_theme_stylebox_override(&"panel", EstiloPasta.painel(EstiloPasta.FUNDO_PAINEL, Color(Tema.OURO, 0.5), 2, 14, 18, 14))
	%Icone.draw.connect(_desenhar_icone)
	%Corpo.resized.connect(_pedir_ajuste)


func _process(delta: float) -> void:
	# No controle, o analógico direito rola o corpo quando o texto não cabe (melhorias P4).
	RolagemAnalogico.rolar(%Corpo, delta)


## Tamanho de letra em uso no corpo (encolhe quando o texto não cabe).
func tamanho_corpo() -> int:
	return %Corpo.get_theme_font_size(&"normal_font_size")


## O texto inteiro do corpo cabe no painel, sem rolar.
func corpo_cabe() -> bool:
	var corpo: RichTextLabel = %Corpo
	return corpo.get_content_height() <= int(ceil(corpo.size.y))


## Título mostrado (para testes e capturas).
func titulo() -> String:
	return %Nome.text


## Texto do corpo, sem as marcas de BBCode (para testes).
func corpo() -> String:
	return %Corpo.get_parsed_text()


## Poder: tipo, custo, dano, bônus, recarga, o efeito inteiro e onde ele está.
func mostrar_poder(p: PoderDados, no_deck: bool, elementos: Array, recarga: float, cantico: bool) -> void:
	# Onde a ficha está (deck ou disponíveis) já se vê na tela (playtest de 2026-12-19): o rótulo fica só o tipo.
	_cabecalho(&"poder", p, "HABILIDADE", p.nome)
	var linhas := PackedStringArray()
	linhas.append(_linha("Tipo", "%s. %s" % [str(PoderDados.ARQUETIPOS.get(p.arquetipo, "")), PainelDetalhe.como_funciona(p)]))
	linhas.append(_linha("Custo", "%d %s do orçamento" % [p.custo, "ponto" if p.custo == 1 else "pontos"]))
	var total := FichaDeck.dano_total(p, elementos)
	var dano := str(int(p.dano_base))
	if total != int(p.dano_base):
		dano = "%d  (%d + %d de bônus)" % [total, int(p.dano_base), total - int(p.dano_base)]
	if Pasta.sem_bonus_de_elemento(p, elementos):
		# O dano real vem da mesma conta do combate (LeituraCarta/Combate.elemental): só o dano base.
		dano = "%d  [color=%s](sem bônus de elemento)[/color]" % [LeituraCarta.dano_total(p, elementos), COR_ALERTA]
	linhas.append(_linha("Dano", dano))
	for el: String in p.bonus_elemento:
		if elementos.has(el):
			linhas.append(_linha("Bônus", "+%d com %s  [color=%s](aceso)[/color]" % [p.bonus_elemento[el],
				EstiloPasta.bb_elemento(el), COR_DECK]))
		else:
			linhas.append(_linha("Bônus", "+%d com %s  [color=%s](apagado: o time não tem o elemento)[/color]" % [
				p.bonus_elemento[el], EstiloPasta.bb_elemento(el), COR_SUAVE]))
	linhas.append(_linha("Recarga", "%s s  [color=%s](a Mente reduz)[/color]" % [EstiloPasta.decimal(recarga), COR_SUAVE]))
	linhas.append(_linha("Efeito", FichaDeck.texto_efeito(p, cantico)))
	if p.origem != &"rede":
		var especie := Dados.monstro(p.origem)
		linhas.append(_linha("Origem", "aprendido ao escanear %s" % (especie.nome if especie != null else "uma criatura")))
	_corpo(linhas)


## Carta de monstro: os números da carta escaneada, a passiva e as assinaturas por extenso.
func mostrar_monstro(m: MonstroDados, scan: ScanDados, equipamento: EquipamentoDados = null, elementos: Array = []) -> void:
	_cabecalho(&"monstro", m, "CRIATURA", m.nome)
	var linhas := PackedStringArray()
	if m.faccao != null:
		linhas.append(_linha("Facção", m.faccao.nome))
	# Elementos, Energia, atributos e o estado da carta (Normal, Auge, Ferida) já estão no painel do monstro: aqui
	# fica só o que lá não cabe por extenso (playtest de 2026-12-19).
	if equipamento != null and not equipamento.bonus_atributos.is_empty():
		var partes := PackedStringArray()
		for chave: String in equipamento.bonus_atributos:
			partes.append("%+d %s" % [equipamento.bonus_atributos[chave], str(Regras.ATRIBUTOS.get(chave, chave))])
		linhas.append(_linha("Equipamento", "%s [color=%s](já somado nas barras)[/color]" % [", ".join(partes), COR_SUAVE]))
	if m.passiva_descricao != "":
		linhas.append(_linha(m.passiva_nome if m.passiva_nome != "" else "Passiva", m.passiva_descricao))
	for p: PoderDados in m.poderes_assinatura.slice(0, 2):
		linhas.append(_linha("Habilidade inata", "%s. %s, dano %d. %s" % [p.nome,
			str(PoderDados.ARQUETIPOS.get(p.arquetipo, "")), FichaDeck.dano_total(p, elementos),
			FichaDeck.texto_efeito(p, false)]))
	_corpo(linhas)


## Equipamento: bônus, elemento e a descrição.
func mostrar_equipamento(e: EquipamentoDados) -> void:
	_cabecalho(&"equipamento", e, "EQUIPAMENTO", e.nome)
	var linhas := PackedStringArray()
	var bonus := PackedStringArray()
	for chave: String in e.bonus_atributos:
		bonus.append("%+d %s" % [e.bonus_atributos[chave], str(Regras.ATRIBUTOS.get(chave, chave))])
	if not bonus.is_empty():
		linhas.append(_linha("Bônus", ", ".join(bonus)))
	if e.elemento != "":
		linhas.append(_linha("Elemento", "%s (acende os bônus de %s das habilidades)" % [EstiloPasta.bb_elemento(e.elemento),
			EstiloPasta.bb_elemento(e.elemento)]))
	linhas.append(e.descricao)
	_corpo(linhas)


## Local: iniciativa, bônus de elemento, perigos da arena e a descrição. `legenda` fecha o texto (Pré-luta).
func mostrar_local(loc: LocalDados, legenda: String) -> void:
	_cabecalho(&"local", loc, "LOCAL", loc.nome)
	# Playtest de 2026-12-19: a descrição abre (o que é o lugar) e as regras vêm em linhas curtas embaixo.
	var linhas := PackedStringArray()
	if loc.descricao != "":
		linhas.append("[color=%s]%s[/color]" % [COR_SUAVE, loc.descricao])
	linhas.append(_linha("Começa", "quem tiver mais %s" % str(Regras.ATRIBUTOS.get(loc.iniciativa, loc.iniciativa))))
	var mods := PackedStringArray()
	for el: String in loc.modificadores:
		mods.append("+%d de dano em %s" % [loc.modificadores[el], EstiloPasta.bb_elemento(el)])
	linhas.append(_linha("Bônus", ", ".join(mods) if not mods.is_empty() else "nenhum (neutro)"))
	var perigos := PainelDetalhe.perigos_do_local(loc)
	if not perigos.is_empty():
		linhas.append(_linha("Perigos", ", ".join(perigos)))
	var surpresas := PainelDetalhe.surpresas_do_local(loc)
	if not surpresas.is_empty():
		linhas.append(_linha("Surpresa", ", ".join(surpresas)))
	var mudancas := PainelDetalhe.mudancas_do_local(loc)
	if not mudancas.is_empty():
		linhas.append(_linha("Rodadas", ", ".join(mudancas)))
	if legenda != "":
		linhas.append("[color=%s]%s[/color]" % [COR_SUAVE, legenda])
	_corpo(linhas)


## Sem carta em foco: o resumo do time (linhas de ResumoTime).
func mostrar_resumo(linhas: PackedStringArray) -> void:
	_cabecalho(&"resumo", null, "SEM CARTA EM FOCO", "Resumo do time")
	_corpo(linhas)


## Como o tipo do poder age na arena, em uma frase.
static func como_funciona(p: PoderDados) -> String:
	match p.arquetipo:
		"projetil":
			return "Dispara em linha reta na direção do alvo."
		"area":
			if p.area_lancada():
				return "Cai sobre o alvo, à distância, depois do aviso no chão."
			return "Explode em volta da sua criatura."
		"investida":
			return "Avança em linha reta e acerta quem estiver no caminho."
		"salto":
			return "Salta e atinge a área onde cai."
	return "Golpe corpo a corpo."


## Perigos da arena de um Local, em palavras de jogador.
static func perigos_do_local(loc: LocalDados) -> PackedStringArray:
	var nomes := {"lava": "lava", "agua": "água", "mato": "capim alto (esconde)", "nevoa": "névoa (esconde)"}
	var perigos := PackedStringArray()
	for p: Dictionary in loc.resumo_arena().get("perigos", []):
		var nome := str(nomes.get(str(p["tipo"]), str(p["tipo"])))
		if not perigos.has(nome):
			perigos.append(nome)
	if loc.vento:
		perigos.append("vento")
	return perigos


## Armadilhas que a arena pode ter e como usar, em palavras de jogador.
static func surpresas_do_local(loc: LocalDados) -> PackedStringArray:
	var como := {"cogumelo_mola": "cogumelo vermelho (pise para pular alto)",
		"geiser": "gêiser (acerte-o com projétil ou golpe de área)",
		"pilar_instavel": "pilar rachado (derrube-o a golpes em cima do adversário)",
		"redemoinho": "redemoinho (acerte a cova de areia e ele puxa quem estiver perto)",
		"jato_agua": "jato de água (pise na bacia de conchas e ele ergue você)",
		"torre_choque": "torre amarela (acerte-a e ela dá choque em volta e nas poças)"}
	var surpresas := PackedStringArray()
	if loc.arrumacao != null:
		for peca: PecaArrumacao in loc.arrumacao.armadilhas:
			surpresas.append(str(como.get(peca.forma, peca.forma)))
	return surpresas


## Como a arena muda na 2ª e na 3ª rodada, em palavras de jogador.
static func mudancas_do_local(loc: LocalDados) -> PackedStringArray:
	var mudancas := PackedStringArray()
	if loc.arrumacao != null:
		for i: int in loc.arrumacao.rodadas.size():
			mudancas.append("%dª: %s" % [i + 2, loc.arrumacao.rodadas[i].titulo.trim_suffix("!").to_lower()])
	return mudancas


func _cabecalho(novo_assunto: StringName, recurso: Resource, rotulo: String, nome: String) -> void:
	assunto = novo_assunto
	_recurso = recurso
	%Rotulo.text = rotulo
	%Nome.text = nome
	%Icone.queue_redraw()


func _corpo(linhas: PackedStringArray) -> void:
	%Corpo.text = "\n".join(linhas)
	%Corpo.scroll_to_line(0)
	_pedir_ajuste()


func _pedir_ajuste() -> void:
	if _ajuste_pendente or not is_inside_tree():
		return
	_ajuste_pendente = true
	_ajustar_corpo.call_deferred()


## Escolhe o maior tamanho de letra com que o texto cabe no corpo; se nenhum couber, fica o menor e o corpo rola.
func _ajustar_corpo() -> void:
	_ajuste_pendente = false
	var corpo: RichTextLabel = %Corpo
	if corpo.size.y <= 0.0:
		return
	for tamanho in TAMANHOS:
		if corpo.get_theme_font_size(&"normal_font_size") != tamanho:
			corpo.add_theme_font_size_override(&"normal_font_size", tamanho)
			corpo.add_theme_font_size_override(&"bold_font_size", tamanho)
		if corpo_cabe():
			break


func _linha(rotulo: String, valor: String) -> String:
	return "[color=%s][b]%s:[/b][/color] %s" % [COR_ROTULO, rotulo, valor]


func _desenhar_icone() -> void:
	var ci: Control = %Icone
	var c := ci.size / 2.0
	var r := minf(ci.size.x, ci.size.y) / 2.0 - 3.0
	var poder := _recurso as PoderDados
	var monstro := _recurso as MonstroDados
	var equipamento := _recurso as EquipamentoDados
	if poder != null:
		var el := poder.elemento_principal()
		var cor: Color = Regras.ELEMENTOS[el]["cor"] if el != "" else Tema.MOLDURA_NEUTRA[1]
		var clara: Color = Regras.ELEMENTOS[el]["clara"] if el != "" else Tema.MOLDURA_NEUTRA[2]
		Icones.chip(ci, c, r, cor)
		Icones.arquetipo(ci, poder.arquetipo, c, r * 0.52, clara)
	elif monstro != null and monstro.faccao != null:
		Icones.emblema(ci, monstro.faccao, c, r)
	elif equipamento != null:
		Icones.chip(ci, c, r, Tema.MOLDURA_EQUIPAMENTO[1])
		Icones.marca(ci, equipamento.modelo, c, r * 0.6, Tema.MOLDURA_EQUIPAMENTO[2])
	elif _recurso is LocalDados:
		Icones.chip(ci, c, r, Tema.OURO)
		Icones.castelo(ci, c, r * 0.58, Tema.OURO_CLARO)
	else:
		Icones.chip(ci, c, r, Tema.OURO)
		Icones.sol(ci, c, r * 0.62, Tema.OURO_CLARO)
