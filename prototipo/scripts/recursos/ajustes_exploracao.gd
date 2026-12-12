class_name AjustesExploracao
extends Resource
## Movimento do Explorador e câmera Explorar/Mirar/Luta (Marco A). Um .tres por domínio em res://dados/ajustes/
## (id = nome do arquivo); lido por Dados.ajustes(&"exploracao"). Escolha da story exploracao-e-scan/001: recurso
## próprio em vez de campos novos em AjustesFluxo/AjustesEntrada, porque Movimento e Câmera são sistemas próprios.

@export_group("Movimento")
## Velocidade de andar (m/s). Origem: movimento-do-explorador.md, velocidade_explorador (proposta 3,5).
@export var v_andar: float = 3.5
## Velocidade de correr (m/s). Origem: movimento-do-explorador.md (proposta 6,0).
@export var v_correr: float = 6.0
## Velocidade agachado (m/s). Origem: movimento-do-explorador.md (1,8).
@export var v_agachado: float = 1.8
## Multiplicador da velocidade mirando. Origem: movimento-do-explorador.md, regra 4 (60%).
@export var fator_mira: float = 0.6
## Aceleração horizontal (m/s²). Derivada do AC 1: 6,0 m/s em até 0,15 s exige >= 40.
@export var aceleracao: float = 45.0
## Desaceleração horizontal (m/s²). Derivada do AC 10: parar de 6,0 m/s em até 0,1 s exige >= 60.
@export var desaceleracao: float = 70.0
## Gravidade aplicada pelo próprio ator (m/s²). Origem: protótipo do scan (24).
@export var gravidade: float = 24.0
## Velocidade máxima de queda (m/s). ADR-0007 (velocidade_queda_max).
@export var velocidade_queda_max: float = 40.0
## Altura fixa do pulo (m). Origem: movimento-do-explorador.md, regra 6 (1,2 m).
@export var altura_pulo: float = 1.2
## Inclinação máxima andável (graus). Origem: movimento-do-explorador.md, regra 7 (40°).
@export var rampa_max_graus: float = 40.0
## Rapidez com que o explorador vira para onde anda (1/s). Origem: protótipo do scan (12).
@export var k_giro: float = 12.0

@export_group("Ruído (movimento-do-explorador.md, raio_ruido)")
## Raio do ruído máximo (m). Faixa 10–25; proposta 16.
@export_range(10.0, 25.0) var raio_ruido_base: float = 16.0
## nivel_ruido por ritmo: agachado 0,15; andar 0,45; correr 1,0.
@export_range(0.0, 1.0) var nivel_agachado: float = 0.15
@export_range(0.0, 1.0) var nivel_andar: float = 0.45
@export_range(0.0, 1.0) var nivel_correr: float = 1.0
## Ruído pontual ao tocar o chão (0,6) e ao pular (decidido: o mesmo do andar, 0,45).
@export_range(0.0, 1.0) var nivel_aterrissagem: float = 0.6
@export_range(0.0, 1.0) var nivel_pulo: float = 0.45
## Passos por segundo de cada ritmo (um evento de ruído por passo). Origem: percepcao-e-furtividade.md, exemplos
## de ganho_ruido (agachado ~1,5; andar ~2; correr ~3).
@export var passos_agachado: float = 1.5
@export var passos_andar: float = 2.0
@export var passos_correr: float = 3.0

@export_group("Fôlego (movimento-do-explorador.md, regras 9 e 10)")
@export var folego_max: float = 100.0
## Tempo sem receber outro golpe depois de um golpe (s). Decidido 1,0 (A5).
@export_range(0.5, 1.5) var janela_pos_golpe: float = 1.0
## Tempo sem dano antes de regenerar (s; proposta 4) e regeneração por segundo (proposta 20).
@export_range(2.0, 8.0) var espera_regen: float = 4.0
@export_range(5.0, 50.0) var taxa_regen: float = 20.0
## Empurrão do golpe (m/s na horizontal) e o tempo sem controle dele (s). Decidido 2026-12-12 (Open Questions do
## movimento): o golpe também afasta o explorador da criatura, para ele ler de onde veio.
@export var empurrao_golpe: float = 6.0
@export var tempo_empurrao: float = 0.25

