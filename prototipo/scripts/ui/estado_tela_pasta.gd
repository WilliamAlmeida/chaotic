class_name EstadoTelaPasta
extends RefCounted
## Estado da Tela da pasta e da Pré-luta (tela-da-pasta.md, versão mínima do Marco A): a montagem em edição,
## a coleção, o modo e o oponente. Sem nós (testável); as regras vêm da Pasta. Não grava no Jogo: a tela
## devolve a montagem e o Salão a entrega ao Jogo (ADR-0002).

enum Modo { ESTACAO, PRE_LUTA }
## Por que um poder não pode entrar no deck agora. A tela impede passar do máximo de cartas e do orçamento (pedido
## de 2026-12-20): o deck só fica acima desses limites se as regras mudarem depois (rebalanceamento).
enum Bloqueio { NENHUM, INATA, EXCLUSIVA, DECK_CHEIO, ORCAMENTO }

const DICA_VALIDA := "DICA: criaturas lutam, equipamentos as fortalecem e Cenários mudam o campo. Sugerir monta o deck."
## Dica da Pré-luta com a montagem pronta.
const DICA_PRONTA := "Tudo pronto: aperte LUTAR para entrar na Rede."
## Aviso de que a Pré-luta montou o deck sozinha na abertura.
const AVISO_SUGERIDO := "Deck incompleto: aplicamos o Sugerir. "
## Linhas do aviso (a caixa reserva esse tanto; AvisoMontagem.LINHAS_TEXTO). Cada motivo ocupa uma linha.
const LINHAS_AVISO := 3
## Quantos nomes de habilidade fora do deck a dica mostra antes de "e mais N".
const NOMES_FORA_DO_DECK := 2

## Estação Pasta do Salão (sem Lutar) ou Pré-luta (com Lutar, oponente e candidatos a Local).
var modo: Modo = Modo.ESTACAO
## Coleção do jogador (só leitura).
var colecao: Colecao
var cat: CatalogoPasta
## Cópia em edição; o Salão a grava no Jogo ao fechar ou ao lutar.
var montagem: Montagem
## Oponente (só na Pré-luta).
var npc: NpcDados
## A abertura da Pré-luta aplicou o Sugerir porque o deck salvo estava vazio ou inválido.
var sugerido_automaticamente := false
## Posição (em opcoes_monstro()) da carta escolhida pelas setas; -1 = procurar pelo conteúdo.
var _indice_escolhido := -1


func _init(p_colecao: Colecao, p_cat: CatalogoPasta, p_montagem: Montagem = null, p_modo: Modo = Modo.ESTACAO,
		p_npc: NpcDados = null) -> void:
	colecao = p_colecao
	cat = p_cat
	if p_montagem != null:
		montagem = p_montagem.duplicate_deep() as Montagem
	else:
		montagem = Montagem.new()
	modo = p_modo
	npc = p_npc
	_preencher_vazios()
	if modo == Modo.PRE_LUTA:
		preparar_para_lutar()


## Desafiar só abre a Pré-luta com ao menos uma carta de monstro (fluxo AC 18, A6).
static func pode_desafiar(p_colecao: Colecao) -> bool:
	return not p_colecao.scans.is_empty()


## Soma dos quatro atributos (ordem "da mais forte para a mais fraca", tela-da-pasta regra 6, PROPOSTA).
static func forca_total(s: ScanDados) -> int:
	return s.agilidade + s.forca + s.mente + s.animo


## O jogador ainda não tem nenhuma carta de monstro.
func sem_monstro() -> bool:
	return colecao.scans.is_empty()


## Cartas de monstro da coleção, da mais forte para a mais fraca (desempate por espécie e data).
func opcoes_monstro() -> Array[ScanDados]:
	# Ordem total e estável: sem data de scan nas cartas (data_scan fica 0), dois empates trocavam de lugar entre
	# uma chamada e outra e as setas pulavam ou travavam (playtest 2026-12-12). O último desempate é a posição na
	# coleção.
	var ordem: Array[int] = []
	for i in colecao.scans.size():
		ordem.append(i)
	ordem.sort_custom(func(ia: int, ib: int) -> bool:
		var a: ScanDados = colecao.scans[ia]
		var b: ScanDados = colecao.scans[ib]
		var fa := forca_total(a)
		var fb := forca_total(b)
		if fa != fb:
			return fa > fb
		if a.especie_id != b.especie_id:
			return String(a.especie_id) < String(b.especie_id)
		if a.data_scan != b.data_scan:
			return a.data_scan > b.data_scan
		return ia < ib)
	var lista: Array[ScanDados] = []
	for i in ordem:
		lista.append(colecao.scans[i])
	return lista


