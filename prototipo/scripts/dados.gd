extends Node
## Autoload "Dados": dá acesso às cartas do catálogo (res://dados/catalogo.tres) por id
## e monta loadouts. Carta nova: crie o .tres em res://dados/<tipo>/ e adicione ao catálogo.
## Os Resources devolvidos são SOMENTE LEITURA por contrato (use duplicate_deep() para uma cópia).
## As constantes de regra (atributos, elementos) ficam em Regras; números de ajuste em Ajustes*.

const catalogo: Catalogo = preload("res://dados/catalogo.tres")

## id -> recurso, na ordem do catálogo.
var monstros: Dictionary[String, MonstroDados] = {}
var poderes: Dictionary[String, PoderDados] = {}
var equipamentos: Dictionary[String, EquipamentoDados] = {}
var canticos: Dictionary[String, CanticoDados] = {}
var locais: Dictionary[String, LocalDados] = {}
var npcs: Dictionary[String, NpcDados] = {}
var regioes: Dictionary[String, BiomaDados] = {}
var _ajustes: Dictionary[String, Resource] = {}
## Cache de `npcs_em_ordem` e a assinatura dos NPCs com que foi montado (-1 = ainda não montado).
var _npcs_ordenados: Array[NpcDados] = []
var _npcs_assinatura := -1


func _ready() -> void:
	for m in catalogo.monstros:
		monstros[m.id] = m
	for a in catalogo.poderes:
		poderes[a.id] = a
	for e in catalogo.equipamentos:
		equipamentos[e.id] = e
	for c in catalogo.canticos:
		canticos[c.id] = c
	for l in catalogo.locais:
		locais[l.id] = l
	for n in catalogo.npcs:
		npcs[n.id] = n
	for r in catalogo.regioes:
		regioes[String(r.id)] = r
	for aj in catalogo.ajustes:
		_ajustes[aj.resource_path.get_file().get_basename()] = aj


## Espécie pelo id; null se não existir ("carta indisponível").
func monstro(id: StringName) -> MonstroDados:
	return monstros.get(String(id)) as MonstroDados


## Poder pelo id; null se não existir.
func poder(id: StringName) -> PoderDados:
	return poderes.get(String(id)) as PoderDados


## NPC pelo id; null se não existir.
func npc(id: StringName) -> NpcDados:
	return npcs.get(String(id)) as NpcDados


## Local pelo id; null se não existir.
func local(id: StringName) -> LocalDados:
	return locais.get(String(id)) as LocalDados


## Região do mundo (BiomaDados) pelo id (&"bosque", &"cinzas"...); null se não existir.
func regiao(id: StringName) -> BiomaDados:
	return regioes.get(String(id)) as BiomaDados


## Resource de ajustes do domínio (&"combate" -> AjustesCombate, &"mao"...); null se não existir.
func ajustes(tipo: StringName) -> Resource:
	return _ajustes.get(String(tipo)) as Resource


## NPCs do catálogo ordenados pela posição na escada. A lista fica em cache (a escada é consultada a cada quadro
## pelo guia de objetivos) e só é refeita quando os NPCs do catálogo (quantidade, ordem ou `posicao_escada`)
## mudam. SOMENTE LEITURA, como os demais Resources daqui: quem precisar alterar a lista faz `duplicate()`.
func npcs_em_ordem() -> Array[NpcDados]:
	var assinatura: int = _assinatura_npcs()
	if assinatura != _npcs_assinatura:
		_npcs_ordenados = catalogo.npcs.duplicate()
		_npcs_ordenados.sort_custom(func(a: NpcDados, b: NpcDados) -> bool: return a.posicao_escada < b.posicao_escada)
		_npcs_assinatura = assinatura
	return _npcs_ordenados


## Resumo barato dos NPCs do catálogo (quantos, quais e em que degrau) para invalidar o cache de `npcs_em_ordem`.
func _assinatura_npcs() -> int:
	var h: int = catalogo.npcs.size()
	for n: NpcDados in catalogo.npcs:
		h = h * 1000003 + n.get_instance_id()
		h = h * 1000003 + n.posicao_escada
	return h


## Sugere um deck que combine com os elementos do monstro, respeitando o orçamento.
func deck_sugerido(monstro: MonstroDados) -> Array[PoderDados]:
	# Delega para Pasta.sugerir com todos os poderes do catálogo como se fossem do jogador.
	var col := Colecao.new()
	for id in poderes:
		col.poderes_registrados.append(StringName(id))
	return Pasta.sugerir(col, StringName(monstro.id), monstro.elementos, para_pasta())


## Dados que a lógica pura da Pasta consulta.
func para_pasta() -> CatalogoPasta:
	var cat := CatalogoPasta.new()
	cat.poderes = poderes
	cat.equipamentos = equipamentos
	cat.locais = locais
	cat.monstros = monstros
	cat.central = local(&"central_da_rede")
	cat.ajustes = ajustes(&"mao") as AjustesMao
	return cat


## Loadout completo e aleatório para a IA (ou para as simulações).
## Sorteia com o gerador dado (ADR-0005); sem gerador, usa um fixo (semente 0).
func gerar_loadout_ia(excluir: MonstroDados = null, rng: RandomNumberGenerator = null) -> ConfigLutador:
	if rng == null:
		rng = Sorteio.gerador(0, &"loadout_ia")
	var opcoes := catalogo.monstros.filter(func(m): return m != excluir)
	var monstro: MonstroDados = Sorteio.escolher(opcoes, rng)
	# Prefere o Cântico da própria facção (ganha +15%), mas às vezes arrisca outro.
	var da_faccao := catalogo.canticos.filter(func(c): return c.faccao == monstro.faccao)
	var cfg := ConfigLutador.new()
	cfg.monstro = monstro
	cfg.scan = ConfigLutador.scan_da_especie(monstro)
	cfg.equipamento = Sorteio.escolher(catalogo.equipamentos, rng)
	if not da_faccao.is_empty() and rng.randf() < 0.75:
		cfg.cantico = Sorteio.escolher(da_faccao, rng)
	else:
		cfg.cantico = Sorteio.escolher(catalogo.canticos, rng)
	cfg.deck = deck_sugerido(monstro)
	return cfg
