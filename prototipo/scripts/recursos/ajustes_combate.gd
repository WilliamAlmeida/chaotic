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

@export_group("Armadilhas da arena")
## Cogumelo-mola: velocidade para cima (m/s; 15 sobe uns 4,7 m) e tempo murcho (s).
@export var cogumelo_lancamento := 15.0
@export var cogumelo_recarga := 2.5
## Gêiser: aviso (s), duração do jato (s), velocidade para cima (m/s), atordoamento (s) e recarga (s).
## Origem: arenas-e-locais-vivos.md, regras 9 e 10.
@export var geiser_aviso := 0.5
@export var geiser_duracao := 2.0
@export var geiser_lancamento := 13.0
@export var geiser_atordoar := 0.8
@export var geiser_recarga := 10.0
## Pilar instável: dano que aguenta, aviso (s), tempo de queda (s), comprimento da faixa (m), dano e atordoamento (s).
@export var pilar_resistencia := 40.0
@export var pilar_aviso := 0.5
@export var pilar_queda := 0.3
@export var pilar_alcance := 6.0
@export var pilar_dano := 25.0
@export var pilar_atordoar := 1.0
## Redemoinho: aviso (s), duração (s), alcance do puxão (m), puxão na borda e no centro (m/s), raio do miolo (m), arremesso
## para cima e para o lado (m/s), atordoamento (s) e recarga (s). Origem: estimativa; conferir em playtest.
@export var redemoinho_aviso := 0.5
@export var redemoinho_duracao := 4.0
@export var redemoinho_alcance := 5.5
@export var redemoinho_puxao_borda := 2.0
@export var redemoinho_puxao_centro := 5.5
@export var redemoinho_miolo := 0.9
@export var redemoinho_lancamento := 9.0
@export var redemoinho_arremesso := 14.0
@export var redemoinho_atordoar := 0.5
@export var redemoinho_recarga := 10.0
## Jato de água: aviso (s), duração (s), altura em que segura (m; acima de 3,2 conta como "no alto") e recarga (s).
@export var jato_aviso := 0.5
@export var jato_duracao := 2.5
@export var jato_altura := 3.8
@export var jato_recarga := 8.0
## Torre de choque: aviso (s), duração da descarga (s), alcance (m), dano e recarga (s). Origem: arenas-e-locais-vivos.md, regra 9.
@export var torre_aviso := 0.5
@export var torre_duracao := 0.35
@export var torre_alcance := 4.0
@export var torre_dano := 18.0
@export var torre_recarga := 8.0

@export_group("Esquiva")
## Invulnerabilidade da esquiva (s). Origem: playtest do Marco A (0,3 s era curto demais para um humano).
@export var esquiva_invulneravel := 0.5
## Bônus de invulnerabilidade da passiva Corrente Lateral (s).
@export var esquiva_invulneravel_bonus := 0.1
## Arrancada da esquiva: duração (s) e velocidade (m/s).
@export var esquiva_duracao := 0.22
@export var esquiva_velocidade := 18.0
## Um comando apertado enquanto o lutador não pode agir fica guardado por este tempo (s).
@export var buffer_entrada := 0.25

@export_group("Golpes: aviso e teleguiado")
## Tempo de aviso padrão por arquétipo (s), antes do multiplicador do NPC (NpcDados.mult_preparo).
@export var preparo_projetil := 0.2
@export var preparo_area := 0.5
@export var preparo_area_lancada := 0.65
@export var preparo_investida := 0.18
@export var preparo_salto := 0.12
## Tempo de voo do salto (s).
@export var duracao_salto := 0.7
## Meio-ângulo (graus) do cone à frente em que um golpe teleguiado enxerga o alvo.
@export var cone_teleguiado_graus := 55.0

@export_group("Impacto (só apresentação)")
## Hit-stop: pausa curta no acerto (s reais) e no crítico; escala de tempo durante a pausa.
@export var hitstop_normal := 0.045
@export var hitstop_critico := 0.08
@export var hitstop_escala := 0.05
## Câmera lenta do KO/ring-out: duração (s reais) e escala de tempo.
@export var lento_ko_duracao := 0.45
@export var lento_ko_escala := 0.25
## Tremor de câmera: metros de deslocamento por ponto de dano, teto e decaimento por segundo.
@export var tremor_por_dano := 0.012
@export var tremor_max := 0.32
@export var tremor_decaimento := 5.0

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
## Aviso (s) de que a arena mudou, no começo das rodadas 2 e 3 (EstadoRodada).
@export var intro_mudanca_arena := 1.6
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
