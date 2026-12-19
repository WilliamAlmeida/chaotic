# Gera os VisualPoder das skills: prototipo/dados/visuais/<id_do_poder>.tres, um por poder, a partir da tabela T.
# ATENÇÃO: regrava os 54 arquivos (ou só os ids passados) e sobrescreve qualquer edição feita à mão nos .tres;
# mude a tabela aqui e rode de novo. O `elemento` (camada comum do AssinaturaElemento) sai do próprio poder
# (primeira chave de bonus_elemento em dados/poderes); EXTRA aceita assinatura (0 a 1,5) e marca_elemento (False). Os nomes aceitos em cada campo estão em scripts/recursos/visual_poder.gd e
# scripts/efeitos/efeito_poder.gd.
# Rodar (na raiz do repositório):
#   python prototipo/ferramentas/gerar_visuais.py              -> regrava os 54
#   python prototipo/ferramentas/gerar_visuais.py rasante ...  -> só esses ids
import os, sys
PASTA = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "dados", "visuais")
# id: corpo, c1, c2, rastro, larg, dur, aviso, impacto, part, tipo_part, onda, marca, dmarca, corpo_lut, escala, mt, mp, ti
T = {
 # Cinzas
 "punho_de_magma":     ("punho","#ff6a1a","#ffd23a","fita",0.9,0.35,"chamas","punho",20,"brasa",False,"rachaduras",3.0,"chamas",1.0,1.6,1.4,0.08),
 "erupcao_contida":    ("nenhum","#ff3d00","#ffd23a","nenhum",0.3,0.3,"chamas","erupcao",10,"fumaca",True,"queimado",3.0,"chamas",1.0,1.5,1.2,0.15),
 "rajada_de_fagulhas": ("fagulhas","#ffa020","#ff4a10","fagulhas",0.25,0.25,"setas","leque_fagulhas",0,"fagulha",False,"nenhuma",0.0,"fantasma",1.3,1.0,1.0,0.0),
 "risco_incandescente":("nenhum","#fff3a0","#3fc8f0","raio",0.6,0.3,"setas","risco",0,"fagulha",False,"nenhuma",0.0,"raio",1.0,1.2,1.2,0.0),
 "mergulho_em_brasa":  ("cometa","#ff5a2a","#ffcf4a","fita",1.0,0.4,"chamas","cratera_brasa",0,"brasa",True,"queimado",2.5,"brasas",1.0,1.3,1.2,0.1),
 "pena_cadente":       ("pena","#f4efe6","#ff8a3a","penas",0.3,0.4,"setas","penas",0,"pena",False,"nenhuma",0.0,"fantasma",1.5,1.0,1.0,0.0),
 "garra_cinzenta":     ("garra","#5c5560","#ff7a2a","fita",0.7,0.35,"fumaca","garra",8,"brasa",False,"nenhuma",0.0,"fumaca",1.3,1.2,1.2,0.0),
 "bote_na_fumaca":     ("nenhum","#3d3540","#d08a3c","fita",1.2,0.45,"fumaca","nuvem_fumaca",0,"fumaca",True,"rachaduras",2.0,"fumaca",1.0,1.3,1.2,0.12),
 "estrofe_ardente":    ("nota","#ff7a1a","#ffe07a","pauta",0.3,0.6,"pauta","acorde",10,"brasa",False,"nenhuma",0.0,"fantasma",1.3,1.0,1.0,0.0),
 "coro_de_brasas":     ("brasas","#ff9030","#3fc8f0","nenhum",0.3,0.3,"pauta","coro",0,"brasa",False,"queimado",1.5,"fantasma",1.0,1.1,1.0,0.06),
 # Mares
 "ancora_viva":        ("ancora","#2f7fe0","#bfe6ff","fita",0.8,0.4,"ondas","ancora",0,"gota",True,"molhado",2.5,"agua",1.0,1.5,1.3,0.18),
 "mare_baixa":         ("nenhum","#3a9ad0","#e8d0a0","nenhum",0.3,0.3,"ondas","mare",0,"gota",False,"molhado",3.0,"agua",1.0,1.2,1.0,0.06),
 "perola_guia":        ("perola","#f4f0ff","#2f7fe0","espiral",0.22,0.5,"ondas","perola",0,"bolha",False,"nenhuma",0.0,"fantasma",1.2,1.0,1.0,0.0),
 "concha_ecoante":     ("concha","#ffc6dc","#3fc8f0","nenhum",0.3,0.3,"ondas","eco",0,"bolha",False,"molhado",1.5,"fantasma",1.0,1.0,1.1,0.0),
 "corte_de_corrente":  ("lamina_agua","#1fb0e0","#e8fbff","chao",1.2,0.5,"ondas","corte_agua",0,"gota",False,"molhado",1.5,"agua",1.0,1.0,1.0,0.0),
 "borrifo_em_leque":   ("nenhum","#6fd8ff","#2f7fe0","nenhum",0.3,0.3,"ondas","leque",0,"gota",False,"molhado",1.5,"agua",1.0,1.0,1.0,0.0),
 # Rocha
 "lasca_veloz":        ("lasca","#a0582a","#3a2414","poeira",0.32,0.3,"setas","lasca_cravada",0,"lasca",False,"rachaduras",1.0,"pedra",1.3,1.0,1.0,0.0),
 "abalo_de_placas":    ("nenhum","#9a6030","#4a2c14","nenhum",0.3,0.3,"placas","placas",0,"seixo",True,"rachaduras",2.0,"pedra",1.0,1.3,1.1,0.14),
 "feixe_refratado":    ("feixe","#ffffff","#3fc8f0","prisma",0.18,0.25,"setas","refracao",0,"cristal",False,"nenhuma",0.0,"cristal",1.0,1.0,1.0,0.0),
 "prisma_fincado":     ("nenhum","#b8f0ff","#a060ff","nenhum",0.3,0.3,"runa","prisma",0,"cristal",True,"runa",1.5,"cristal",1.0,1.1,1.2,0.05),
 "avanco_do_monolito": ("monolito","#6a5a50","#e07a20","chao",1.6,0.6,"placas","monolito",0,"seixo",False,"rachaduras",2.5,"pedra",1.0,1.8,1.5,0.12),
 "pilar_erguido":      ("nenhum","#9a6a44","#3a2414","nenhum",0.3,0.3,"rachaduras","pilar",0,"seixo",True,"rachaduras",2.0,"pedra",1.0,1.4,1.3,0.1),
 # Areia
 "rasante":            ("nenhum","#bff0ff","#3fc8f0","vento",0.6,0.7,"espiral","rajada",0,"pena",False,"nenhuma",0.0,"vento",1.0,1.0,1.0,0.0),
 "chuva_de_seixos":    ("seixos","#8a5a30","#3a2414","nenhum",0.3,0.3,"alvo","chuva_seixos",0,"seixo",False,"rachaduras",1.2,"pedra",1.0,1.1,1.0,0.08),
 "duna_rolante":       ("duna","#c07020","#5a3410","chao",1.6,0.8,"fumaca","duna",0,"areia",False,"nenhuma",0.0,"areia",1.0,1.3,1.1,0.0),
 "areia_movedica":     ("nenhum","#b86a20","#4a2a10","nenhum",0.3,0.3,"espiral","redemoinho",0,"areia",False,"espiral",1.6,"areia",1.0,1.0,1.2,0.0),
 "miragem_cortante":   ("nenhum","#7ff0ff","#ff70d0","espiral",0.5,0.4,"alvo","corte_cruzado",0,"cristal",False,"nenhuma",0.0,"miragem",1.0,1.0,1.1,0.0),
 "reflexo_solar":      ("sol","#ffd23a","#ff7a1a","brilhos",0.35,0.35,"setas","clarao_solar",0,"cristal",False,"nenhuma",0.0,"fantasma",1.0,1.0,1.0,0.0),
 "dardo_de_siroco":    ("dardo","#9fe8ff","#a06020","redemoinho",0.24,0.35,"espiral","dardo",0,"areia",False,"nenhuma",0.0,"vento",1.5,1.0,1.0,0.0),
 "passo_de_vendaval":  ("nenhum","#e8f4ff","#8a5020","vendaval",0.5,0.45,"espiral","vendaval",0,"areia",False,"nenhuma",0.0,"vendaval",1.0,1.1,1.0,0.0),
 # Cartas comuns
 "cinza_agulha":       ("agulha","#ff5a2a","#4a4048","fumaca",0.28,0.4,"setas","agulha",0,"brasa",False,"nenhuma",0.0,"fantasma",1.2,1.0,1.0,0.0),
 "gota_ressonante":    ("gota","#2f7fe0","#bfe6ff","nenhum",0.3,0.3,"ondas","gota",0,"gota",False,"molhado",1.5,"agua",1.0,1.0,1.0,0.0),
 "seixo_retorno":      ("rocha_orbital","#c07a30","#4a2c14","chao",1.0,0.4,"placas","talho",0,"seixo",False,"nenhuma",0.0,"pedra",1.0,1.0,1.0,0.0),
 "agulha_siroco":      ("lamina","#3fc8f0","#e8fbff","vento",0.34,0.35,"espiral","corte_vento",0,"fagulha",False,"nenhuma",0.0,"vento",1.4,1.0,1.0,0.0),
 "centelha_lance":     ("centelha","#ff5a2a","#ffd060","fagulhas",0.3,0.25,"setas","centelha",0,"fagulha",False,"nenhuma",0.0,"chamas",1.2,1.0,1.0,0.0),
 "estilhaco_basaltico":("estilhaco","#4a4048","#d08a3c","poeira",0.25,0.3,"placas","estilhacos",0,"lasca",False,"nenhuma",0.0,"pedra",1.0,1.0,1.0,0.0),
 "jato_laminar":       ("jato","#2f7fe0","#e8fbff","gotas",0.3,0.3,"ondas","respingo",0,"gota",False,"nenhuma",0.0,"agua",1.4,1.0,1.0,0.0),
 "lanca_vidro":        ("lanca","#c8f4ff","#d08a3c","brilhos",0.28,0.35,"setas","vidro",0,"cristal",False,"nenhuma",0.0,"cristal",1.0,1.0,1.1,0.0),
 "passo_duna":         ("nenhum","#c08030","#5a3410","chao",1.0,0.4,"fumaca","poeira",8,"areia",False,"nenhuma",0.0,"areia",1.0,1.0,1.0,0.0),
 "anel_prismatico":    ("nenhum","#b8f0ff","#d08a3c","nenhum",0.3,0.3,"runa","anel_cristais",12,"cristal",False,"nenhuma",0.0,"cristal",1.0,1.0,1.0,0.0),
 "arco_cinereo":       ("nenhum","#ff5a2a","#5c5560","nenhum",0.3,0.3,"chamas","arco_cinereo",0,"brasa",False,"queimado",1.2,"chamas",1.0,1.0,1.0,0.0),
 "ariete_espuma":      ("espuma","#2f7fe0","#ffffff","fita",0.9,0.3,"ondas","espuma",0,"bolha",False,"nenhuma",0.0,"espuma",1.3,1.0,1.0,0.0),
 "muralha_marcha":     ("muralha","#a08060","#d08a3c","chao",1.6,0.5,"placas","muralha",0,"seixo",False,"rachaduras",1.5,"pedra",1.4,1.3,1.1,0.06),
 "onda_reversa":       ("nenhum","#2f7fe0","#9fd4ff","nenhum",0.3,0.3,"ondas","onda_reversa",0,"gota",False,"molhado",1.5,"agua",1.0,1.0,1.0,0.0),
 "poco_seco":          ("nenhum","#8a5a30","#c09060","nenhum",0.3,0.3,"fumaca","poco",0,"areia",False,"nenhuma",0.0,"pedra",1.0,1.0,1.0,0.0),
 "pulso_carvao":       ("nenhum","#ff5a2a","#ffb38a","nenhum",0.3,0.3,"chamas","pulso_carvao",0,"brasa",False,"queimado",1.2,"chamas",1.0,1.0,1.0,0.0),
 "colapso_raso":       ("nenhum","#6a4a30","#c09060","nenhum",0.3,0.3,"rachaduras","colapso",0,"seixo",False,"rachaduras",2.0,"pedra",1.0,1.2,1.1,0.1),
 "circulo_nacar":      ("nenhum","#ffd6f0","#9fd4ff","nenhum",0.3,0.3,"ondas","nacar",0,"bolha",False,"nenhuma",0.0,"agua",1.0,1.0,1.0,0.0),
 "frente_arenosa":     ("nenhum","#c08030","#3fc8f0","nenhum",0.3,0.3,"espiral","frente_arenosa",0,"areia",False,"nenhuma",0.0,"areia",1.0,1.0,1.0,0.0),
 "investida_fornalha": ("nenhum","#ff5a2a","#ffd23a","fita",1.0,0.35,"chamas","fornalha",0,"brasa",False,"queimado",1.0,"chamas",1.0,1.2,1.1,0.0),
 "salto_miragem":      ("nenhum","#7ff0ff","#ffd060","espiral",0.4,0.3,"alvo","miragem_leve",12,"cristal",False,"nenhuma",0.0,"miragem",1.3,1.0,1.0,0.0),
 "martelo_orbital":    ("rocha_orbital","#b08060","#f0c890","fita",0.6,0.3,"placas","martelo",0,"seixo",False,"rachaduras",2.0,"pedra",1.0,1.3,1.2,0.12),
 "mergulho_abissal":   ("nenhum","#1e5ac0","#9fd4ff","fita",0.8,0.4,"ondas","abissal",0,"gota",False,"molhado",2.0,"agua",1.0,1.2,1.1,0.1),
 "queda_meteora":      ("cometa","#ff4a10","#ffd23a","fita",1.0,0.5,"alvo","meteoro",0,"brasa",False,"queimado",2.5,"brasas",1.0,1.4,1.2,0.15),
}

