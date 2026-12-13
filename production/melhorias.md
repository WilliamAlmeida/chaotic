# Melhorias combinadas (lista viva)

> Lista do que combinamos melhorar, para não se perder entre um compact e outro. Criada em 2026-12-13.
> Regra combinada: **antes de implementar cada item, explicar a proposta e debater com o William.**
> Marque `[x]` quando o item estiver feito e testado, com o commit ao lado.

Ordem combinada: **1. Pendências pequenas → 2. Áudio → 3. Conteúdo do Vertical Slice.**
As demais frentes (scan, luta, técnico) entram depois ou quando surgirem no meio.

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
- [ ] **P7. Avisos da malha de navegação.** "Edge errors" ao carregar Teralume (arestas sobrepostas no bake).
      *Tentativa de 2026-12-13: `navigation/3d/merge_rasterizer_cell_scale=0.1` piorou (4 → 54 avisos) e foi
      desfeita. Próximo passo: rebake com outro `cell_size` ou achar quais peças sobrepõem arestas. Baixa
      prioridade; não há sintoma visível.*

## 2. Áudio (próxima frente)

- [ ] Música por região e para a luta (hoje não há música).
- [ ] Efeitos sonoros melhores (hoje são gerados no código).
- [ ] Sistema "Áudio: SFX, música e Cântico" está *Not Started* no `design/gdd/systems-index.md`.

## 3. Conteúdo do Vertical Slice

- [ ] Cântico
- [ ] Ressonância
- [ ] Bestiário
- [ ] Circuitos da Rede e chefes

## Outras frentes (depois)

- **Scan por observação:** playtest cronometrado do laço inteiro (meta: scan de 2 poderes em até 90 s; é divertido
  ou vira espera?); recompensa mais forte ao registrar um poder; conferir se as anciãs (só de perto) não frustram.
- **Luta na Rede:** analisar os números de `production/qa/balanco/` e corrigir poderes e confrontos que destoam;
  estilos de IA diferentes por rival.
- **Técnico:** o `.git` tem 374 MB por causa de imagens; Git LFS para as próximas (só com o ok do William, mexe
  na configuração do git).
