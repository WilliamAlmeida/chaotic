# Testes automatizados

- **Engine**: Godot 4.7.2 (projeto em `prototipo/`)
- **Framework**: gdUnit4 6.2.2 (`prototipo/addons/gdUnit4/`, plugin habilitado no `project.godot`)
- **CI**: `.github/workflows/tests.yml`
- **Instalado em**: 2026-11-16

## Pastas

```
tests/
  unit/           # testes isolados (fórmulas, máquinas de estado, lógica), uma subpasta por sistema
  integration/    # testes entre sistemas
  smoke/          # lista de caminhos críticos do /smoke-check
```

As evidências manuais (capturas de tela e aprovações) ficam em `production/qa/evidence/`, na raiz do repositório.

## Rodar os testes

Na raiz do repositório (é o `commands.test` do `project.yaml`):

```
godot --headless --path prototipo --import
godot --headless --path prototipo -s -d --remote-debug tcp://127.0.0.1:0 res://addons/gdUnit4/bin/GdUnitCmdTool.gd -a res://tests --ignoreHeadlessMode
```

Códigos de saída:
- 0 = todos passaram.
- 100 = alguma falha.
- 101 = todos passaram, mas houve vazamento de nós (é aviso, não falha).
- 105 = um script de teste não compila.

"No test cases found" com saída 0 **não** conta como aprovação.

## Nomes

Arquivo `[sistema]_[funcionalidade]_test.gd`, função `test_[cenario]_[esperado]`.
Exemplo: `combate/energia_escudo_test.gd` → `test_absorver_com_escudo_maior_zera_o_golpe()`.

## Tipo de story → evidência

| Tipo | Evidência | Onde |
|---|---|---|
| Logic | teste automatizado que passa | `tests/unit/[sistema]/` |
| Integration | teste de integração ou playtest documentado | `tests/integration/[sistema]/` |
| Visual/Feel | captura + aprovação | `production/qa/evidence/` |
| UI | captura de cada tela tocada | `production/qa/evidence/` |
| Config/Data | smoke check | `production/qa/smoke-*.md` |