# Campos extras (opcionais) por poder: contraste dos rastros de vento claros em chão claro (Dunas).
EXTRA = {
    "rasante": {"cor_contorno": "#0f4a5a", "sombra_rastro": True},
    "passo_de_vendaval": {"cor_contorno": "#0f4a5a", "sombra_rastro": True},
    "dardo_de_siroco": {"cor_contorno": "#0f4a5a", "sombra_rastro": True},
    "agulha_siroco": {"cor_contorno": "#0f4a5a", "sombra_rastro": True},
}


PODERES = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "dados", "poderes")


def elemento(id_):
    """Elemento principal do poder (a primeira chave de bonus_elemento em dados/poderes/<id>.tres)."""
    linhas = open(os.path.join(PODERES, id_ + '.tres'), encoding='utf-8').read().split('\n')
    for i, l in enumerate(linhas):
        if l.startswith('bonus_elemento') and i + 1 < len(linhas) and '"' in linhas[i + 1]:
            return linhas[i + 1].split('"')[1]
    return ''


def cor(h):
    h = h.lstrip('#')
    r, g, b = (int(h[i:i + 2], 16) / 255 for i in (0, 2, 4))
    return "Color(%.4g, %.4g, %.4g, 1)" % (r, g, b)


os.makedirs(PASTA, exist_ok=True)
ids = sys.argv[1:] or list(T)
for id_ in ids:
    (corpo, c1, c2, rastro, larg, dur, aviso, imp, part, tp, onda, marca, dm, cl, esc, mt, mp, ti) = T[id_]
    linhas = ['[gd_resource type="Resource" script_class="VisualPoder" format=3]', '',
              '[ext_resource type="Script" path="res://scripts/recursos/visual_poder.gd" id="1_vp"]', '', '[resource]',
              'script = ExtResource("1_vp")',
              'corpo = &"%s"' % corpo, 'cor_primaria = ' + cor(c1), 'cor_secundaria = ' + cor(c2), 'escala = %s' % esc,
              'rastro = &"%s"' % rastro, 'largura_rastro = %s' % larg, 'duracao_rastro = %s' % dur,
              'aviso = &"%s"' % aviso, 'impacto = &"%s"' % imp, 'particulas = %d' % part, 'tipo_particula = &"%s"' % tp,
              'onda_choque = %s' % ('true' if onda else 'false'), 'marca_chao = &"%s"' % marca,
              'duracao_marca = %s' % dm, 'efeito_corpo = &"%s"' % cl, 'mult_tremor = %s' % mt,
              'mult_pausa = %s' % mp, 'tremor_impacto = %s' % ti]
    extra = EXTRA.get(id_, {})
    linhas.append('elemento = &"%s"' % elemento(id_))
    if 'assinatura' in extra:
        linhas.append('assinatura = %s' % extra['assinatura'])
    if extra.get('marca_elemento') is False:
        linhas.append('marca_elemento = false')
    if 'cor_contorno' in extra:
        linhas.append('cor_contorno = ' + cor(extra['cor_contorno']))
    if extra.get('sombra_rastro'):
        linhas.append('sombra_rastro = true')
    linhas.append('')
    with open(os.path.join(PASTA, id_ + '.tres'), 'w', encoding='utf-8', newline='\n') as f:
        f.write('\n'.join(linhas))
print(len(ids), 'arquivos')
