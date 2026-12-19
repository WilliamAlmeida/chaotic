class_name VisualPoder
extends Resource
## Aparência de um poder (só apresentação: não mexe em dano, tempo, alcance nem caixa de acerto).
## Um arquivo por poder em res://dados/visuais/<id_do_poder>.tres, achado pela convenção do caminho;
## sem arquivo, VisualPoder.de() monta um padrão pelo arquétipo e pelo elemento principal.
## Quem desenha é o EfeitoPoder (scripts/efeitos/efeito_poder.gd); os nomes aceitos em cada campo estão lá.

const PASTA := "res://dados/visuais/"
## Teto de partículas de um efeito (orçamento da rodada de skills).
const MAX_PARTICULAS := 150

@export_group("Corpo do golpe")
## Projétil: forma do que voa (orbe, agulha, lanca, lasca, pena, perola, nota, feixe, dardo, fagulhas, sol,
## centelha, estilhaco, jato, lamina). Área lançada: o que cai no aviso (orbe, gota, concha, seixos, brasas)
## ou "nenhum" (o golpe brota do chão). Investida e salto: peça presa ao corpo (punho, monolito, muralha,
## ancora, espuma, rocha_orbital, cometa, nenhum).
@export var corpo: StringName = &"orbe"
## Cor principal; alfa 0 = cor do elemento do poder.
@export var cor_primaria := Color(0, 0, 0, 0)
## Cor de detalhe (borda, rastro, faíscas); alfa 0 = tom claro do elemento.
@export var cor_secundaria := Color(0, 0, 0, 0)
## Multiplica o tamanho de todas as peças (não o tamanho do golpe na regra).
@export_range(0.3, 3.0) var escala := 1.0

@export_group("Rastro")
## Projétil: nenhum, particulas, fita, espiral, fumaca, fagulhas, bolhas, vento, prisma, poeira, gotas, chamas,
## pauta, brilhos, redemoinho, penas. Investida e salto: fita, vento, vendaval, espiral, chao, raio, nenhum.
@export var rastro: StringName = &"particulas"
@export var largura_rastro := 0.3
## Quanto tempo (s) cada ponto do rastro fica no ar.
@export var duracao_rastro := 0.35
## Borda escura das fitas do rastro (alfa 0 = sem): contraste para rastros claros em chão claro.
@export var cor_contorno := Color(0, 0, 0, 0)
## Uma fita escura translúcida corre no chão sob o rastro (sombra do golpe).
@export var sombra_rastro := false

@export_group("Aviso no chão")
## Desenho dentro do aviso (o tamanho e o tempo nunca mudam): padrao, ondas, rachaduras, chamas, espiral, runa,
## alvo, pauta, placas, fumaca, sol, setas.
@export var aviso: StringName = &"padrao"

@export_group("Impacto")
## Peça especial do impacto (ver EfeitoPoder.impacto): estouro, ancora, erupcao, prisma, pilar, placas,
## redemoinho, leque, coro, eco, gota, mare, onda_reversa, cratera_brasa, nuvem_fumaca, garra, ...
@export var impacto: StringName = &"estouro"
## Partículas do impacto (somadas às das peças, sempre abaixo de MAX_PARTICULAS).
@export_range(0, 120) var particulas := 18
## esfera, fagulha, lasca, pena, gota, fumaca, seixo, bolha, cristal, brasa, nota, areia.
@export var tipo_particula: StringName = &"esfera"
## Anel de choque que corre pelo chão.
@export var onda_choque := true
## Desenho que fica no chão depois do golpe (mesmos estilos do aviso, mais queimado e molhado); nenhuma = sem.
@export var marca_chao: StringName = &"nenhuma"
@export var duracao_marca := 0.0

@export_group("Elemento")
## Elemento que dá a camada comum do golpe (AssinaturaElemento): brasa, mare, pedra, tempestade; vazio = o elemento
## principal do poder (VisualPoder.de preenche). Brasa: labareda, faíscas e fumaça; Maré: respingo, anel de água e
## gotas; Pedra: lascas, poeira e rachadura; Tempestade: arco elétrico, estalo e anel de vento.
@export var elemento: StringName = &""
## Força da camada do elemento no impacto e no disparo (0 = desligada, 1 = normal).
@export_range(0.0, 1.5) var assinatura := 1.0
## Sem `marca_chao` própria, deixa no chão a marca curta do elemento (queimado, molhado, rachaduras, elétrico).
@export var marca_elemento := true

