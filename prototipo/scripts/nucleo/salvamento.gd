class_name Salvamento
extends RefCounted
## Grava e lê o EstadoJogo num arquivo JSON versionado em user:// (salvar-e-carregar.md). Um slot só no MVP.
##
## Formato: {"formato": FORMATO, "versao": N, "salvo_em": data, "estado": {...}}; o "estado" é feito pelo
## SalvamentoCodec (genérico: todo campo @export do EstadoJogo entra sem mexer aqui). Nunca executa código do
## arquivo: lê JSON puro (sem str_to_var, sem ResourceLoader) e monta os Resources pelas classes do projeto.
## A gravação é atômica: escreve em "<caminho>.tmp" e troca pelo arquivo antigo.
## Save ilegível ou de versão mais nova não trava o jogo: o arquivo é renomeado (guardado ao lado, com outro
## nome), `status` e `mensagem` dizem o que houve e quem chamou começa um jogo novo.

enum Status { OK, SEM_SAVE, CORROMPIDO, VERSAO_DESCONHECIDA, ERRO_DISCO }

## Caminho do slot único do jogo. Testes e ferramentas usam outro caminho (nunca este).
const CAMINHO_PADRAO := "user://salvamento.json"
## Marca do arquivo; outro valor = não é um save deste jogo (tratado como corrompido).
const FORMATO := "ecos-de-aetheris/salvamento"
## Versão atual do formato. Suba quando uma mudança no EstadoJogo não for coberta pela tolerância do codec
## (campo renomeado, unidade trocada) e registre a migração em `migracoes`.
## v2 (plano de finalização v1, F1): o estado ganhou `final_visto` e `tempo_jogo`. A tolerância do codec já carregaria
## um save v1, mas a versão sobe para um jogo mais antigo recusar o save v2 ("versão mais nova") em vez de descartar
## esses campos em silêncio e regravar o save sem eles (o final voltaria a aparecer e o tempo zeraria).
## v3 (plano de finalização v1, H1): o estado ganhou `npcs_conhecidos` (rivais encontrados nas regiões). A migração
## dá como conhecido quem o save já tinha vencido.
## v4 (cenas de câmera): o estado ganhou `cenas_vistas`. A migração dá como vistas as cenas de quem já jogava: a chegada
## ao Bosque e o encontro com cada rival conhecido.
## v5 (começo e Núcleo): cada rival vencido acende uma luz do Núcleo com uma cena. A migração dá como vistas as luzes de
## quem o save já venceu.
const VERSAO := 5

## Arquivo do slot.
var caminho: String
## Versão que este código grava e entende (os testes simulam versões futuras trocando este valor).
var versao_atual: int = VERSAO
## Migrações {versão de origem: Callable(dados: Dictionary) -> Dictionary}: cada uma leva o arquivo inteiro
## da versão N para a N+1. Versão sem migração registrada passa direto (a tolerância do codec cobre campo
## novo ou removido).
var migracoes: Dictionary = {}
## Resultado da última leitura ou gravação.
var status: Status = Status.OK
## Detalhe técnico do último problema ("" se não houve).
var mensagem := ""
## Para onde o arquivo ruim foi movido na última leitura ("" se não foi).
var arquivo_guardado := ""
## Data (UTC, ISO 8601) gravada no último save lido com sucesso.
var salvo_em := ""
## Avisos do codec na última operação (campos ignorados ou com tipo errado).
var avisos: Array[String] = []


func _init(p_caminho: String = CAMINHO_PADRAO) -> void:
	caminho = p_caminho
	migracoes[1] = migrar_1_para_2
	migracoes[2] = migrar_2_para_3
	migracoes[3] = migrar_3_para_4
	migracoes[4] = migrar_4_para_5


## v1 -> v2: grava no estado os campos novos com o valor de quem nunca viu o final nem contou o tempo. Campos que o
## arquivo já traz (save editado à mão) ficam como estão.
static func migrar_1_para_2(dados: Dictionary) -> Dictionary:
	var estado: Variant = dados.get("estado")
	if estado is Dictionary:
		if not (estado as Dictionary).has("final_visto"):
			estado["final_visto"] = false
		if not (estado as Dictionary).has("tempo_jogo"):
			estado["tempo_jogo"] = 0.0
	return dados


