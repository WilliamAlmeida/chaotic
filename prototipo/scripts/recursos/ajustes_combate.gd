class_name AjustesCombate
extends Resource
## Valores de ajuste do combate. Um .tres por domínio em res://dados/ajustes/ (id = nome do arquivo); lido por Dados.ajustes(&"combate").

## Fator de dano com vantagem/neutro/desvantagem elemental.
## Origem: protótipo (combate).
@export var fator_vantagem := 1.1
@export var fator_neutro := 1.0
@export var fator_desvantagem := 0.7

@export_group("Estado da carta")
## Fator do estado da carta sobre os atributos da espécie. Origem: atributos-e-estado.md (A3): 0,7 / 1,0 / 1,1.
@export var fator_ferida := 0.7
@export var fator_normal := 1.0
@export var fator_auge := 1.1

@export_group("Derivados de Agilidade")
## Velocidade = max(base; base + agi × por_agilidade) m/s. Origem: atributos-e-estado.md §4.
@export var velocidade_base := 4.0
@export var velocidade_por_agilidade := 0.05
## Recarga da esquiva = max(min; base − agi × por_agilidade) s.
@export var esquiva_base := 2.2
@export var esquiva_por_agilidade := 0.012
@export var esquiva_min := 0.6
## Recarga do golpe básico = max(min; base − agi × por_agilidade) s.
@export var basico_recarga_base := 0.62
@export var basico_recarga_por_agilidade := 0.0035
@export var basico_recarga_min := 0.3

@export_group("Derivados de Força")
## Dano do golpe básico = base + for × por_forca.
@export var dano_basico_base := 4.0
@export var dano_basico_por_forca := 0.05
## Empurrão recebido = clamp(1 − for × por_forca; min; 1).
@export var empurrao_por_forca := 0.005
@export var empurrao_min := 0.3

@export_group("Derivados de Mente")
## Multiplicador de recarga = max(min; 1 − men × por_mente).
@export var recarga_por_mente := 0.004
@export var recarga_min := 0.4
## Recarga de uma carta = (base + custo × por_custo) × mult_recarga s.
@export var carta_recarga_base := 2.8
@export var carta_recarga_por_custo := 1.1
## Força do Cântico = (base + men / divisor) × bonus_faccao (mesma facção). VS (A4).
@export var cantico_base := 0.7
@export var cantico_divisor := 200.0
@export var cantico_bonus_faccao := 1.15

@export_group("Derivados de Ânimo")
## Chance de crítico = ani × por_animo.
@export var critico_por_animo := 0.002
## Resistência a atordoamento = clamp(ani × por_animo; 0; max).
@export var atordoar_por_animo := 0.004
@export var atordoar_max := 0.6

@export_group("Dano e empurrão")
## Multiplicador do crítico. Origem: combate-na-rede.md Formulas.
@export var mult_critico := 1.5
## Dano mínimo de um golpe, aplicado antes do escudo (R2).
@export var dano_minimo := 1.0
## Impulso de todo acerto (m/s) e escala do efeito "empurrar" (valor 1–10 × escala).
@export var empurrao_base := 3.0
@export var escala_empurrao := 3.0

@export_group("Round e arena")
## Duração do round (s). Origem: combate-na-rede.md R4 (90 s; o protótipo usava 180 num round só).
@export var duracao_round := 90.0
## Rounds para vencer a luta. Origem: combate-na-rede.md R6 (melhor de 3).
@export var rounds_para_vencer := 2
## Intervalo entre rounds com o placar (s). Origem: combate-na-rede.md R2 / hud-luta.md (3 s).
@export var intervalo_rounds := 3.0
## Banners da introdução (s): Local, iniciativa (a cada round) e equipamentos. Origem: protótipo.
@export var intro_local := 2.2
@export var intro_iniciativa := 2.0
@export var intro_equipamentos := 1.6
## Abaixo desta altura (m) o lutador sofreu ring-out (vale junto com a ZonaQueda da arena, R20).
@export var altura_limite_queda := -10.0
## Cântico liberado para a IA. false no MVP (A4); o Vertical Slice liga.
@export var cantico_habilitado := false
## Recarga inicial de quem perde a iniciativa (s). Origem: atributos-e-estado.md (2,5 s).
@export var atraso_iniciativa := 2.5
## Dano da lava por segundo. Origem: protótipo.
@export var dano_lava_por_segundo := 9.0
## Intervalo entre rajadas de vento (s) e impulso de cada rajada. Origem: protótipo.
@export var vento_intervalo_min := 6.0
@export var vento_intervalo_max := 9.0
@export var vento_impulso := 16.0