@export_group("Provocação")
## Alcance máximo do arremesso da pedra (m). Origem: provocacao-e-estimulos.md, regra 8 (15 m).
@export_range(8.0, 20.0) var alcance_arremesso: float = 15.0
## Recarga entre arremessos (s). Origem: provocacao-e-estimulos.md, regra 8 (1,5 s).
@export_range(0.5, 3.0) var recarga_arremesso: float = 1.5
## O explorador para durante a animação do arremesso (s). Origem: provocacao-e-estimulos.md, regra 9 (0,4 s).
@export var pausa_arremesso: float = 0.4
## Gravidade da pedra (m/s²). Origem: provocacao-e-estimulos.md, trajetoria_arremesso (24, a do mundo).
@export var gravidade_pedra: float = 24.0
## Altura de onde a pedra sai, acima dos pés do explorador (m).
@export var altura_arremesso: float = 1.4
## Raio da pedra (m; só visual).
@export var raio_pedra: float = 0.14
## Tempo que a pedra fica no chão depois de cair (s). Origem: provocacao-e-estimulos.md, regra 10 (5 s).
@export var tempo_pedra_no_chao: float = 5.0
## Distância máxima do raio da mira do arremesso (m); o ponto de queda ainda é preso a alcance_arremesso.
@export var alcance_mira_pedra: float = 60.0
## Estímulo `som` da pedra que cai: intensidade e raio (m). DESVIO do GDD (0,4): 0,8 para a pedra que cai perto
## (até 2,5 m) também fazer a criatura reagir, pedido do playtest do Marco A (2026-11-21); a 2ª seguida só investiga.
@export_range(0.0, 1.0) var intensidade_som: float = 0.8
@export var raio_som: float = 10.0
## Estímulo `impacto_direto` (pedra que acerta). Origem: provocacao-e-estimulos.md, regra 2 (1,0).
@export_range(0.0, 1.0) var intensidade_impacto: float = 1.0
## Som fraco em volta quando a pedra acerta uma criatura. Origem: provocacao-e-estimulos.md, regra 10 (0,2).
@export_range(0.0, 1.0) var intensidade_som_impacto: float = 0.2
## Guia de objetivos: distância (m) em que uma criatura na tela conta como "encontrada".
@export var raio_encontrar: float = 14.0

@export_group("Câmera")
## Altura do pivô acima do personagem, vezes a escala (m). camera-terceira-pessoa.md, regra 1 (1,6).
@export var altura_pivo: float = 1.6
## Rapidez do pivô seguindo o personagem (1/s). Fórmula seguir_pivo (k_seguir 10).
@export var k_seguir: float = 10.0
## Rapidez do alinhamento da trava na luta (1/s). Fórmula alinhar_trava (k_trava 5).
@export var k_trava: float = 5.0
## Rapidez da troca de modo (1/s). Fórmula transicao_modo (proposta 12).
@export var k_modo: float = 12.0
## Rapidez da volta depois de uma colisão (1/s). Fórmula distancia_colisao (proposta 4).
@export var k_retorno: float = 4.0
## Modo Explorar (regra 6): distância (m), deslocamento lateral (m), FOV (graus) e inclinação inicial (rad).
@export var distancia_explorar: float = 5.0
@export var lateral_explorar: float = 0.6
@export var fov_explorar: float = 70.0
@export var pitch_explorar: float = -0.25
## Modo Mirar (regra 6). A inclinação é mantida.
@export var distancia_mirar: float = 2.5
@export var lateral_mirar: float = 0.7
@export var fov_mirar: float = 55.0
## Modo Luta (regra 6; comportamento do protótipo).
@export var distancia_luta: float = 7.5
@export var lateral_luta: float = 0.8
@export var fov_luta: float = 70.0
@export var pitch_luta: float = -0.32
## Limites da inclinação (rad). entrada-e-controle.md AC 5; padrão provisório D16.
@export var inclinacao_min: float = -1.1
@export var inclinacao_max: float = 0.25
## Sensibilidade do mouse (rad por pixel). Valor do protótipo (0,004).
@export var sensibilidade_mouse: float = 0.004
## Giro do analógico direito no fim do curso (rad/s); curva quadrática. entrada-e-controle.md AC 3 (3,0; 0,75 a 50%).
@export var giro_analogico_max: float = 3.0
## Colisão (fórmula distancia_colisao): raio da esfera (m), margem (m) e aproximação máxima (m).
@export var raio_colisao: float = 0.3
@export var margem_colisao: float = 0.25
@export var distancia_min: float = 1.2
## Opacidade dos obstáculos do grupo `fino` na frente da câmera (regra 7: ~25%).
@export var opacidade_fino: float = 0.25
## Opacidade do personagem quando a câmera fica abaixo da distância mínima (regra 7).
@export var opacidade_alvo_perto: float = 0.4
## Transparência do personagem agachado e escondido no capim (0,35 = 65% opaco) e a rapidez do fade (1/s).
## Pedido de 2026-12-12: o jogador vê que está escondido pelo próprio corpo.
@export var transparencia_escondido: float = 0.35
@export var k_transparencia_escondido: float = 8.0
## Fração da altura do visor do scanner, medida de cima. Fórmula posicao_visor (decidido 0,40, A2).
@export var visor_y: float = 0.4