## v2 -> v3: quem carrega um jogo antigo com rival já vencido o tem como conhecido (`npcs_conhecidos` recebe os
## vencidos que ainda não estão lá). Um campo que o arquivo já traz (save editado à mão) é mantido e completado.
static func migrar_2_para_3(dados: Dictionary) -> Dictionary:
	var estado: Variant = dados.get("estado")
	if not estado is Dictionary:
		return dados
	var conhecidos: Array = []
	var existente: Variant = (estado as Dictionary).get("npcs_conhecidos")
	if existente is Array:
		conhecidos = (existente as Array).duplicate()
	var vencidos: Variant = (estado as Dictionary).get("npcs_vencidos")
	if vencidos is Array:
		for id: Variant in vencidos:
			if id is String and not conhecidos.has(id):
				conhecidos.append(id)
	estado["npcs_conhecidos"] = conhecidos
	return dados


## v3 -> v4: um jogo antigo com alguma criatura escaneada ou rival conhecido já passou pelo Bosque; e quem já conversou
## com um rival não vê o encontro com ele de novo. Um jogo antigo que não saiu do Salão vê tudo.
static func migrar_3_para_4(dados: Dictionary) -> Dictionary:
	var estado: Variant = dados.get("estado")
	if not estado is Dictionary or (estado as Dictionary).has("cenas_vistas"):
		return dados
	var vistas: Array = []
	var conhecidos: Variant = (estado as Dictionary).get("npcs_conhecidos")
	if conhecidos is Array:
		for id: Variant in conhecidos:
			vistas.append("encontro_%s" % id)
	var colecao: Variant = (estado as Dictionary).get("colecao")
	var scans: Variant = (colecao as Dictionary).get("scans") if colecao is Dictionary else null
	if not vistas.is_empty() or (scans is Array and not (scans as Array).is_empty()):
		vistas.append("chegada_bosque")
	estado["cenas_vistas"] = vistas
	return dados


## v4 -> v5: as luzes dos rivais já vencidos aparecem acesas, sem repetir a cena de cada uma.
static func migrar_4_para_5(dados: Dictionary) -> Dictionary:
	var estado: Variant = dados.get("estado")
	if not estado is Dictionary:
		return dados
	var existentes: Variant = (estado as Dictionary).get("cenas_vistas")
	var vistas: Array = (existentes as Array).duplicate() if existentes is Array else []
	var vencidos: Variant = (estado as Dictionary).get("npcs_vencidos")
	if vencidos is Array:
		for id: Variant in vencidos:
			if id is String and not vistas.has("luz_%s" % id):
				vistas.append("luz_%s" % id)
	estado["cenas_vistas"] = vistas
	return dados


## Existe um arquivo no slot (válido ou não).
func existe() -> bool:
	return FileAccess.file_exists(caminho)


## Grava o estado no slot. Devolve OK ou o erro de disco (status ERRO_DISCO).
func salvar(estado: EstadoJogo) -> Error:
	_limpar_resultado()
	var codec := SalvamentoCodec.new()
	var dados := {
		"formato": FORMATO,
		"versao": versao_atual,
		"salvo_em": Time.get_datetime_string_from_system(true),
		"estado": codec.codificar(estado),
	}
	avisos = codec.avisos.duplicate()
	for a in avisos:
		push_warning("Salvamento: %s" % a)
	var erro := DirAccess.make_dir_recursive_absolute(_global(caminho.get_base_dir()))
	if erro != OK and erro != ERR_ALREADY_EXISTS:
		return _erro_disco(erro, "não foi possível criar a pasta do save")
	var tmp := caminho + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return _erro_disco(FileAccess.get_open_error(), "não foi possível abrir %s" % tmp)
	# Ordem dos campos preservada (sort_keys = false) e floats com precisão total (ida e volta exata).
	var ok := f.store_string(JSON.stringify(dados, "\t", false, true))
	f.close()
	if not ok:
		DirAccess.remove_absolute(_global(tmp))
		return _erro_disco(ERR_FILE_CANT_WRITE, "falha ao escrever %s" % tmp)
	erro = DirAccess.rename_absolute(_global(tmp), _global(caminho))
	if erro != OK:
		DirAccess.remove_absolute(_global(caminho))
		erro = DirAccess.rename_absolute(_global(tmp), _global(caminho))
	if erro != OK:
		return _erro_disco(erro, "não foi possível trocar o save por %s" % tmp)
	return OK


