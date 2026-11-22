class_name LogCombate
extends RefCounted
## Log da Sala de Treino: linhas "[tempo s] quem — o quê", guardadas na memória e (opcional) gravadas num arquivo
## linha a linha. detalhar_dano() é pura: mostra base + elemento + crítico + condição − escudo = total.

## Emitido a cada linha nova (o PainelLog mostra).
signal linha_adicionada(texto: String)

## Todas as linhas desde o começo (ou desde limpar()).
var linhas: PackedStringArray = PackedStringArray()
## Caminho real do arquivo ("" se não grava).
var caminho_real := ""

var _arquivo: FileAccess


## Abre (trunca) o arquivo do log. Devolve o caminho real (ProjectSettings.globalize_path) ou "" se falhou.
func abrir_arquivo(caminho: String) -> String:
	fechar()
	_arquivo = FileAccess.open(caminho, FileAccess.WRITE)
	if _arquivo == null:
		push_warning("LogCombate: não deu para abrir '%s' (%s)." % [caminho, FileAccess.get_open_error()])
		caminho_real = ""
		return ""
	caminho_real = ProjectSettings.globalize_path(caminho)
	for l in linhas:
		_arquivo.store_line(l)
	_arquivo.flush()
	return caminho_real


func fechar() -> void:
	if _arquivo != null:
		_arquivo.flush()
		_arquivo.close()
	_arquivo = null


## Acrescenta "[  12.3 s] quem — o quê" e devolve a linha.
func registrar(tempo: float, quem: String, oque: String) -> String:
	var linha := "[%6.1f s] %s — %s" % [tempo, quem, oque]
	linhas.append(linha)
	if _arquivo != null:
		_arquivo.store_line(linha)
		_arquivo.flush()
	linha_adicionada.emit(linha)
	return linha


## Número com 1 casa e vírgula (pt-BR).
static func numero(v: float) -> String:
	return ("%.1f" % v).replace(".", ",")


## Detalhamento do dano de um golpe (Combate.calcular_dano): base + elemento + crítico + condição, o ajuste das
## passivas e do dano mínimo quando houver, menos o escudo, = o que chegou à Energia.
static func detalhar_dano(ctx: ContextoDano, res: ResultadoDano, final: float, mult_critico: float) -> String:
	var elemento: float = ctx.elemental * ctx.f_clima * ctx.mult_elemental_passiva
	var soma: float = ctx.dano_base + elemento + ctx.dano_extra_condicao
	var critico: float = soma * (mult_critico - 1.0) if res.critico else 0.0
	var ajuste: float = res.dano - (soma + critico)
	var escudo: float = maxf(0.0, res.dano - final)
	var s := "base %s + elemento %s + crítico %s + condição %s" % [numero(ctx.dano_base), numero(elemento),
		numero(critico), numero(ctx.dano_extra_condicao)]
	if absf(ajuste) >= 0.05:
		s += " %s passiva/mínimo %s" % ["+" if ajuste > 0.0 else "−", numero(absf(ajuste))]
	s += " − escudo %s = %s" % [numero(escudo), numero(final)]
	return s