## A carta da coleção usada pela montagem (null se não há ou se foi descartada: estado Incompleta, A6).
func carta_monstro() -> ScanDados:
	for s in colecao.scans:
		if Pasta.mesma_carta(s, montagem.scan):
			return s
	return null


## Índice da carta atual em opcoes_monstro() (-1 se nenhuma).
func indice_monstro() -> int:
	var lista := opcoes_monstro()
	# Cartas iguais (mesma espécie, estado e números) não se distinguem pelo conteúdo: vale a posição escolhida.
	if _indice_escolhido >= 0 and _indice_escolhido < lista.size() \
			and Pasta.mesma_carta(lista[_indice_escolhido], montagem.scan):
		return _indice_escolhido
	for i in lista.size():
		if Pasta.mesma_carta(lista[i], montagem.scan):
			return i
	return -1


## Troca a escolha de uma coluna (&"monstro", &"equipamento" ou &"local") por `passo`, circulando.
func trocar(tipo: StringName, passo: int) -> void:
	match tipo:
		&"monstro":
			var lista := opcoes_monstro()
			if lista.is_empty():
				return
			var i := wrapi(indice_monstro() + passo, 0, lista.size())
			montagem.scan = lista[i].duplicate_deep() as ScanDados
			_indice_escolhido = i
		&"equipamento":
			montagem.equipamento_id = _proximo(colecao.equipamentos, montagem.equipamento_id, passo)
		&"local":
			montagem.local_id = _proximo(colecao.locais, montagem.local_id, passo)


## Escolhe direto a carta `id` de uma coluna (&"equipamento" ou &"local"); ignora um id fora da coleção.
func escolher(tipo: StringName, id: StringName) -> void:
	match tipo:
		&"equipamento":
			if colecao.equipamentos.has(id):
				montagem.equipamento_id = id
		&"local":
			if colecao.locais.has(id):
				montagem.local_id = id


## Pré-luta pronta para lutar: com uma carta de monstro na montagem e o deck vazio ou inválido, aplica o
## Sugerir (o deck salvo nunca deixa o LUTAR bloqueado na abertura). Devolve true se mudou o deck.
func preparar_para_lutar() -> bool:
	if montagem.scan == null or carta_monstro() == null:
		return false
	# Acima do máximo ou do orçamento (as regras mudaram): o jogador ajusta o próprio deck pela janela de ajuste,
	# em vez de ver a Formação trocada sem aviso.
	if acima_do_limite():
		return false
	if not montagem.poderes.is_empty() and validacao().ok():
		return false
	sugerir()
	sugerido_automaticamente = true
	return true


## Poderes que estão no deck, na ordem de poderes_disponiveis().
func poderes_no_deck() -> Array[PoderDados]:
	var lista: Array[PoderDados] = []
	for p: PoderDados in poderes_disponiveis():
		if montagem.poderes.has(StringName(p.id)):
			lista.append(p)
	return lista


## Poderes que o jogador tem e que estão fora do deck (bloco "Disponíveis").
func poderes_livres() -> Array[PoderDados]:
	var lista: Array[PoderDados] = []
	for p: PoderDados in poderes_disponiveis():
		if not montagem.poderes.has(StringName(p.id)):
			lista.append(p)
	return lista


func no_deck(id: StringName) -> bool:
	return montagem.poderes.has(id)


## Move um poder de um bloco para o outro (Disponíveis -> No deck ou o contrário). Sair do deck sempre pode; entrar
## não pode se bloqueio_entrada() disser por quê (inata, exclusiva de outra, deck cheio ou acima do orçamento).
## Devolve se moveu.
func mover_poder(id: StringName) -> bool:
	if bloqueio_entrada(id) != Bloqueio.NENHUM:
		return false
	alternar_poder(id)
	return true


