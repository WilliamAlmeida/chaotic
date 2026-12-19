# Melhorias combinadas (lista viva)

> Lista do que combinamos melhorar, para não se perder entre um compact e outro. Criada em 2026-12-13.
> Regra combinada: **antes de implementar cada item, explicar a proposta e debater com o William.**
> Marque `[x]` quando o item estiver feito e testado, com o commit ao lado.

Ordem combinada: **1. Pendências pequenas → 2. Áudio → 3. Conteúdo do Vertical Slice.**
As demais frentes (scan, luta, técnico) entram depois ou quando surgirem no meio.

## Finalização v1.0 (2026-12-19)

Feita de uma vez, a pedido do William ("melhorar e finalizar o jogo"), por frentes com subagentes. Plano e escopo:
`production/planos/finalizacao-v1.md`.

- [x] Escada da Rede com 6 rivais, final "Campeão da Rede" (estatísticas e créditos), jogo livre, tempo de jogo.
- [x] Bestiário (15 espécies, progresso por região), aberto pela Pausa.
- [x] Opções (som com volume geral, sensibilidade, eixo Y, tela cheia, tremor e flash) na tela inicial e na Pausa.
- [x] Acabamento: nome das cartas da mão em 18 px, câmera da tela inicial sem obstáculo, código morto removido.
- [x] Desempenho medido em 13 cenas (`production/qa/desempenho-2026-12-19.md`), dentro do orçamento do ADR-0008.
- [x] Equilíbrio dos 6 rivais por simulação (`production/qa/balanco/v1-depois.md`).
- [ ] Executável do Windows: falta baixar os modelos de exportação do Godot 4.7.2 (só há os de Web na máquina).
- Fora da v1.0: Rocha e Bosque em cenas próprias (E4/E5), Ressonância, circuitos com chefes, remapear botões,
  som definitivo, Git LFS.

## 1. Pendências pequenas (em andamento)

- [x] **P1. A roda de ecos abre no uso certo.** (`b3a0bee`) *(Decidido: abre no principal; se nenhum eco faz o principal, no alternativo. Fatias que servem ganham faixa verde.)* Mirando num bloqueio, segurar Eco abre a roda já apontando o uso
      de que ele precisa (ex.: espinheiro → Incendiar). Sem bloqueio na mira, abre no eco ativo, como hoje.
- [x] **P2. O portão abre antes do eco chegar.** (`b3a0bee`) *(Estado muda na hora; abrir/tremer e o pilar esperam o voo. Salto e avanço seguem instantâneos.)* O efeito no bloqueio é aplicado no disparo, mas o projétil leva
      uns 0,2 s até o ponto. Aplicar quando o projétil chega (`EfeitoEco.disparar` já devolve o tempo de voo).
- [x] **P3. Ajuda dos atributos com o controle.** (`b3a0bee`) *(Decidido: tooltip flutuante. `DicaFoco` no Fluxo; atributos e Vida recebem foco.)* Hoje a explicação só aparece no tooltip do mouse
      (`treino/barra_atributo.gd`, Acervo). Mostrar quando o item ganha foco pelo controle.
- [x] **P4. Painel de detalhe rola com o analógico direito.** (`b3a0bee`) *(`RolagemAnalogico`; não rola na exploração, onde é a câmera.)* O detalhe do Acervo e o log do Treino só rolam com
      o mouse.
- [x] **P5. Espaço vazio na derrota do Resultado.** (`b3a0bee`) *(Decidido: dica de revanche, pelo motivo do último round e o estilo do rival.)* A área da recompensa fica reservada (layout estável), mas na
      derrota sobra um buraco. Preencher com algo útil.
- [ ] **P6. Teste com o controle Xbox de verdade.** Checklist pronto em `production/qa/checklist-controle-xbox.md`;
      falta o William rodar no PC. O que travar vira item aqui.
