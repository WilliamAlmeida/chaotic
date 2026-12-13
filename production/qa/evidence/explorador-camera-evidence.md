# Evidência: Explorador, câmera Explorar/Mirar e Região cinza

**Story**: `production/epics/exploracao-e-scan/story-001-explorador-camera-regiao-cinza.md`
**Data**: 2026-11-16 | **Engine**: Godot 4.7.2 (GL Compatibility), janela 1920×1080
**Como gerar de novo**: `godot --path prototipo res://ferramentas/capturar_exploracao.tscn` (sem `--headless`).
A ferramenta abre o jogo pelo `main.tscn`, vai à Região cinza pelo Fluxo e salva as capturas nesta pasta.

| Captura | O que mostra | Medido pela ferramenta |
|---|---|---|
| `explorador-explorar.webp` | Modo Explorar, retículo no visor | distância 5,00 m, FOV 70,0°, visor (960; 432) |
| `explorador-mirar.webp` | Modo Mirar (Mirar segurado), retículo | distância 2,51 m, FOV 55,0°, mesmo giro |
| `camera-colisao-rocha.webp` | Rocha (camada `terreno`) atrás do explorador empurra a câmera | distância 2,25 m (de 5,0) |
| `camera-colisao-fino.webp` | Pilar do grupo `fino` fica semitransparente; a câmera não se move | distância 5,00 m |

Observação do lançamento: na primeira rodada o pilar não ficou transparente, porque `GeometryInstance3D.transparency`
não aparece no renderer Compatibility. A câmera passou a trocar o material por um com alfa (25% de opacidade), e a
segunda rodada mostra o efeito.

Os testes automatizados cobrem o resto: `tests/unit/movimento/`, `tests/unit/camera/` e `tests/integration/exploracao/`.

## Sign-off

- [ ] Lead (sign-off de feel: velocidade, transição Mirar, volta da colisão): **pendente; fazer manualmente**
