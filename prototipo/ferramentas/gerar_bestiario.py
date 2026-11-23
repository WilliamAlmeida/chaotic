# Gera design/conteudo/bestiario.md a partir dos .tres. Rodar na raiz do repositorio: python prototipo/ferramentas/gerar_bestiario.py .
import io
import os
import re
import sys

RAIZ = sys.argv[1]
PROT = os.path.join(RAIZ, "prototipo", "dados")


def ler(c):
    with io.open(c, encoding="utf-8") as f:
        return f.read().replace("\r\n", "\n")


def campo(t, nome, padrao=""):
    m = re.search(r"^%s = (.*)$" % nome, t, re.M)
    return m.group(1).strip() if m else padrao


def lista(v):
    return re.findall(r'"([a-z_]+)"', v)


ELEM = {"brasa": "Brasa", "mare": "Maré", "pedra": "Pedra", "tempestade": "Tempestade"}
ARQ = {"projetil": "Projétil", "area": "Área", "investida": "Investida", "salto": "Salto"}
ATR = {"agilidade": "Agilidade", "forca": "Força", "mente": "Mente", "animo": "Ânimo"}
FAC = {"cinzas": "Clã das Cinzas", "mares": "Marés", "rocha": "Rocha", "areia": "Areia"}
NEVOA = {"nevoa": "névoa"}

# Papel e ideia de cada espécie (texto de design).
PAPEL = {
    "cindravil": ("Rápido", "Corre em volta do alvo e castiga de longe; frágil se for pego."),
    "braseonte": ("Tanque ofensivo", "Anda devagar, aguenta e arremessa quem chega perto."),
    "pirocanto": ("Mago ofensivo", "Golpes lentos que perseguem; recarrega rápido pela Mente alta."),
    "cinzalar": ("Voador de mergulho", "Paira, desce em cima do alvo e volta para o alto."),
    "fumarel": ("Caçador", "Some na fumaça e volta com investida e bote."),
    "velamar": ("Híbrido móvel", "Entra, corta e empurra para sair; não domina nenhum atributo."),
    "abissarca": ("Tanque de controle", "Lento; cada golpe atordoa ou joga o alvo para longe."),
    "nacarim": ("Mago de sustentação", "Projétil que persegue e cura; fraco no corpo a corpo."),
    "talhuno": ("Tanque pesado", "O mais forte e o mais lento; empurrão máximo."),
    "prismolito": ("Mago híbrido", "Tiro reto muito veloz e armadilha que atordoa alvo de Mente baixa."),
    "craguil": ("Híbrido agressivo", "Lasca que persegue e abalo no chão à distância."),
    "sirocal": ("Rápido de alcance", "O mais ágil e o mais frágil; vive de acertar e fugir."),
    "dunamonte": ("Tanque híbrido", "Rola por cima do alvo e prende na areia."),
    "miralume": ("Mago móvel", "Salta por cima e atira um reflexo que persegue."),
    "aerisca": ("Voador de alcance", "Rasante longo e chuva de pedras de longe."),
}
# Uso de terreno / movimento planejado para o Marco B (ainda não está nos dados).
TERRENO = {
    "rajada_de_fagulhas": ("incendiar", ""), "risco_incandescente": ("soprar", "investir"),
    "punho_de_magma": ("quebrar", ""), "erupcao_contida": ("incendiar", ""),
    "estrofe_ardente": ("incendiar", ""), "coro_de_brasas": ("soprar", ""),
    "mergulho_em_brasa": ("incendiar", "planar"), "pena_cadente": ("soprar", ""),
    "garra_cinzenta": ("incendiar", "investir"), "bote_na_fumaca": ("quebrar", "saltar_alto"),
    "corte_de_corrente": ("encharcar", "investir"), "borrifo_em_leque": ("soprar", ""),
    "ancora_viva": ("quebrar", ""), "mare_baixa": ("encharcar", ""),
    "perola_guia": ("encharcar", ""), "concha_ecoante": ("soprar", ""),
    "avanco_do_monolito": ("quebrar", "investir"), "pilar_erguido": ("erguer", ""),
    "feixe_refratado": ("soprar", ""), "prisma_fincado": ("erguer", ""),
    "lasca_veloz": ("quebrar", ""), "abalo_de_placas": ("erguer", ""),
    "dardo_de_siroco": ("soprar", ""), "passo_de_vendaval": ("soprar", "investir"),
    "duna_rolante": ("quebrar", ""), "areia_movedica": ("soprar", ""),
    "miragem_cortante": ("soprar", "saltar_alto"), "reflexo_solar": ("incendiar", ""),
    "rasante": ("soprar", "planar"), "chuva_de_seixos": ("quebrar", ""),
}


