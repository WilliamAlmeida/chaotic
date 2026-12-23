# Tira print de todas as interfaces do jogo, sem abrir o jogo à mão.
# Cada grupo roda uma ferramenta capturar_*.tscn com janela (o renderer precisa dela) e grava numa subpasta de
# prototipo/capturas/interfaces/. No fim, monta indice.html com todas as imagens numeradas, para comentar por número.
#
# Uso (PowerShell, de qualquer pasta):
#   .\prototipo\ferramentas\capturar_interfaces.ps1                 # todos os grupos
#   .\prototipo\ferramentas\capturar_interfaces.ps1 -So acervo,pausa # só alguns grupos
#   .\prototipo\ferramentas\capturar_interfaces.ps1 -Listar          # mostra os grupos e sai
#   .\prototipo\ferramentas\capturar_interfaces.ps1 -Completo        # guarda também os repetidos (720p, recortes...)
# A galeria mostra cada tela uma vez: os prints que repetem outro grupo ou outro tamanho saem pela lista x do grupo.
# Outro executável do Godot: -Godot C:\caminho\godot.exe (ou a variável de ambiente GODOT).
# Janelas do Godot abrem e fecham sozinhas durante a captura; não mexa nelas.

param(
	[string[]]$So = @(),
	[switch]$Listar,
	[switch]$Completo,
	[string]$Godot = $(if ($env:GODOT) { $env:GODOT } else {
		"C:\Users\willi\Downloads\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe" }),
	[int]$LimiteSegundos = 240
)

$ErrorActionPreference = "Stop"
# Com -File, "-So a,b" chega como um texto só: separa nas vírgulas.
$So = @($So | ForEach-Object { $_ -split "," } | Where-Object { $_ -ne "" })
$projeto = Split-Path -Parent $PSScriptRoot
$saida = Join-Path $projeto "capturas\interfaces"

# nome do grupo, cena, argumentos antes da cena, argumentos depois de "--" ({p} = pasta do grupo) e, em x, os
# prints que não entram na galeria (nome sem a extensão, aceita *).
$grupos = @(
	@{ n = "01-tela-inicial";   c = "capturar_pausa";         a = @();                              d = @("--modo=inicial", "--tam=1920x1080", "--prefixo=", "--saida={p}") },
	@{ n = "02-pausa-opcoes";   c = "capturar_pausa";         a = @();                              d = @("--modo=pausa", "--tam=1920x1080", "--prefixo=", "--saida={p}") },
	@{ n = "03-salvar";         c = "capturar_salvar";        a = @();                              d = @("--saida={p}"); x = @("salvar-continuar") },
	@{ n = "04-guia-controles"; c = "capturar_guia";          a = @();                              d = @("--saida={p}") },
	@{ n = "05-avisos-salao";   c = "capturar_avisos_salao";  a = @();                              d = @("--saida={p}") },
	@{ n = "06-acervo";         c = "capturar_ui_v2";         a = @("--resolution", "1920x1080");   d = @("--pasta={p}", "--sufixo=1080"); x = @("acervo-v4-pre-luta*") },
	@{ n = "07-dicas-acervo";   c = "capturar_dicas_acervo";  a = @();                              d = @("--pasta={p}", "--prefixo=dicas"); x = @("dicas-preparacao-deck-curto", "dicas-preparacao-pronta*") },
	@{ n = "08-treino";         c = "capturar_treino";        a = @();                              d = @("--saida={p}"); x = @("*-config-720", "*-config-opcoes-720", "*-luta-log-720") },
	@{ n = "09-treino-etapas";  c = "capturar_treino_etapas"; a = @("--resolution", "1920x1080");   d = @("--saida={p}") },
	@{ n = "10-bestiario";      c = "capturar_bestiario";     a = @();                              d = @("--saida={p}"); x = @("*-720") },
	@{ n = "11-mapa";           c = "capturar_mapa";          a = @("--resolution", "1920x1080");   d = @("--saida={p}") },
	@{ n = "12-hud-regiao";     c = "capturar_hud_regiao";    a = @();                              d = @("--saida={p}") },
	@{ n = "13-portal";         c = "capturar_portal";        a = @();                              d = @("--saida={p}") },
	@{ n = "14-escada-rivais";  c = "capturar_escada";        a = @();                              d = @("--saida={p}"); x = @("rivais-0-menu") },
	@{ n = "15-telas-rivais";   c = "capturar_rivais_telas";  a = @();                              d = @("--prefixo=telas", "--so=salao", "--saida={p}") },
	@{ n = "16-hud-luta";       c = "capturar_hud_luta";      a = @();                              d = @("--saida={p}"); x = @("hud-luta-atual", "hud-luta-base-sem-hud") },
	@{ n = "17-cartas";         c = "capturar_cartas";        a = @();                              d = @("--saida={p}"); x = @("*-720", "*-recorte") },
	@{ n = "18-nomes-cartas";   c = "capturar_nomes_cartas";  a = @();                              d = @("--saida={p}") },
	@{ n = "19-resultado";      c = "capturar_resultado";     a = @();                              d = @("--saida={p}") },
	@{ n = "20-final";          c = "capturar_final";         a = @();                              d = @("--saida={p}"); x = @("v1-f1-escada-*", "v1-f1-final-campeao-controle") },
	@{ n = "22-carta-nova";     c = "capturar_carta_nova";    a = @();                              d = @("--saida={p}") },
	@{ n = "23-chegada-portal"; c = "capturar_chegada_portal"; a = @("--windowed", "--resolution", "1280x720"); d = @("--saida={p}"); x = @("*-012", "*-024", "*-048", "*-060") },
	@{ n = "24-cenarios";       c = "capturar_surpresas";     a = @("--windowed", "--resolution", "1920x1080"); d = @("--saida={p}") },
	@{ n = "25-preparacao";     c = "capturar_preparacao";    a = @("--windowed", "--resolution", "1920x1080"); d = @("--saida={p}"); x = @("preparacao-volta") }
)

