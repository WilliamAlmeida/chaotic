# Tela Rivais: a escada em 3D, na Pausa

*2026-12-22. Pedido do William: tirar a lista antiga da escada da Rede do Salão, pôr no menu do Enter e refazer o
visual.*

- **O que é:** só consulta, ao lado do Bestiário (Salão e Região; não aparece na luta nem no treino). Quem falta, onde
  procurar e como cada um luta. Desafia-se falando com o rival na Arena.
- **Como é:** uma escada no céu com um degrau por rival, cada um mais alto; a Campeã usa a coroa do título na
  cabeça (presa ao osso, `coroa.tscn`). Cada
  rival está na mesma base da Arena (`BaseRival`): selo no vencido, luz dourada no próximo desafio, holograma no
  bloqueado, silhueta no ainda não encontrado. O escolhido dá um passo à frente e reage.
- **Sem texto repetido** (pedido de 2026-12-22): nem contador de vencidos, nem a situação escrita. No vencido, os filetes
  da coluna e o aro do retrato ficam verdes.
- **Coluna** (2026-12-23, mesmo visual da "Para onde?"): foto do Cenário, nome, degrau, criatura com elementos, Cenário,
  como luta e a fala; no desconhecido, "?" no lugar da foto, "???" e a pista de onde procurar. Título em faixa.
- **Animação:** os degraus sobem um depois do outro e a coluna entra da direita; ao trocar de rival, a foto acende e os
  textos deslizam.
- **Entrada:** direcional ou LB/RB andam (as pontas dão a volta), B fecha. Mouse: passar escolhe, rolagem anda.
- **Peças:** `TelaRivais`, `PalcoRivais` (3D) e `PainelRival` em `scripts/ui/rivais/`; cenas em `cenas/ui/rivais/`; o
  palco e o degrau saem de `ferramentas/gerar_escada_rivais.py`. Rival novo: entra sozinho, pela ordem da escada; com
  mais de 6, rever o enquadramento (o teste acusa quem sair da tela).
- **Teste:** `tests/integration/escada/tela_rivais_test.gd`. Capturas: `production/qa/evidence/rivais-*.webp`
  (`ferramentas/capturar_escada.tscn`).