def num(v):
    f = float(v)
    return str(int(f)) if f == int(f) else ("%.1f" % f).replace(".", ",")


def poder(pid):
    t = ler(os.path.join(PROT, "poderes", pid + ".tres"))
    d = {"id": pid, "nome": campo(t, "nome").strip('"'), "custo": campo(t, "custo", "1"),
         "arq": campo(t, "arquetipo", '"projetil"').strip('"'), "dano": campo(t, "dano_base", "5.0"),
         "origem": campo(t, "origem", '&"rede"').strip('&"')}
    m = re.search(r"bonus_elemento = .*?\{(.*?)\}", t, re.S)
    d["bonus"] = re.findall(r'"([a-z]+)": (\d+)', m.group(1)) if m else []
    for k in ("velocidade", "tamanho", "recarga_base", "teleguiado", "raio_teleguiado", "alcance", "preparo", "empurrao", "atordoamento"):
        d[k] = float(campo(t, k, "0"))
    d["cond"] = ""
    if "sub_resource" in t:
        tipo = campo(t, "tipo", '"teste"').strip('"')
        atr = ATR[campo(t, "atributo", '"agilidade"').strip('"')]
        ef = campo(t, "efeito", '"dano_extra"').strip('"')
        ev = float(campo(t, "efeito_valor", "0"))
        if tipo == "desafio":
            c = "se sua %s superar a do alvo" % atr
        elif tipo == "teste":
            c = "se sua %s for %s ou mais" % (atr, campo(t, "valor", "0"))
        else:
            c = "se a %s do alvo for menor que %s" % (atr, campo(t, "valor", "0"))
        e = {"dano_extra": "+%s de dano" % num(ev), "atordoar": "atordoa %s s" % num(ev), "empurrar": "arremessa o alvo",
             "cura": "cura %s" % num(ev), "roubar_carga": "alvo perde 1 carga de Cântico"}[ef]
        d["cond"] = c + ": " + e
    return d


def forma(d):
    p = []
    if d["arq"] == "projetil":
        p.append("%s m/s" % num(d["velocidade"]) if d["velocidade"] else "velocidade padrão")
    if d["arq"] == "investida":
        p.append("%s m a %s m/s" % (num(d["alcance"]), num(d["velocidade"])) if d["alcance"] else "investida padrão")
    if d["arq"] == "area":
        r = d["tamanho"] * 2.2 if d["tamanho"] else 4.5
        p.append("raio %s m" % num(round(r, 1)))
        p.append("lançada a %s m" % num(d["alcance"]) if d["alcance"] else "em volta de si")
    if d["arq"] == "salto":
        r = d["tamanho"] * 2.2 if d["tamanho"] else 3.5
        p.append("raio %s m na queda" % num(round(r, 1)))
    if d["teleguiado"]:
        p.append("persegue %s°/s até %s m" % (num(d["teleguiado"]), num(d["raio_teleguiado"])))
    if d["preparo"]:
        p.append("aviso de %s s" % num(d["preparo"]))
    if d["empurrao"]:
        p.append("empurrão %s" % num(d["empurrao"]))
    if d["atordoamento"]:
        p.append("atordoa %s s" % num(d["atordoamento"]))
    return "; ".join(p)


monstros = {}
for arq in sorted(os.listdir(os.path.join(PROT, "monstros"))):
    if not arq.endswith(".tres"):
        continue
    mid = arq[:-5]
    t = ler(os.path.join(PROT, "monstros", arq))
    monstros[mid] = {
        "id": mid, "nome": campo(t, "nome").strip('"'),
        "fac": re.search(r"faccoes/([a-z]+)", t).group(1),
        "agi": campo(t, "agilidade", "50"), "for": campo(t, "forca", "50"), "men": campo(t, "mente", "50"),
        "ani": campo(t, "animo", "50"), "ene": campo(t, "energia", "250"),
        "elem": lista(campo(t, "elementos")), "voa": campo(t, "voa", "false") == "true",
        "passiva": campo(t, "passiva_nome").strip('"'), "passiva_desc": campo(t, "passiva_descricao").strip('"'),
        "per": lista(campo(t, "periodos_favoritos")), "cli": lista(campo(t, "climas_favoritos")),
        "temp": campo(t, "temperamento", '&""').strip('&"'),
        "ass": re.findall(r"res://dados/poderes/([a-z_]+)\.tres", t),
    }

poderes = {a[:-5]: poder(a[:-5]) for a in sorted(os.listdir(os.path.join(PROT, "poderes"))) if a.endswith(".tres")}