@export_group("Corpo do lutador")
## Durante investida e salto: fantasma, chamas, fumaca, agua, vento, vendaval, pedra, areia, raio, miragem,
## brasas, espuma, cristal, nenhum.
@export var efeito_corpo: StringName = &"fantasma"

@export_group("Câmera")
## Multiplica o tremor do acerto (1 = o da Batalha).
@export_range(0.0, 3.0) var mult_tremor := 1.0
## Multiplica a pausa de impacto do acerto (1 = a da Batalha).
@export_range(0.0, 3.0) var mult_pausa := 1.0
## Tremor (m) no impacto mesmo sem acertar ninguém: o chão treme.
@export_range(0.0, 0.4) var tremor_impacto := 0.0

static var _cache: Dictionary = {}


## Caminho do arquivo próprio do poder `id`.
static func caminho(id: String) -> String:
	return PASTA + id + ".tres"


## Visual do poder: o arquivo próprio, se existir, ou o padrão do arquétipo + elemento. Nunca null.
static func de(poder: PoderDados) -> VisualPoder:
	if poder == null:
		return padrao("basico", "")
	var id: String = poder.id
	var chave: String = id if id != "" else "#" + poder.arquetipo + ":" + poder.elemento_principal()
	if _cache.has(chave):
		return _cache[chave]
	var v: VisualPoder = null
	if id != "" and ResourceLoader.exists(caminho(id)):
		v = load(caminho(id)) as VisualPoder
	if v == null:
		v = padrao(poder.arquetipo, poder.elemento_principal())
	if v.elemento == &"":
		v.elemento = StringName(poder.elemento_principal())
	_cache[chave] = v
	return v


## true se o poder tem arquivo próprio em dados/visuais.
static func tem_proprio(poder: PoderDados) -> bool:
	return poder != null and poder.id != "" and ResourceLoader.exists(caminho(poder.id))


## Limpa o cache (testes e ferramentas que regravam os arquivos).
static func limpar_cache() -> void:
	_cache.clear()


## Padrão por arquétipo e elemento: o que um poder sem arquivo próprio mostra.
static func padrao(arquetipo: String, elemento: String) -> VisualPoder:
	var v := VisualPoder.new()
	v.elemento = StringName(elemento)
	if Regras.ELEMENTOS.has(elemento):
		v.cor_primaria = Regras.ELEMENTOS[elemento]["cor"]
		v.cor_secundaria = Regras.ELEMENTOS[elemento]["clara"]
	else:
		v.cor_primaria = Color(1.0, 0.78, 0.2)
		v.cor_secundaria = Color(1.0, 0.95, 0.7)
	var rastro_el: Dictionary = {"brasa": &"chamas", "mare": &"gotas", "pedra": &"poeira", "tempestade": &"vento"}
	var aviso_el: Dictionary = {"brasa": &"chamas", "mare": &"ondas", "pedra": &"rachaduras", "tempestade": &"espiral"}
	var corpo_el: Dictionary = {"brasa": &"chamas", "mare": &"agua", "pedra": &"pedra", "tempestade": &"vento"}
	var part_el: Dictionary = {"brasa": &"brasa", "mare": &"gota", "pedra": &"seixo", "tempestade": &"fagulha"}
	v.rastro = rastro_el.get(elemento, &"particulas")
	v.aviso = aviso_el.get(elemento, &"padrao")
	v.efeito_corpo = corpo_el.get(elemento, &"fantasma")
	v.tipo_particula = part_el.get(elemento, &"esfera")
	match arquetipo:
		"projetil":
			v.corpo = &"orbe"
			v.impacto = &"estouro"
		"area":
			v.corpo = &"orbe"
			v.impacto = &"estouro"
			v.particulas = 24
		"investida":
			v.corpo = &"nenhum"
			v.impacto = &"corte"
		"salto":
			v.corpo = &"nenhum"
			v.impacto = &"estouro"
			v.particulas = 24
		_:
			v.corpo = &"nenhum"
			v.impacto = &"corte"
	return v


## Cor principal resolvida (a do arquivo ou a cor de reserva, normalmente a do elemento do lutador).
func cor1(reserva: Color) -> Color:
	return cor_primaria if cor_primaria.a > 0.0 else reserva


## Cor de detalhe resolvida.
func cor2(reserva: Color) -> Color:
	if cor_secundaria.a > 0.0:
		return cor_secundaria
	return cor1(reserva).lightened(0.45)


## Assinatura visual (forma do corpo + impacto + cores), para conferir que duas skills não se repetem.
func identidade() -> String:
	return "%s|%s|%s|%s" % [corpo, impacto, cor_primaria.to_html(false), cor_secundaria.to_html(false)]