## Por que o poder `id` não pode entrar no deck agora (um Bloqueio; NENHUM = pode, ou já está no deck e pode sair). A habilidade
## inata da criatura escolhida não entra (ela já vai no E/F; playtest de 2026-12-19), nem a exclusiva de outra
## espécie; e o deck nunca passa do máximo de cartas nem do orçamento de custo (pedido de 2026-12-20).
func bloqueio_entrada(id: StringName) -> int:
	if montagem.poderes.has(id):
		return Bloqueio.NENHUM
	var p: PoderDados = cat.poderes.get(String(id))
	if exclusiva_de_outra(p):
		return Bloqueio.EXCLUSIVA
	if inata(p):
		return Bloqueio.INATA
	if montagem.poderes.size() >= deck_max():
		return Bloqueio.DECK_CHEIO
	if p != null and custo() + p.custo > orcamento():
		return Bloqueio.ORCAMENTO
	return Bloqueio.NENHUM


## Limites que a Formação salva passou (máximo de cartas e orçamento), na ordem da validação. Pela tela isso não
## acontece; só quando as regras mudam depois (rebalanceamento) e o deck salvo fica acima do novo limite.
func limites_estourados() -> Array[ResultadoValidacao.Motivo]:
	var lista: Array[ResultadoValidacao.Motivo] = []
	if sem_monstro():
		return lista
	for motivo in validacao().motivos:
		if motivo == ResultadoValidacao.Motivo.DECK_LONGO or motivo == ResultadoValidacao.Motivo.ORCAMENTO:
			lista.append(motivo)
	return lista


## A Formação passou do máximo de cartas ou do orçamento: a tela pede o ajuste e não deixa sair até corrigir.
func acima_do_limite() -> bool:
	return not limites_estourados().is_empty()


## O deck tem cartas de menos (abaixo do mínimo), com a criatura escolhida.
func deck_curto() -> bool:
	return not sem_monstro() and validacao().motivos.has(ResultadoValidacao.Motivo.DECK_CURTO)


## O Sugerir consegue montar um deck com o mínimo de cartas (a coleção e o orçamento permitem).
func sugerir_completa_o_deck() -> bool:
	if montagem.scan == null:
		return false
	var m: MonstroDados = cat.monstros.get(String(montagem.scan.especie_id))
	var elementos: Array[String] = []
	if m != null:
		elementos = m.elementos
	return Pasta.sugerir(colecao, montagem.scan.especie_id, elementos, cat).size() >= deck_min()


## No Acervo, o deck abaixo do mínimo prende a tela (pedido de 2026-12-20): a janela pede o ajuste ao tentar sair.
## Só quando dá para completar com a coleção que o jogador tem; senão ele ficaria preso sem saída.
func deck_curto_prende_a_saida() -> bool:
	return modo == Modo.ESTACAO and deck_curto() and sugerir_completa_o_deck()


## O poder é habilidade inata da criatura escolhida (não pode ir para o deck).
func inata(p: PoderDados) -> bool:
	return p != null and montagem.scan != null and p.origem == montagem.scan.especie_id and not p.exclusiva


## Carta exclusiva de outra espécie: não entra no deck da criatura escolhida.
func exclusiva_de_outra(p: PoderDados) -> bool:
	return p != null and p.exclusiva and montagem.scan != null and p.origem != montagem.scan.especie_id


## Põe ou tira um poder do deck, sem conferir regra nenhuma (testes e ferramentas que simulam um save antigo); a
## tela usa mover_poder.
func alternar_poder(id: StringName) -> void:
	if montagem.poderes.has(id):
		montagem.poderes.erase(id)
	else:
		montagem.poderes.append(id)


## Deck sugerido pela Pasta para o monstro escolhido (só poderes registrados).
func sugerir() -> void:
	if montagem.scan == null:
		return
	var elementos: Array[String] = []
	var m: MonstroDados = cat.monstros.get(String(montagem.scan.especie_id))
	if m != null:
		elementos = m.elementos
	montagem.poderes.clear()
	for p in Pasta.sugerir(colecao, montagem.scan.especie_id, elementos, cat):
		montagem.poderes.append(StringName(p.id))


