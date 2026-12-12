class_name PerfilIA
extends Resource
## Perfil de dificuldade da IA de um NPC (ia-de-duelista.md, regra 13: o que muda de Novato para Duelista e
## Mestre). Só decisões e tempo de reação mudam; nenhum atributo é tocado (regra 17, sem trapaça).
## Os valores padrão reproduzem a IA de antes dos perfis (a do Novato e a das simulações sem NPC): um
## ControleIA sem perfil usa PerfilIA.new() e se comporta exatamente como antes.

@export_group("Leitura de aviso")
## Lê o aviso de golpes de área e de salto do oponente e esquiva para fora do círculo (regra 13: Duelista e
## Mestre sim, Novato não).
@export var le_aviso := false
## Quanto antes do impacto (s) a IA esquiva ao ler o aviso. Dentro da invulnerabilidade da esquiva (0,5 s,
## AjustesCombate.esquiva_invulneravel) para o impacto cair nela. Origem: estimativa do protótipo.
@export_range(0.05, 0.6) var janela_aviso := 0.3
## Folga (m) somada ao raio do aviso para a IA se considerar dentro dele.
@export_range(0.0, 3.0) var folga_aviso := 1.0
## Depois de uma esquiva bem-sucedida, pensa de novo logo (regra 13: o Mestre "lê o aviso e contra-ataca").
@export var contra_ataca := false
## Tempo (s) até a decisão de contra-ataque depois da esquiva.
@export_range(0.0, 1.0) var atraso_contra_ataque := 0.15

@export_group("Esquiva")
## Teto da chance de esquiva (fórmula chance_esquiva, teto 0,7 no GDD). 1,0 = sem teto (comportamento antigo).
@export_range(0.0, 1.0) var teto_esquiva := 1.0

@export_group("Escolha da carta")
## Peso somado à nota quando a condição da carta vale (fórmula nota_carta: +3).
@export_range(0.0, 6.0) var peso_condicao := 3.0
## Peso somado à nota das assinaturas (fórmula nota_carta e regra 15: +2). 0 = comportamento antigo.
@export_range(0.0, 6.0) var peso_assinatura := 0.0

@export_group("Terreno")
## Chance (por decisão) de usar o terreno: empurrar o alvo para um perigo e se posicionar para isso
## (regra 13: Novato 10%, Duelista 50%, Mestre 90%). 0 = nunca (não consome o sorteio).
@export_range(0.0, 1.0) var chance_terreno := 0.0
## Distância (m) do alvo à borda de um perigo para valer a pena empurrá-lo (regra 16: < 4 m).
@export_range(0.0, 8.0) var distancia_perigo := 4.0
## Peso somado à nota de uma carta que empurra o alvo na direção do perigo.
@export_range(0.0, 6.0) var peso_empurrar_perigo := 3.0
## Tipos de perigo para onde vale empurrar (lava fere; água deixa lento; Perigo.tipo).
@export var perigos_alvo: PackedStringArray = PackedStringArray(["lava", "agua"])

@export_group("Cântico (Vertical Slice, A4)")
## Usa o Cântico quando a luta tem Cântico (AjustesCombate.cantico_habilitado).
@export var usa_cantico := true
## Chance de cantar o Cântico de dano com o alvo no alcance (regra 9: 25%).
@export_range(0.0, 1.0) var chance_cantico_dano := 0.25
## Chance de cantar o Cântico de escudo (regra 9: 35%).
@export_range(0.0, 1.0) var chance_cantico_escudo := 0.35
