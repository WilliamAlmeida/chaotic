class_name FaixaOponente
extends PanelContainer
## Faixa do oponente no topo da Pré-luta (cena faixa_oponente.tscn): o retrato do rival (MiniaturaRival; plano de
## finalização v1, G1) e o nome dele, a criatura (retrato já gerado, sem 3D) com os ícones dos elementos, o formato da
## luta e o Cenário dele no sorteio ("O seu ou Caldeira Rubra": o do jogador já aparece no cartão Cenário; pedido de
## 2026-12-20). A faixa tem a largura do conteúdo, encostada à direita. O equipamento dele segue oculto.

var _monstro: MonstroDados


func _ready() -> void:
	%Moldura.draw.connect(_desenhar_moldura)
	add_theme_stylebox_override(&"panel", EstiloPasta.painel(Color(0.16, 0.07, 0.06, 0.88), Color(Tema.OURO, 0.7), 2, 14, 16, 8))


## `monstro` é a espécie da carta do NPC; `candidatos` são [Local do jogador, Local do oponente];
## `rounds_para_vencer` vem dos AjustesCombate (2 = melhor de 3).
func mostrar(npc: NpcDados, monstro: MonstroDados, candidatos: Array[LocalDados], rounds_para_vencer: int) -> void:
	_monstro = monstro
	%Nome.text = npc.nome if npc != null and npc.nome != "" else "Oponente"
	(%Rival as MiniaturaRival).definir(npc, MiniaturaRival.Estado.DISPONIVEL)
	%Imagem.texture = RetratoDuelista.criatura(monstro)
	if monstro != null:
		%NomeMonstro.text = monstro.nome
		%Elementos.definir(monstro.elementos)
	else:
		%NomeMonstro.text = "Criatura desconhecida"
		%Elementos.definir([])
	%Formato.text = "Melhor de %d" % (rounds_para_vencer * 2 - 1)
	var seu := candidatos[0].nome if candidatos.size() > 0 and candidatos[0] != null else "?"
	var dele := candidatos[1].nome if candidatos.size() > 1 and candidatos[1] != null else "?"
	if seu == dele:
		%Candidatos.text = "%s, o mesmo dos dois" % dele
	else:
		%Candidatos.text = "O seu ou %s" % dele
	%Moldura.queue_redraw()


## Retrato do rival (testes).
func retrato() -> MiniaturaRival:
	return %Rival as MiniaturaRival


## Texto do sorteio do Cenário ("O seu ou <Cenário dele>"; testes e capturas).
func candidatos_texto() -> String:
	return %Candidatos.text


func _desenhar_moldura() -> void:
	var ci: Control = %Moldura
	var r := Rect2(Vector2.ZERO, ci.size)
	var cor := Tema.MEDIO
	var escura := Tema.CARVAO
	if _monstro != null and _monstro.faccao != null:
		cor = _monstro.faccao.cor
		escura = _monstro.faccao.cor_escura
	ci.draw_style_box(Tema.caixa(escura, Tema.OURO, 2, 10), r)
	Tema.gradiente(ci, r.grow(-3), Color(cor.darkened(0.2), 0.9), Color(escura.darkened(0.3), 0.95))