s = []
w = s.append
w("# Bestiário e poderes de Teralume")
w("")
w("> Documento de conteúdo (não é GDD de sistema). As tabelas saem dos dados em `prototipo/dados/monstros/` e")
w("> `prototipo/dados/poderes/`, conferidos em 2026-11-22. Os dados mandam: se uma tabela daqui divergir do")
w("> `.tres`, corrija o documento. As regras do sistema estão em `design/gdd/poderes-assinatura.md`,")
w("> `dados-de-cartas.md`, `ia-de-criatura.md` e `tempo-e-clima.md`.")
w("")
w("## Situação")
w("")
w("- **15 espécies**, todas com atributos, passiva, modelo de primitivas, **2 poderes-assinatura**, períodos e climas")
w("  favoritos e temperamento. Até 2026-11-22 só o Fumarel e o Craguil tinham assinaturas; as outras 13 ganharam")
w("  neste dia (26 poderes novos).")
w("- **%d poderes** no catálogo: %d assinaturas (2 por espécie) e %d cartas comuns da Rede (os 24 ataques do" % (
    len(poderes), sum(1 for p in poderes.values() if p["origem"] != "rede"), sum(1 for p in poderes.values() if p["origem"] == "rede")))
w("  protótipo, sem dono). Isso fecha a pergunta em aberto do `poderes-assinatura.md`: as assinaturas são poderes")
w("  **novos**, e os 24 antigos ficam como cartas comuns.")
w("- **No mundo**, as 15 espécies aparecem em Teralume, cada uma na região da sua facção (28 criaturas; ver")
w("  `mundo-de-teralume.md`). Todas também podem ser testadas na Sala de Treino (luta e \"Criatura no mundo\").")
w("")
w("## Como ler uma assinatura")
w("")
w("- **1ª assinatura** fica no E / LT; a **2ª** no F / L3, com recarga ×1,5 (`poderes-assinatura.md`, regra 9).")
w("- **Recarga** na tabela = recarga base (×1,5 na 2ª), **antes** do desconto da Mente (`recarga_poder`).")
w("- **Dano** = base + bônus do elemento (só se o monstro tem o elemento) + bônus do Local.")
w("- **Custo** vale quando o poder entra no deck de **outra** espécie (orçamento 20).")
w("- A coluna **Terreno / movimento** é o plano para o Marco B (`poderes-assinatura.md`, regras 5 a 7). Hoje o campo")
w("  `efeito_terreno` está vazio em todos os poderes: na luta só o uso de combate existe.")
w("")

ORDEM_FAC = ["cinzas", "mares", "rocha", "areia"]
for fac in ORDEM_FAC:
    w("## %s" % FAC[fac])
    w("")
    w("| Espécie | Papel | Elementos | AGI | FOR | MEN | ÂNI | Energia | Temperamento | Período | Clima |")
    w("|---|---|---|---|---|---|---|---|---|---|---|")
    do_fac = [m for m in monstros.values() if m["fac"] == fac]
    for m in do_fac:
        w("| **%s**%s | %s | %s | %s | %s | %s | %s | %s | %s | %s | %s |" % (
            m["nome"], " (voa)" if m["voa"] else "", PAPEL[m["id"]][0], ", ".join(ELEM[e] for e in m["elem"]),
            m["agi"], m["for"], m["men"], m["ani"], m["ene"], m["temp"].capitalize(),
            ", ".join(m["per"]), ", ".join(NEVOA.get(c, c) for c in m["cli"])))
    w("")
    for m in do_fac:
        w("### %s" % m["nome"])
        w("")
        w("%s **Passiva, %s:** %s" % (PAPEL[m["id"]][1], m["passiva"], m["passiva_desc"]))
        w("")
        w("| Tecla | Assinatura | Tipo | Dano | Recarga | Custo | Forma | Condição | Terreno / movimento (Marco B) |")
        w("|---|---|---|---|---|---|---|---|---|")
        for i, pid in enumerate(m["ass"][:2]):
            d = poderes[pid]
            rec = d["recarga_base"] if d["recarga_base"] else 9.0
            if i == 1:
                rec *= 1.5
            dano = num(d["dano"]) + "".join(" (+%s %s)" % (b, ELEM[e]) for e, b in d["bonus"])
            ter, mov = TERRENO.get(pid, ("", ""))
            w("| %s | **%s** | %s | %s | %s s | %s | %s | %s | %s |" % (
                "E" if i == 0 else "F", d["nome"], ARQ[d["arq"]], dano, num(rec), d["custo"], forma(d),
                d["cond"] or "—", ter + (" / " + mov if mov else "")))
        w("")

