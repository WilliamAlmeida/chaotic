class_name RegrasPosto
extends RefCounted
## Regras do Posto dos Leitores (design/conteudo/roteiro-bosque.md): em que fase está cada criatura da história e o que ela
## já fez pela casa. A criatura começa perdida; lida, muda uma coisa no Posto (a virada, uma vez só) e passa a viver outra
## rotina. O que ela mudou nunca regride. Regras puras: quem mexe no mundo são a HistoriaCraguil e o PostoLeitores.

enum Fase {PERDIDA, LIDA, VIDA_NOVA}
enum Lente {NO_LAGO, NA_MARGEM, COM_O_LEITOR, NO_SUPORTE}

## Bloqueio da porta (EstadoJogo.bloqueios_abertos).
const PORTA: StringName = &"teralume:posto_porta"
## Bloqueio do braseiro da varanda: aberto = aceso.
const FOGO: StringName = &"teralume:posto_fogo"
## Marcas das viradas e da lente (EstadoJogo.cenas_vistas).
const VIRADA_CRAGUIL: StringName = &"virada_craguil"
const CRAGUIL: StringName = &"craguil"
const VIRADA_FUMAREL: StringName = &"virada_fumarel"
const FUMAREL: StringName = &"fumarel"
const VIRADA_VELAMAR: StringName = &"virada_velamar"
const VELAMAR: StringName = &"velamar"
const LENTE_ACHADA: StringName = &"posto_lente_achada"
const LENTE_POSTA: StringName = &"posto_lente_posta"
## Onde (x, z) o Velamar larga a lente, na margem do lado da Clareira.
const LENTE_NA_MARGEM := Vector2(18.0, 19.2)
## Lugares (x, z) do Bosque com um veio de minério: o Craguil come um por período e vai para outro.
const VEIOS: Array[Vector2] = [Vector2(-21, 10.5), Vector2(-9, -20), Vector2(-33, 3.5), Vector2(-14, -11), Vector2(-22, -7)]


## Fase da criatura `especie`, com a marca da virada dela.
static func fase(especie: StringName, virada: StringName, vistas: Array[StringName], scans: Array[ScanDados]) -> Fase:
	if vistas.has(virada):
		return Fase.VIDA_NOVA
	return Fase.LIDA if lida(especie, scans) else Fase.PERDIDA


static func lida(especie: StringName, scans: Array[ScanDados]) -> bool:
	return scans.any(func(s: ScanDados) -> bool: return s != null and s.especie_id == especie)


## A virada acontece agora? Só com a criatura lida e acordada, e nunca no mesmo período em que ela foi lida
## (`lida_agora`): primeiro ela lembra, depois ela faz.
static func pode_virar(f: Fase, dormindo: bool, lida_agora: bool) -> bool:
	return f == Fase.LIDA and not dormindo and not lida_agora


## Uma virada por período, para as três criaturas: quem lê todas de uma vez descobre uma mudança por vez.
static func vez_livre(estado: EstadoJogo) -> bool:
	return estado.posto_virada_em != estado.viradas


## Onde está a lente.
static func lente(vistas: Array[StringName]) -> Lente:
	if vistas.has(LENTE_POSTA):
		return Lente.NO_SUPORTE
	if vistas.has(LENTE_ACHADA):
		return Lente.COM_O_LEITOR
	return Lente.NA_MARGEM if vistas.has(VIRADA_VELAMAR) else Lente.NO_LAGO


## Veios deste período: [o que ainda está inteiro, o que ele já comeu]. Muda a cada virada do relógio.
static func veios(viradas: int) -> Array[int]:
	return [posmod(viradas + 1, VEIOS.size()), posmod(viradas, VEIOS.size())]