- [x] **P7. Avisos da malha de navegação.** *(Decidido: desligar só esse aviso,
      `navigation/3d/warnings/navmesh_edge_merge_errors=false`. São 4 arestas de ~14.700 polígonos que o Godot não
      liga; nenhum ajuste de bake testado zerou (o melhor ficou em 2). Sem efeito visível nas criaturas.)*

## Em debate: regiões como cenas próprias (ideia do William, 2026-12-13)

Hoje Teralume é **uma cena só** (440 m de lado, raio jogável ~186 m) com as 5 regiões dentro; cada região fica com
uns 80–90 m e qualquer mudança mexe no mundo inteiro (uma malha de navegação, um terreno, testes compartilhados).
As criaturas ficam em pontos fixos; o período (dia/noite) só muda sono e auge, **não quem aparece**.

Proposta em discussão:
- Teralume vira o **mapa/hub**; cada região vira **uma cena própria**, maior, com terreno, malha e testes dela.
- **Tabela de aparições por região**: espécie × período (dia, noite, crepúsculo) × clima × chance × pontos.
- Fazer por etapas: decisões no GDD → base comum de região + transição + gravação → **uma região piloto** →
  migrar as outras → tabela de aparições.

Decidido (2026-12-13): **passagens nas bordas + mapa**; regiões de **~250 m** de lado; **piloto nas Cinzas**.
O GDD `design/gdd/fluxo-de-cenas.md` já previa "uma cena por região" e passagens (regras 1 e 9); o protótipo é que
juntou tudo numa cena só.

Ideia do William para o Portal (em debate): sem região aberta ainda, sair do Salão leva normal à região de origem;
depois que o jogador **escaneou em outras regiões**, sair do Salão deixa escolher **ir direto** para uma delas.
Proposta detalhada (**aprovada em 2026-12-13**; destino liberado **só pelo 1º scan concluído** na região):
- Sair do Salão abre o **mapa de Teralume** ("Para onde?"), com o foco na região de origem.
- Uma região vira destino quando o jogador **conclui o 1º scan nela**; a região de origem e a inicial estão sempre
  liberadas. Com só um destino, o mapa é pulado e a saída é direta (como hoje).
- Chega-se sempre no **Portal** da região escolhida.
- Regiões fechadas aparecem apagadas, com "Escaneie uma criatura aqui para viajar direto".
- O mapa mostra, por região: período e clima agora, espécies já escaneadas ali (x de y) e uma pista do que aparece
  em outro horário (ligada à tabela de aparições).

Plano por etapas (E1 base comum → E2 piloto Cinzas → E3 mapa → E4 outras regiões → E5 limpeza):
`production/plano-regioes.md`.

- Futuro: criar espécies diurnas para a Costa das Marés (hoje as três da costa são da noite e dormem de dia).

## 2. Áudio (próxima frente)

- [x] Música por região e para a luta: 6 faixas sintetizadas em `prototipo/audio/musica` (provisórias).
- [ ] Efeitos sonoros e músicas definitivos (os 110 efeitos e as faixas de hoje são sintetizados por código).

## 3. Conteúdo do Vertical Slice

- [x] Cântico (nas lutas; sem GDD próprio)
- [ ] Ressonância
- [x] Bestiário (v1.0)
- [ ] Circuitos da Rede e chefes (v1.0 entregou a escada de 6 rivais e o final; circuitos ficam para depois)

## Outras frentes (depois)

- **Scan por observação:** playtest cronometrado do laço inteiro (meta: scan de 2 poderes em até 90 s; é divertido
  ou vira espera?); recompensa mais forte ao registrar um poder; conferir se as anciãs (só de perto) não frustram.
- **Luta na Rede:** analisar os números de `production/qa/balanco/` e corrigir poderes e confrontos que destoam;
  estilos de IA diferentes por rival.
- **Técnico:** o `.git` tem 374 MB por causa de imagens; Git LFS para as próximas (só com o ok do William, mexe
  na configuração do git).
