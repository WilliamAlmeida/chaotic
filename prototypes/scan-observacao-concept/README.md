<!-- PROTOTYPE - NOT FOR PRODUCTION -->
<!-- Question: escanear por observação (aproximar, provocar, ver os poderes) é divertido ou vira espera? -->
<!-- Date: 2026-11-15 -->

# Protótipo: Scan por observação

**Status:** concluído — PROCEED (ver REPORT.md)

## Hipótese

Se o jogador se aproxima agachado e provoca a criatura (pedra, eco) para fazê-la usar seus poderes,
escanear será tenso e ativo, não espera. Saberemos se ele completa o scan de uma criatura de 2 poderes
em até **90 s** de tentativa ativa e, em 10 minutos, escolhe por conta própria buscar uma versão melhor
da carta (esperar o auge ou provocar até enfurecer) pelo menos uma vez.

**Pressuposto mais arriscado:** o tempo entre "cheguei perto" e "a criatura mostrou o poder" ser vivido
como jogo, não como espera passiva.

## O que tem

- Uma clareira com capim alto (esconderijo agachado), rochas e árvores (cobertura).
- **Brasaurio**: criatura de Brasa, Territorial, favoritos noite + chuva, 2 poderes
  (Rajada de Brasa: incendeia o capim; Investida). Anúncio de 0,6 s antes de cada poder.
- Percepção (medidor ?/!), provocação (pedra, eco de água), habituação, fúria → auge, ferida (20% ao nascer),
  sono de dia.
- Scan: segurar ESCANEAR com a criatura no centro da tela (até 25 m, com linha de visão). Cada poder anunciado
  enquanto você lê é registrado. Com os 2, sai a carta com o estado do momento e as medições.
- Momento fixo, trocado pela tecla T: Noite / Noite com chuva / Dia.
- Controles de toque para jogar no celular.

Fora de propósito: luta, menus, polimento, ciclo de tempo real.

## Como rodar

- No editor: abrir `prototypes/scan-observacao-concept/project.godot` no Godot 4.7 e apertar F5.
- Web: `godot --headless --path prototypes/scan-observacao-concept --export-release "Web" build/index.html`
  e servir a pasta `build/` (qualquer servidor HTTP; o export é sem threads, não precisa de cabeçalhos especiais).

## Descobertas

### Iteração 1 (playtest de 2026-11-15, celular) — não conseguiu escanear
- Exigir **segurar Escanear com a criatura no centro exatamente durante o anúncio de 0,6 s** é impraticável
  (principalmente no toque). Faltou **barra de progresso** e **feedback** das ações (pedra, eco).
- Esperar o poder espontâneo (45–90 s) pareceu longo.
- Câmera: a colisão que aproxima a câmera de obstáculos incomodou ("muita movimentação"); preferiu
  **obstáculos transparentes**.
- Toque: tentou girar a câmera com o dedo esquerdo (o lado esquerdo inteiro era o analógico).
- Mira baixa demais; botões sem explicação.

### Mudanças da iteração 2
- **Scan em 2 passos ("tirar a foto")**: segurar ~1,2 s com a criatura na mira **marca**; depois o scanner
  acompanha sozinho e todo poder usado **com a criatura visível na tela** é registrado. Barra e status no topo.
- Escanear funciona com a criatura em Alerta (atacando ela também usa poderes) — e o jogo diz isso.
- Poder espontâneo a cada 20–35 s (primeiro em 12–20 s); textos de reação sobre a criatura
  (notou / investigando / vai reagir / acostumou / dormindo).
- Pedra com anel de alvo no chão e impacto visível; eco com coluna d'água e texto; recarga nos botões.
- Obstáculos ficam transparentes; só o chão empurra a câmera. Mira a 40% da altura.
- Analógico fixo (só o círculo); arrastar em qualquer outro lugar gira a câmera. Legendas e ajuda (?).

### Iteração 2b (pedido do playtest)
- Segurando ESCANEAR, **arrastar o mesmo dedo gira a câmera** para acompanhar a criatura durante a marcação.
- **Assistência de mira** na marcação: com a criatura até 20° da mira, a câmera puxa suavemente para ela.
- Página com novas tentativas automáticas de download do `.wasm`/`.pck`; servidor local em HTTP/1.1
  (o HTTP/1.0 do Python cortava downloads grandes no Windows).

### Implicação para o GDD do Scan
O scan provavelmente precisa ser **marcar + acompanhar**, não "ler no instante do poder". (A confirmar no playtest da iteração 2.)
