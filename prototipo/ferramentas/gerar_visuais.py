# Gera os VisualPoder das skills: prototipo/dados/visuais/<id_do_poder>.tres, um por poder, a partir da tabela T.
# ATENÇÃO: regrava os 84 arquivos (ou só os ids passados) e sobrescreve qualquer edição feita à mão nos .tres;
# mude a tabela aqui e rode de novo. O `elemento` (camada comum do AssinaturaElemento) sai do próprio poder
# (primeira chave de bonus_elemento em dados/poderes); EXTRA aceita assinatura (0 a 1,5) e marca_elemento (False). Os nomes aceitos em cada campo estão em scripts/recursos/visual_poder.gd e
# scripts/efeitos/efeito_poder.gd.
# Rodar (na raiz do repositório):
#   python prototipo/ferramentas/gerar_visuais.py              -> regrava os 84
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

 # Cartas exclusivas de espécie (2026-12-20; poderes-assinatura.md, regra 11a): visual próprio de cada uma, no estilo
 # da criatura dona. Usam primeiro os impactos que nenhuma habilidade inata usa; as de Maré, impactos de água
 # (ImpactosMare). Com 56 impactos para 60 assinaturas, a regra é: o impacto não se repete entre as inatas, e toda
 # combinação (corpo, impacto, cores) é única entre todas (visual_poder_test).
 "sopro_de_fuligem":   ("brasas","#4a4048","#ff7a2a","fumaca",0.35,0.45,"fumaca","pulso_carvao",6,"fumaca",False,"nenhuma",0.0,"fumaca",1.2,1.0,1.0,0.0),
 "patada_de_cinzas":   ("nenhum","#6a5a5a","#ff8a3a","nenhum",0.3,0.3,"fumaca","arco_cinereo",8,"brasa",True,"queimado",1.5,"fumaca",1.0,1.2,1.1,0.06),
 "acoite_de_tridente": ("nenhum","#ff6a1a","#ffe07a","nenhum",0.3,0.3,"chamas","centelha",10,"fagulha",False,"queimado",1.2,"chamas",1.0,1.1,1.0,0.0),
 "salto_de_labareda":  ("nenhum","#ff4a10","#fff0a0","fita",0.9,0.4,"chamas","fornalha",8,"brasa",True,"queimado",2.0,"chamas",1.0,1.3,1.2,0.1),
 "rajada_de_cinzas":   ("nenhum","#8a7a80","#ffb060","nenhum",0.3,0.3,"espiral","estouro",10,"fumaca",False,"nenhuma",0.0,"fumaca",1.0,1.0,1.0,0.0),
 "cometa_de_brasa":    ("nenhum","#ff7a2a","#bff0ff","fita",1.1,0.45,"setas","corte",6,"brasa",False,"queimado",1.0,"brasas",1.0,1.2,1.1,0.0),
 "morteiro_vulcanico": ("cometa","#ff3d00","#ffd23a","fita",0.9,0.45,"alvo","meteoro",10,"brasa",True,"queimado",2.5,"chamas",1.2,1.4,1.2,0.12),
 "meteoro_de_basalto": ("nenhum","#3a3034","#ff6a1a","fita",1.2,0.5,"alvo","poco",8,"seixo",True,"rachaduras",2.5,"pedra",1.0,1.6,1.4,0.16),
 "glissando_igneo":    ("nenhum","#ff9030","#ffe07a","pauta",0.6,0.5,"pauta","agulha",8,"nota",False,"nenhuma",0.0,"chamas",1.0,1.1,1.0,0.0),
 "fortissimo_solar":   ("nenhum","#ffd23a","#ff5a2a","nenhum",0.3,0.3,"pauta","clarao_solar",10,"nota",True,"queimado",1.5,"chamas",1.0,1.4,1.3,0.12),
 "arpao_de_mare":      ("lamina_agua","#1e8ad0","#e8fbff","gotas",0.3,0.35,"ondas","respingo",0,"gota",False,"molhado",1.2,"agua",1.3,1.1,1.0,0.0),
 "jato_abissal":       ("jato","#123a8a","#6fd8ff","bolhas",0.35,0.4,"ondas","abissal",0,"bolha",False,"molhado",1.5,"agua",1.4,1.1,1.0,0.0),
 "jato_de_medusa":     ("nenhum","#c08aff","#9fe8ff","bolhas",0.5,0.4,"ondas","nacar",0,"bolha",False,"molhado",1.2,"espuma",1.0,1.0,1.0,0.0),
 "medusa_cadente":     ("nenhum","#d0a0ff","#e8fbff","espiral",0.4,0.4,"espiral","espuma",0,"bolha",False,"nenhuma",0.0,"espuma",1.0,1.1,1.1,0.06),
 "tromba_dagua":       ("nenhum","#3a9ad0","#e8fbff","redemoinho",0.6,0.5,"espiral","onda_reversa",10,"gota",True,"molhado",2.0,"vendaval",1.0,1.3,1.2,0.1),
 "casco_ariete":       ("nenhum","#5a6a70","#2f7fe0","chao",1.4,0.5,"placas","muralha",0,"seixo",False,"rachaduras",1.5,"pedra",1.0,1.6,1.3,0.12),
 "arremetida_de_chifres":("nenhum","#9a6030","#ffd060","chao",1.2,0.45,"placas","talho",0,"seixo",False,"rachaduras",1.5,"pedra",1.0,1.5,1.3,0.1),
 "clava_sismica":      ("nenhum","#7a5030","#e07a20","nenhum",0.3,0.3,"rachaduras","martelo",0,"seixo",True,"rachaduras",2.5,"pedra",1.0,1.6,1.4,0.16),
 "desabamento":        ("nenhum","#5a4a40","#c0a080","nenhum",0.3,0.3,"rachaduras","colapso",12,"seixo",True,"rachaduras",3.0,"pedra",1.0,1.7,1.4,0.18),
 "fragmento_do_nucleo":("estilhaco","#e07a20","#ffd23a","poeira",0.3,0.35,"setas","estilhacos",8,"lasca",False,"nenhuma",0.0,"pedra",1.3,1.1,1.0,0.0),
 "pedra_de_carapaca":  ("rocha_orbital","#a07040","#e8d0a0","poeira",0.5,0.4,"placas","poeira",0,"seixo",False,"rachaduras",1.2,"areia",1.1,1.2,1.1,0.06),
 "queda_de_duna":      ("nenhum","#c07020","#e8d0a0","chao",1.2,0.6,"fumaca","frente_arenosa",10,"areia",True,"nenhuma",0.0,"areia",1.0,1.4,1.2,0.12),
 "estilhaco_cadente":  ("nenhum","#b8f0ff","#ffffff","brilhos",0.4,0.4,"runa","anel_cristais",12,"cristal",True,"runa",1.5,"cristal",1.0,1.3,1.2,0.1),
 "queda_de_rapina":    ("nenhum","#f4efe6","#a06020","penas",0.5,0.45,"alvo","penas",10,"pena",True,"rachaduras",1.2,"vento",1.0,1.3,1.2,0.1),
 "bote_de_foice":      ("nenhum","#c08030","#3fc8f0","vento",0.6,0.4,"setas","corte_vento",0,"areia",False,"nenhuma",0.0,"vento",1.0,1.2,1.1,0.0),
 "ciclone_de_cauda":   ("nenhum","#9fe8ff","#c08030","redemoinho",0.5,0.5,"espiral","redemoinho",10,"areia",False,"espiral",1.6,"vendaval",1.0,1.0,1.1,0.0),
 "pena_de_vendaval":   ("pena","#e8f4ff","#3fc8f0","vento",0.4,0.5,"setas","vidro",0,"pena",False,"nenhuma",0.0,"vento",1.4,1.0,1.0,0.0),
 "coroa_ardente":      ("nenhum","#ff70d0","#ffd23a","brilhos",0.3,0.4,"runa","miragem_leve",12,"cristal",False,"nenhuma",0.0,"miragem",1.0,1.0,1.0,0.0),
 "lampejo_de_miragem": ("nenhum","#7ff0ff","#ff70d0","espiral",0.6,0.4,"setas","risco",0,"cristal",False,"nenhuma",0.0,"miragem",1.0,1.1,1.0,0.0),
 "rodopio_prismatico": ("nenhum","#b8f0ff","#a060ff","prisma",0.6,0.45,"runa","refracao",10,"cristal",False,"runa",1.2,"cristal",1.0,1.2,1.1,0.06),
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