## Lê o slot e devolve um EstadoJogo novo, ou null (veja `status`). Arquivo corrompido ou de versão mais nova é
## guardado com outro nome (`arquivo_guardado`) e o slot fica livre.
func carregar() -> EstadoJogo:
	_limpar_resultado()
	if not existe():
		status = Status.SEM_SAVE
		return null
	var f := FileAccess.open(caminho, FileAccess.READ)
	if f == null:
		_erro_disco(FileAccess.get_open_error(), "não foi possível abrir %s" % caminho)
		return null
	var texto := f.get_as_text()
	f.close()
	var json := JSON.new()
	if json.parse(texto) != OK:
		return _rejeitar(Status.CORROMPIDO, "JSON inválido (linha %d: %s)" % [
			json.get_error_line(), json.get_error_message()])
	var dados: Variant = json.data
	if not dados is Dictionary or (dados as Dictionary).get("formato") != FORMATO:
		return _rejeitar(Status.CORROMPIDO, "o arquivo não é um save deste jogo")
	var versao_lida: Variant = (dados as Dictionary).get("versao")
	if not (versao_lida is float or versao_lida is int) or versao_lida != floorf(versao_lida) or versao_lida < 1:
		return _rejeitar(Status.CORROMPIDO, "campo versao ausente ou inválido")
	var versao := int(versao_lida)
	if versao > versao_atual:
		return _rejeitar(Status.VERSAO_DESCONHECIDA, "versão %d, mais nova que a %d deste jogo" % [versao, versao_atual])
	while versao < versao_atual:
		if migracoes.has(versao):
			var migrado: Variant = (migracoes[versao] as Callable).call(dados)
			if not migrado is Dictionary:
				return _rejeitar(Status.CORROMPIDO, "a migração da versão %d falhou" % versao)
			dados = migrado
		versao += 1
	var bruto: Variant = (dados as Dictionary).get("estado")
	if not bruto is Dictionary:
		return _rejeitar(Status.CORROMPIDO, "campo estado ausente")
	var estado := EstadoJogo.new()
	var codec := SalvamentoCodec.new()
	codec.preencher(estado, bruto)
	avisos = codec.avisos.duplicate()
	for a in avisos:
		push_warning("Salvamento: %s" % a)
	salvo_em = str((dados as Dictionary).get("salvo_em", ""))
	return estado


## Confere se o slot tem um save legível (lê e descarta). Mesmas regras de `carregar()`.
func verificar() -> Status:
	carregar()
	return status


## Texto para o jogador sobre o último problema ("" se não houve).
func mensagem_jogador() -> String:
	match status:
		Status.CORROMPIDO:
			return "O jogo salvo não pôde ser lido. Ele foi guardado como \"%s\" e um jogo novo pode começar." \
				% arquivo_guardado.get_file()
		Status.VERSAO_DESCONHECIDA:
			return "O jogo salvo é de uma versão mais nova do jogo. Ele foi guardado como \"%s\"." \
				% arquivo_guardado.get_file()
		Status.ERRO_DISCO:
			return "Não foi possível ler ou gravar o jogo salvo (%s)." % mensagem
	return ""


## Apaga o slot e o temporário (testes e ferramentas limpam o próprio caminho com isto).
func apagar() -> void:
	for c: String in [caminho, caminho + ".tmp"]:
		if FileAccess.file_exists(c):
			DirAccess.remove_absolute(_global(c))


func _limpar_resultado() -> void:
	status = Status.OK
	mensagem = ""
	arquivo_guardado = ""
	avisos.clear()


func _erro_disco(erro: Error, texto: String) -> Error:
	status = Status.ERRO_DISCO
	mensagem = "%s (%s)" % [texto, error_string(erro)]
	push_warning("Salvamento: %s" % mensagem)
	return erro if erro != OK else FAILED


## Tira o arquivo ruim do slot, guardando-o ao lado com outro nome, e devolve null.
func _rejeitar(novo_status: Status, texto: String) -> EstadoJogo:
	status = novo_status
	mensagem = texto
	var sufixo := "corrompido" if novo_status == Status.CORROMPIDO else "versao-desconhecida"
	var data := Time.get_datetime_string_from_system().replace(":", "-").replace("T", "_")
	var base := "%s.%s-%s" % [caminho.get_basename(), sufixo, data]
	var destino := base + ".json"
	var n := 2
	while FileAccess.file_exists(destino):
		destino = "%s-%d.json" % [base, n]
		n += 1
	if DirAccess.rename_absolute(_global(caminho), _global(destino)) == OK:
		arquivo_guardado = destino
	push_warning("Salvamento: %s; arquivo guardado como %s" % [texto, arquivo_guardado])
	return null


func _global(c: String) -> String:
	return ProjectSettings.globalize_path(c)
