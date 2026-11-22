class_name PainelDetalhe
extends Control
## Painel de detalhe da Tela da pasta (cena painel_detalhe.tscn): a carta em foco ou sob o mouse, grande,
## com o texto inteiro em letra legível (poder, monstro, equipamento ou Local).

const COR_ROTULO := "#ffe3a0"


func _ready() -> void:
	%Carta.interativa = false
	%Carta.mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	draw_style_box(Tema.caixa(Color(Tema.CARVAO, 0.85), Color(Tema.OURO, 0.45), 2, 12), Rect2(Vector2.ZERO, size))


## Título mostrado (para testes e capturas).
func titulo() -> String:
	return %Nome.text


## Poder do deck: custo, dano, bônus, recarga, efeito e em qual bloco está.
func mostrar_poder(p: PoderDados, no_deck: bool, elementos: Array, recarga: float, cantico: bool) -> void:
	%Carta.elementos_dono = elementos
	%Carta.definir("ataque", p)
	%Nome.text = p.nome
	var linhas := PackedStringArray()
	linhas.append(_linha("Tipo", "%s  ·  custo %d" % [PoderDados.ARQUETIPOS.get(p.arquetipo, ""), p.custo]))
	linhas.append(_linha("Dano", str(int(p.dano_base))))
	for el: String in p.bonus_elemento:
		var aceso := elementos.has(el)
		linhas.append(_linha("Bônus", "+%d se o monstro for de %s%s" % [p.bonus_elemento[el],
			str(Regras.ELEMENTOS[el]["nome"]), " (ativo)" if aceso else ""]))
	linhas.append(_linha("Recarga", ("%.1f s (a Mente reduz)" % recarga).replace(".", ",")))
	linhas.append(_linha("Efeito", LinhaPoder.texto_efeito(p, cantico)))
	var estado := "[color=#4fd27a]No deck.[/color] Aperte A ou clique para tirar." if no_deck \
		else "Disponível. Aperte A ou clique para pôr no deck."
	linhas.append(estado)
	%Corpo.text = "\n".join(linhas)


## Carta de monstro com os atributos da carta escaneada.
func mostrar_monstro(m: MonstroDados, scan: ScanDados) -> void:
	%Carta.definir("monstro", m)
	%Nome.text = m.nome
	var linhas := PackedStringArray()
	if m.faccao != null:
		linhas.append(_linha("Facção", m.faccao.nome))
	linhas.append(_linha("Energia", str(m.energia)))
	if scan != null:
		linhas.append(_linha("Atributos", "Agi %d  ·  For %d  ·  Men %d  ·  Âni %d" % [
			scan.agilidade, scan.forca, scan.mente, scan.animo]))
	var nomes := PackedStringArray()
	for el: String in m.elementos:
		nomes.append(str(Regras.ELEMENTOS[el]["nome"]))
	if not nomes.is_empty():
		linhas.append(_linha("Elementos", ", ".join(nomes)))
	if m.passiva_nome != "":
		linhas.append(_linha(m.passiva_nome, m.passiva_descricao))
	linhas.append("Aperte A ou clique na carta para trocar de monstro.")
	%Corpo.text = "\n".join(linhas)


func mostrar_equipamento(e: EquipamentoDados) -> void:
	%Carta.definir("equipamento", e)
	%Nome.text = e.nome
	var linhas := PackedStringArray()
	var bonus := PackedStringArray()
	for chave: String in e.bonus_atributos:
		bonus.append("+%d %s" % [e.bonus_atributos[chave], str(Regras.ATRIBUTOS.get(chave, chave))])
	if not bonus.is_empty():
		linhas.append(_linha("Bônus", ", ".join(bonus)))
	if e.elemento != "":
		linhas.append(_linha("Elemento", str(Regras.ELEMENTOS[e.elemento]["nome"])))
	linhas.append(e.descricao)
	linhas.append("O oponente só vê o equipamento no início da luta.")
	%Corpo.text = "\n".join(linhas)


func mostrar_local(loc: LocalDados, legenda: String) -> void:
	%Carta.definir("local", loc)
	%Nome.text = loc.nome
	var linhas := PackedStringArray()
	linhas.append(_linha("Iniciativa", str(Regras.ATRIBUTOS.get(loc.iniciativa, loc.iniciativa))))
	var mods := PackedStringArray()
	for el: String in loc.modificadores:
		mods.append("+%d %s" % [loc.modificadores[el], str(Regras.ELEMENTOS[el]["nome"])])
	if not mods.is_empty():
		linhas.append(_linha("Bônus", ", ".join(mods)))
	linhas.append(loc.descricao)
	if legenda != "":
		linhas.append(legenda)
	%Corpo.text = "\n".join(linhas)


func _linha(rotulo: String, valor: String) -> String:
	return "[color=%s][b]%s:[/b][/color] %s" % [COR_ROTULO, rotulo, valor]
