# Tela "Para onde?": ilhas em volta do portal

*2026-12-22. Pedido do William, que não gostava da fila de cartões. Aprovada depois do protótipo e já no jogo.*

- **Como é:** a mesa do Observatório vista de perto. O portal gira no meio e cada região é uma ilha 3D ligada a ele por
  um fio de luz. A escolhida sobe, cresce e ganha o anel ciano; a travada fica na sombra com cadeado; "Você veio daqui"
  é uma etiqueta dourada. À direita, o painel só da região escolhida.
- **Imagens do Gemini** (`tela-para-onde-gemini-1.jpg` e `-2.jpg`): só referência. Uma arte única do mapa teria de ser
  refeita a cada região nova; por isso cada região é uma peça separada.
- **Entrada:** direcional vai para a ilha naquela direção, LB/RB passam uma a uma, A viaja, B volta. Mouse: passar pela
  ilha ou pela placa escolhe, clicar viaja, a rolagem passa uma a uma.
- **Muitas regiões:** até 7 a roda fica parada; acima disso ela gira e traz a escolhida para a frente, e no mouse o 1º
  clique traz a ilha e o 2º viaja. Ver `production/qa/evidence/para-onde-proto-4-dez-girando.webp`.

## Região nova

1. Uma função em `prototipo/ferramentas/gerar_ilhas_mapa.py` (raio ~1, chão em y = 0) e gerar.
2. O campo `ilha` do `dados/regioes/<id>.tres` com a cena gerada.
3. O id em `MapaDestinos.ORDEM` (o lugar na roda). O teste cobra que toda região de `RegrasViagem.REGIOES` esteja lá.

## Peças

`MapaDestinos` (tela e entrada), `RodaIlhas` (mundo 3D, `roda_ilhas.tscn`), `PlacasIlhas` (nomes), `PainelDestino`.
Teste: `tests/integration/ui/mapa_destinos_test.gd`. Capturas: `production/qa/evidence/mapa-para-onde-*.webp`.
Custo em 1080p nesta máquina: 2,6 ms por quadro (o Salão, 3,0 ms; ele não é desenhado enquanto a tela está aberta).