func limpar() -> void:
	montagem.poderes.clear()


## Poderes escaneados (de outras espécies) que o jogador tem e que NÃO estão no deck: a tela avisa no rodapé
## (playtest do Marco A: a recompensa do scan tem de aparecer na mão). Não conta os da Rede nem as assinaturas
## da própria espécie (essas vão no E/F).
func poderes_fora_do_deck() -> Array[PoderDados]:
	var fora: Array[PoderDados] = []
	if montagem.scan == null:
		return fora
	for p: PoderDados in poderes_disponiveis():
		if p.origem == &"rede" or p.origem == montagem.scan.especie_id:
			continue
		if not montagem.poderes.has(StringName(p.id)):
			fora.append(p)
	return fora


## Poderes registrados do jogador (só o que ele tem, pasta AC 2), por custo e nome.
func poderes_disponiveis() -> Array[PoderDados]:
	var lista: Array[PoderDados] = []
	for id in colecao.poderes_registrados:
		var p: PoderDados = cat.poderes.get(String(id))
		if p != null and not lista.has(p):
			lista.append(p)
	lista.sort_custom(func(a: PoderDados, b: PoderDados) -> bool:
		return a.nome < b.nome if a.custo == b.custo else a.custo < b.custo)
	return lista


func custo() -> int:
	var total := 0
	for id in montagem.poderes:
		var p: PoderDados = cat.poderes.get(String(id))
		if p != null:
			total += p.custo
	return total


func orcamento() -> int:
	return cat.ajustes.orcamento_deck


func deck_min() -> int:
	return cat.ajustes.deck_min


func deck_max() -> int:
	return cat.ajustes.deck_max


func validacao() -> ResultadoValidacao:
	return Pasta.validar(montagem, colecao, cat)


## Só a Pré-luta tem Lutar, e só com a montagem válida e um oponente.
func pode_lutar() -> bool:
	return modo == Modo.PRE_LUTA and npc != null and validacao().pode_lutar()


## Texto do rodapé: a dica, ou os motivos da montagem inválida numa frase clara (tela-da-pasta regra 5).
func dica() -> String:
	if sem_monstro():
		return ResultadoValidacao.texto(ResultadoValidacao.Motivo.SEM_MONSTRO) + "."
	var v := validacao()
	if v.ok():
		var aviso := AVISO_SUGERIDO if sugerido_automaticamente else ""
		var fora: Array[PoderDados] = poderes_fora_do_deck()
		if not fora.is_empty():
			# Poucos nomes: a lista inteira crescia o aviso e empurrava os botões do hub para fora da tela.
			var nomes := PackedStringArray()
			for p: PoderDados in fora.slice(0, NOMES_FORA_DO_DECK):
				nomes.append(p.nome)
			var lista := ", ".join(nomes)
			if fora.size() > NOMES_FORA_DO_DECK:
				lista += " e mais %d" % (fora.size() - NOMES_FORA_DO_DECK)
			return aviso + "Fora do deck: %s. Mova-as para o deck ou aperte Sugerir." % lista
		if modo == Modo.PRE_LUTA:
			return aviso + DICA_PRONTA
		return DICA_VALIDA
	return "\n".join(frases_de(v.motivos))


## Um motivo de bloqueio como frase completa, com os números que o jogador precisa.
func frase_motivo(motivo: ResultadoValidacao.Motivo) -> String:
	var base := ResultadoValidacao.texto(motivo)
	match motivo:
		ResultadoValidacao.Motivo.DECK_CURTO:
			return "%s: %d de no mínimo %d." % [base, montagem.poderes.size(), deck_min()]
		ResultadoValidacao.Motivo.DECK_LONGO:
			return "%s: %d de no máximo %d." % [base, montagem.poderes.size(), deck_max()]
		ResultadoValidacao.Motivo.ORCAMENTO:
			return "%s: custo %d de %d." % [base, custo(), orcamento()]
	return base + "."