w("## Cartas comuns da Rede")
w("")
w("Sem espécie dona. As três de custo 0 são o kit inicial; as outras ainda não têm forma de entrar na coleção")
w("(ver Perguntas em aberto).")
w("")
w("| Poder | Tipo | Dano | Custo | Forma | Condição |")
w("|---|---|---|---|---|---|")
for d in sorted((p for p in poderes.values() if p["origem"] == "rede"), key=lambda p: (int(p["custo"]), p["nome"])):
    dano = num(d["dano"]) + "".join(" (+%s %s)" % (b, ELEM[e]) for e, b in d["bonus"])
    w("| %s | %s | %s | %s | %s | %s |" % (d["nome"], ARQ[d["arq"]], dano, d["custo"], forma(d), d["cond"] or "—"))
w("")
w("## Escada de NPCs e assinaturas")
w("")
w("`NpcDados.assinaturas_max` diz quantas assinaturas do monstro o NPC usa: **Novato 0, Duelista 1, Mestre 2**.")
w("O Novato luta com um Cindravil e continua só com as cartas do deck, como no playtest do Marco A: as assinaturas")
w("novas do Cindravil não deixaram a luta mais difícil. Na Sala de Treino a IA usa as duas, para dar para testar.")
w("")
w("## Critérios usados nos números")
w("")
ASS = [p for p in poderes.values() if p["origem"] != "rede"]


def faixa(valores):
    return "%s a %s" % (num(min(valores)), num(max(valores)))


w("- **Os números passaram pelo simulador** `prototipo/ferramentas/simular_balanco.tscn` (2026-11-22): lutas IA x IA")
w("  com o código real da luta, cada espécie contra cada outra nos dois lados, 4 sementes por lado (840 lutas), deck")
w("  sugerido, sem equipamento nem Cântico, na Central da Rede. Meta: toda espécie entre 40% e 60% de vitória. O")
w("  método, as taxas antes e depois e cada mudança estão em `production/qa/balanceamento-2026-11-22.md`.")
w("- Faixas finais das 30 assinaturas: dano base %s, bônus de elemento %s, recarga base %s s, custo %s." % (
    faixa([float(p["dano"]) for p in ASS]), faixa([float(b) for p in ASS for _, b in p["bonus"]]),
    faixa([p["recarga_base"] or 9.0 for p in ASS]), faixa([float(p["custo"]) for p in ASS])))
w("- Rápidos (Agilidade 84+): dano menor, recarga curta, golpe veloz ou que persegue pouco.")
w("- Tanques (Força 82+): dano alto, aviso mais longo (dá para esquivar), empurrão ou atordoamento. No simulador os")
w("  tanques perdiam quase tudo para os rápidos; as assinaturas deles ganharam dano, alcance e um pouco de perseguição.")
w("- Magos (Mente 90+): condição ligada à Mente e projéteis lentos que perseguem muito.")
w("- Cada espécie tem dois arquétipos diferentes, e os bônus de elemento batem com os elementos dela.")
w("- IA contra IA não é jogador contra IA: o ajuste fino ainda pede playtest na Sala de Treino.")
w("")

w("## Perguntas em aberto")
w("")
w("| Pergunta | Dono | Resolver até |")
w("|---|---|---|")
w("| Como as 21 cartas comuns (fora o kit) entram na coleção? Proposta: prêmio da escada de NPCs (o NPC vencido entrega 2 cartas do deck dele). | William | Antes do Marco B |")
w("| ~~Em que região cada espécie aparece?~~ **Resolvida em 2026-11-22**: cada espécie mora na região da sua facção em Teralume (`mundo-de-teralume.md`). | William + level design | Feito |")
w("| Fumarel e Craguil usam os climas `seco` e `nublado`, que não existem no `tempo-e-clima.md` (limpo, chuva, névoa, vento, calor). Trocar quando o relógio do mundo entrar. | Claude | Marco B |")
w("| Os efeitos de terreno e movimento da tabela valem como plano? Faltam os dados (`efeito_terreno`) e o cenário que reage. | William | Marco B |")
w("| O visual de cada assinatura ainda é o do arquétipo com a cor do elemento. Cada uma merece efeito próprio? | William | Vertical Slice |")
w("")

destino = os.path.join(RAIZ, "design", "conteudo")
os.makedirs(destino, exist_ok=True)
with io.open(os.path.join(destino, "bestiario.md"), "w", encoding="utf-8", newline="\n") as f:
    f.write("\n".join(s))
print("linhas:", len(s))
