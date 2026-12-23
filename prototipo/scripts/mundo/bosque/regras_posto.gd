class_name RegrasPosto
extends RefCounted
## Regras do Posto dos Leitores (design/conteudo/roteiro-bosque.md): em que fase está cada criatura da história e o que ela
## já fez pela casa. A criatura começa perdida; lida, muda uma coisa no Posto (a virada, uma vez só) e passa a viver outra
## rotina. O que ela mudou nunca regride. Regras puras: quem mexe no mundo são a HistoriaCraguil e o PostoLeitores.

enum Fase {PERDIDA, LIDA, VIDA_NOVA}

## Bloqueio da porta (EstadoJogo.bloqueios_abertos).
const PORTA: StringName = &"teralume:posto_porta"
## Marca da virada do Craguil (EstadoJogo.cenas_vistas).
const VIRADA_CRAGUIL: StringName = &"virada_craguil"
const CRAGUIL: StringName = &"craguil"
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


## Veios deste período: [o que ainda está inteiro, o que ele já comeu]. Muda a cada virada do relógio.
static func veios(viradas: int) -> Array[int]:
	return [posmod(viradas + 1, VEIOS.size()), posmod(viradas, VEIOS.size())]