if ($Listar) {
	$grupos | ForEach-Object { "{0}  ({1}.tscn)" -f $_.n, $_.c }
	return
}
if (-not (Test-Path $Godot)) { throw "Godot não encontrado em $Godot (use -Godot ou a variável GODOT)." }

$escolhidos = $grupos | Where-Object {
	$nome = $_.n
	$So.Count -eq 0 -or ($So | Where-Object { $nome -like "*$_*" })
}
New-Item -ItemType Directory -Force $saida | Out-Null
$log = Join-Path $saida "captura.log"
"Captura de interfaces - $(Get-Date -Format 'yyyy-MM-dd HH:mm')" | Out-File $log -Encoding utf8

foreach ($g in $escolhidos) {
	$pasta = Join-Path $saida $g.n
	if (Test-Path $pasta) { Get-ChildItem $pasta -File | Remove-Item -Force }
	New-Item -ItemType Directory -Force $pasta | Out-Null
	$pastaGodot = $pasta -replace '\\', '/'
	$argumentos = @("--path", $projeto) + $g.a + @("res://ferramentas/$($g.c).tscn", "--") +
		($g.d | ForEach-Object { $_ -replace '\{p\}', $pastaGodot })
	Write-Host ("[{0}] {1} ..." -f (Get-Date -Format HH:mm:ss), $g.n) -NoNewline
	$saidaTxt = Join-Path $env:TEMP "captura_interfaces_$($g.n).txt"
	$p = Start-Process -FilePath $Godot -ArgumentList $argumentos -PassThru -WindowStyle Normal `
		-RedirectStandardOutput $saidaTxt -RedirectStandardError "$saidaTxt.err"
	if (-not $p.WaitForExit($LimiteSegundos * 1000)) {
		$p.Kill()
		Write-Host " passou de $LimiteSegundos s, interrompido" -ForegroundColor Yellow
	}
	$n = (Get-ChildItem $pasta -File -Include *.webp, *.png -Recurse).Count
	$cor = if ($n -gt 0) { "Green" } else { "Red" }
	Write-Host " $n imagem(ns)" -ForegroundColor $cor
	"== $($g.n): $n imagem(ns), antes de tirar os repetidos" | Out-File $log -Append -Encoding utf8
	Get-Content $saidaTxt, "$saidaTxt.err" -ErrorAction SilentlyContinue |
		Where-Object { $_ -match 'ERROR|SCRIPT ERROR' } | Out-File $log -Append -Encoding utf8
}

# Tira os repetidos.
if (-not $Completo) {
	foreach ($g in $grupos | Where-Object { $_.x }) {
		$pasta = Join-Path $saida $g.n
		if (-not (Test-Path $pasta)) { continue }
		foreach ($img in Get-ChildItem $pasta -File) {
			if ($g.x | Where-Object { $img.BaseName -like $_ }) { Remove-Item -LiteralPath $img.FullName -Force }
		}
	}
}

# Índice: todas as imagens numeradas, na ordem dos grupos (pasta de grupo que não existe mais fica de fora).
$html = New-Object System.Text.StringBuilder
[void]$html.Append(@"
<!DOCTYPE html><html lang="pt-BR"><head><meta charset="utf-8"><title>Interfaces - Ecos de Aetheris</title>
<style>body{background:#11141c;color:#eee;font-family:Segoe UI,sans-serif;margin:24px}
h2{color:#e8b75a;border-bottom:1px solid #7a5a22;padding-bottom:4px;margin-top:36px}
.grade{display:grid;grid-template-columns:repeat(auto-fill,minmax(480px,1fr));gap:16px}
figure{margin:0;background:#1b2130;padding:8px;border-radius:6px}figure img{width:100%;display:block;cursor:zoom-in}
figcaption{margin-top:6px;font-size:14px}figcaption b{color:#ffe3a0;font-size:18px;margin-right:8px}</style></head><body>
<h1>Interfaces - $(Get-Date -Format 'dd/MM/yyyy HH:mm')</h1><p>Comente pelo número da imagem.</p>
"@)
$numero = 0
$lista = @()
foreach ($dir in Get-ChildItem $saida -Directory | Where-Object { $grupos.n -contains $_.Name } | Sort-Object Name) {
	$imgs = Get-ChildItem $dir.FullName -File | Where-Object { $_.Extension -in ".webp", ".png" } | Sort-Object Name
	if ($imgs.Count -eq 0) { continue }
	[void]$html.Append("<h2>$($dir.Name)</h2><div class='grade'>")
	foreach ($img in $imgs) {
		$numero++
		$rel = "$($dir.Name)/$($img.Name)"
		$lista += "$numero`t$rel"
		[void]$html.Append("<figure><a href='$rel' target='_blank'><img src='$rel' loading='lazy'></a>")
		[void]$html.Append("<figcaption><b>$numero</b>$($img.BaseName)</figcaption></figure>")
	}
	[void]$html.Append("</div>")
}
[void]$html.Append("</body></html>")
$indice = Join-Path $saida "indice.html"
[System.IO.File]::WriteAllText($indice, $html.ToString(), (New-Object System.Text.UTF8Encoding $false))
$lista | Out-File (Join-Path $saida "lista.txt") -Encoding utf8
Write-Host "`n$numero imagens. Abra: $indice" -ForegroundColor Cyan
