# Evidência: laço jogável do Marco A (story luta-com-carta/003)

Data: 2026-11-16 · Godot 4.7.2 (editor/executável, **não** build exportada: só há templates Web instalados).

## Capturas (geradas por `res://ferramentas/capturar_laco.tscn`, sem --headless, 1280x720)
| Etapa | Arquivo |
|---|---|
| Salão no jogo novo | laco-marco-a-01-salao-inicio.webp |
| Região com a barra do scan | laco-marco-a-02-regiao-barra-scan.webp |
| Marcada + 1º poder registrado | laco-marco-a-03-regiao-marcada.webp |
| Carta concluída | laco-marco-a-04-regiao-concluida.webp |
| Nó de saída com o aviso "[E] Voltar ao Salão" | laco-marco-a-05-regiao-no-saida.webp |
| Painel de carta nova | laco-marco-a-06-carta-nova.webp |
| Pasta | laco-marco-a-07-pasta.webp |
| Pré-luta | laco-marco-a-08-pre-luta.webp |
| Luta com a carta escaneada (Tigrana 275/275 contra o Cindravil do Novato) | laco-marco-a-09-luta-carta-escaneada.webp |
| Resultado | laco-marco-a-10-resultado.webp |
| Volta ao Salão (coleção com 1 carta) | laco-marco-a-11-salao-volta.webp |

Na captura 03 a Tigrana aparece acima do chão: a ferramenta a coloca no raio da mira para a foto (não é bug de jogo).

## Atributos mudam o resultado (AC 2)
`atributos_mudam_resultado_test.gd`: Tigrana com Força/Agilidade 5 contra 95 (Mente/Ânimo 50, Energia 265),
10 lutas IA x IA cada contra o Novato, sementes 1000–1009, mesma Pasta:

```
[atributos] Força/Agilidade 5: 0/10 vitórias; Força/Agilidade 95: 10/10 vitórias contra o Novato
[atributos] Energia média que sobrou ao Novato: fraca 73.9, forte 0.0
```

Suíte completa: 242 testes, 0 erros, 0 falhas, 0 órfãos (2026-11-16).

Achado de balanceamento: com Energia 50 (valor de teste antigo) a carta perde 20/20 para o Novato, que tem Energia 265.
A Energia capturada pesa muito; vale observar no playtest se um scan "ruim" deixa a luta impossível.

## Tempos (PC de desenvolvimento, executável do editor, com fades)
- Região -> Salão: 734 ms (≤ 3,0 s) · Entrada na Rede (Pré-luta -> Luta): 736 ms (≤ 3,0 s)
- Quadro médio nos primeiros 420 quadros da luta: 16,66 ms (vsync a 60 Hz; o teto real não foi medido)
- Hardware: AMD Ryzen 5 5600X, NVIDIA GeForce RTX 4060 Ti, 16 GB de RAM
- Draw calls e memória: **NOT ASSESSED** (harness `--medir` fica para o Marco B)

## Desvios
- **Build exportada**: não feita. Não há templates Windows instalados; o playtest roda pelo executável:
  `"C:/Users/willi/Downloads/Godot_v4.7.2-stable_win64.exe/Godot_v4.7.2-stable_win64_console.exe" --path prototipo --windowed --resolution 1280x720`. A medição p95 em build exportada (ADR-0008) continua aberta.
- O critério do AC 2 ganhou desempate (energia que sobra ao Novato) caso as duas cartas empatem em vitórias.
- Ao fechar a janela o driver GL Compatibility imprime "Texture ... leaked" (2 linhas); não afeta o jogo.

## Sign-off
- [ ] Playtest humano (roteiro em `production/qa/playtest-marco-a.md`) — pendente do usuário.