## Motivos do bloqueio, uma frase por motivo (vazio com a montagem válida). Sem monstro: só o pedido de scan.
func motivos_frases() -> PackedStringArray:
	if sem_monstro():
		return PackedStringArray([ResultadoValidacao.texto(ResultadoValidacao.Motivo.SEM_MONSTRO) + "."])
	return frases_de(validacao().motivos)


## Frases de uma lista de motivos, uma linha por motivo e no máximo LINHAS_AVISO linhas: com motivos demais, as
## primeiras e "E mais N problemas no deck." (o aviso não cresce nem corta o texto).
func frases_de(motivos: Array[ResultadoValidacao.Motivo]) -> PackedStringArray:
	var frases := PackedStringArray()
	for motivo in motivos:
		if motivos.size() > LINHAS_AVISO and frases.size() == LINHAS_AVISO - 1:
			frases.append("E mais %d problemas no deck." % (motivos.size() - frases.size()))
			break
		frases.append(frase_motivo(motivo))
	return frases


## Espécie da carta de monstro da montagem (null sem carta ou com a espécie fora do catálogo).
func monstro_dados() -> MonstroDados:
	if montagem.scan == null:
		return null
	return cat.monstros.get(String(montagem.scan.especie_id))


## Equipamento da montagem (null se não há).
func equipamento_dados() -> EquipamentoDados:
	return cat.equipamentos.get(String(montagem.equipamento_id))


## Elementos do time na luta: os do monstro mais o do equipamento (como ConfigLutador.elementos()).
## São eles que acendem o bônus de elemento dos poderes.
func elementos_time() -> Array[String]:
	var lista: Array[String] = []
	var m := monstro_dados()
	if m != null:
		lista.assign(m.elementos)
	var eq := equipamento_dados()
	if eq != null and eq.elemento != "" and not lista.has(eq.elemento):
		lista.append(eq.elemento)
	return lista


## Posição da escolha atual de uma coluna (&"monstro", &"equipamento" ou &"local") na coleção; -1 se nenhuma.
func posicao(tipo: StringName) -> int:
	match tipo:
		&"monstro":
			return indice_monstro()
		&"equipamento":
			return colecao.equipamentos.find(montagem.equipamento_id)
		&"local":
			return colecao.locais.find(montagem.local_id)
	return -1


## Quantas opções a coleção tem para uma coluna (&"monstro", &"equipamento" ou &"local").
func total(tipo: StringName) -> int:
	match tipo:
		&"monstro":
			return colecao.scans.size()
		&"equipamento":
			return colecao.equipamentos.size()
		&"local":
			return colecao.locais.size()
	return 0


## Local do jogador (Central da Rede se não escolheu).
func local_jogador() -> LocalDados:
	return cat.locais.get(String(montagem.local_id), cat.central)


## Local do oponente; NPC sem carta de Local usa a Central da Rede (fluxo AC 14).
func local_npc() -> LocalDados:
	if npc != null and npc.local != null:
		return npc.local
	return cat.central


## Os dois candidatos a Local da Pré-luta: o do jogador e o do oponente.
func candidatos_local() -> Array[LocalDados]:
	var lista: Array[LocalDados] = [local_jogador(), local_npc()]
	return lista


## ConfigPartida do Lutar (Local sorteado entre os dois candidatos); null se o Lutar está bloqueado.
func montar_config(rng: RandomNumberGenerator) -> ConfigPartida:
	if not pode_lutar():
		return null
	return Pasta.montar_config(montagem, npc, rng, cat)


func _preencher_vazios() -> void:
	if montagem.equipamento_id == &"" and not colecao.equipamentos.is_empty():
		montagem.equipamento_id = colecao.equipamentos[0]
	if montagem.local_id == &"" and cat.central != null:
		montagem.local_id = StringName(cat.central.id)
	if montagem.scan == null and not colecao.scans.is_empty():
		montagem.scan = opcoes_monstro()[0].duplicate_deep() as ScanDados
		if montagem.poderes.is_empty():
			sugerir()


func _proximo(lista: Array[StringName], atual: StringName, passo: int) -> StringName:
	if lista.is_empty():
		return atual
	return lista[wrapi(lista.find(atual) + passo, 0, lista.size())]
