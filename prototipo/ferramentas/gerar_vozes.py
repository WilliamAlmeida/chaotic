#!/usr/bin/env python3
"""Vozes e bases sonoras das cenas de câmera (design/conteudo/historia-e-cenas.md).

  python prototipo/ferramentas/gerar_vozes.py --gravar [ids]   chama os serviços e guarda a voz crua
  python prototipo/ferramentas/gerar_vozes.py [ids]            mixa as cruas e monta as bases das cenas
  python prototipo/ferramentas/gerar_vozes.py --conferir [ids] transcreve o que foi mixado (Deepgram)

Crua: prototipo/audio/fontes_fish/vozes/<idioma>/ (pasta ignorada pelo Godot). Mixada: prototipo/audio/vozes/<idioma>/.
INGLÊS: preencher FALAS["en"] com os mesmos ids e rodar com --idioma=en; o jogo escolhe a pasta pelo idioma e cai no
português quando a fala não existe. A voz do Lume (Fish) fala inglês com o mesmo timbre; as dos rivais (Deepgram)
precisam de vozes inglesas parecidas, em VOZES["en"].

CHAVES: lidas de ~/.claude/secrets/ (fishaudio.key e deepgram.key); nunca entram no repositório.
LICENÇA: o Lume usa o modelo gratuito do Fish Audio (s3-pro-free), liberado para teste e protótipo. Antes de vender o
jogo, pôr crédito na API e regravar com o modelo pago, conferindo os direitos da voz escolhida. As vozes da Deepgram
podem ter uso comercial, sem dizer que são de uma pessoa. Os trechos de audio/fontes_fish têm a mesma pendência (ver
importar_ambientes.py).
"""
import json
import os
import subprocess
import sys
import tempfile
import urllib.error
import urllib.request
from pathlib import Path

import numpy as np
import scipy.io.wavfile as wav

sys.path.insert(0, str(Path(__file__).resolve().parent))
import gerar_sons as g  # noqa: E402

RAIZ = Path(__file__).resolve().parent.parent
FONTES = RAIZ / "audio" / "fontes_fish"
SR = g.SR
VOZ_LUME = "8d476990e4774722b020803945dc8679"  # pública, neutra, sem ser de famoso ou personagem
# Rival -> voz da Deepgram. O começo do id da fala (antes do último "_") diz de quem ela é.
VOZES = {
    "pt": {"novato": "flux-mateus-pt", "duelista": "flux-marcia-pt", "andarilha": "flux-bianca-pt",
           "vigia": "flux-miguel-pt", "mestre": "flux-renato-pt", "campeao": "flux-marta-pt",
           # As vozes das lembranças: gente que ninguém lembra mais.
           "leitor": "flux-pedro-pt", "costa": "flux-bruno-pt", "cla": "flux-marta-pt", "caravana": "flux-pedro-pt"},
    "en": {},
}

FALAS = {
    "pt": {
        "lume_bosque_1": "Este é o Bosque Sussurrante. A Rede já soube o nome de cada árvore daqui.",
        "lume_bosque_2": "Hoje ela quase não lembra de nada... Nem de mim.",
        "lume_bosque_3": "Vem comigo, Leitor. Vamos ajudar ela a lembrar.",
        "lume_vigia_fim": "Ele olhou para mim como quem tenta lembrar um nome.",
        "vigia_1": "Eu vi você chegar pela Clareira. Daqui de cima vejo cada passo.",
        "vigia_2": "E esse brilho aí do seu lado... Faz tempo que a Rede não manda um Leitor.",
        "vigia_3": "Sou eu quem escolhe quem sobe até o Mestre das Marés.",
        "vigia_4": "Quando estiver pronto, me desafie no Salão. Chegue perto, se conseguir.",
        "lume_cinzas_1": "Estas são as Encostas de Cinza. A montanha ainda respira.",
        "lume_cinzas_2": "Eu já tive medo deste lugar. Ou foi a criatura que eu era?",
        "lume_cinzas_3": "Cuidado com o chão que brilha. Vamos, Leitor.",
        "lume_mares_1": "Esta é a Costa das Marés. O farol continua de pé, esperando alguém.",
        "lume_mares_2": "A maré sempre volta. O que a Rede esqueceu, não.",
        "lume_mares_3": "Vamos ler o que a água ainda guarda.",
        "lume_dunas_1": "Este é o Mar de Dunas. Nada aqui fica no lugar por muito tempo.",
        "lume_dunas_2": "Aqueles ossos já foram alguém enorme. A Rede não sabe mais quem.",
        "lume_dunas_3": "Fica perto, Leitor. O vento apaga as pegadas.",
        "lume_rocha_1": "Esta é a Colmeia de Rocha. Cada pedra segura a que vem depois.",
        "lume_rocha_2": "Tem um eco aqui dentro... Parece a minha voz.",
        "lume_rocha_3": "Pisa com calma, Leitor. Aqui até o chão escuta.",
        "novato_1": "Ei! Você também chegou agora? É a minha primeira temporada como guardião!",
        "novato_2": "Eu cuido da primeira luz do Núcleo. Se o seu Eco me vencer, ela acende e grava ele de vez.",
        "novato_3": "Então vem! Primeiro você, depois a escada inteira. Se eu ganhar, claro.",
        "duelista_1": "Parado aí. Ninguém atravessa a Colmeia sem que a pedra avise.",
        "duelista_2": "Três temporadas na Rede, e ainda venho polir as braçadeiras aqui. A rocha ensina a esperar.",
        "duelista_3": "Cada luta nossa ficava gravada na Rede. As desta temporada já sumiram.",
        "duelista_4": "Me procure no Salão. E leia o chão, não a mim: lá o aviso não espera.",
        "lume_duelista_fim": "Registros novos, sumindo... Isso não é velhice, Leitor.",
        "andarilha_1": "Achou meu rastro? Amanhã o vento já apagou.",
        "andarilha_2": "Outro dia vi uma arena onde só havia areia. No dia seguinte, não estava mais lá.",
        "andarilha_3": "Eu não paro quieta. Nem aqui, nem na arena.",
        "andarilha_4": "Quer me acertar? Espere eu pousar. Vou estar no Salão, se a areia deixar.",
        "lume_andarilha_fim": "Uma arena que ninguém construiu... Não gosto disso.",
        "mestre_1": "Você deixou pegadas na areia molhada. A maré vai apagar, mas eu já li todas.",
        "mestre_2": "Ninguém lembra da minha última derrota. Nem eu.",
        "mestre_3": "Essa luz que anda com você também perdeu alguma coisa. Dá para ver.",
        "mestre_4": "Quando o Vigia deixar você passar, me procure no Salão. Escolha bem onde pisa.",
        "lume_mestre_fim": "Se ninguém lembra de quem venceu... para onde essa pessoa foi?",
        "campeao_1": "Subiu tudo isso só para me ver? Gosto de quem não tem medo de calor.",
        "campeao_2": "Seis marcas na braçadeira. Uma para cada degrau que eu já defendi.",
        "campeao_3": "Se eu largar o título, o Núcleo fica sem defesa. Então eu não largo.",
        "campeao_4": "Vença os outros cinco e eu espero você no Salão. Lá, cada golpe meu avisa pouco.",
        "lume_campeao_fim": "Defesa contra o quê? Ela não quis dizer.",
        "lume_abertura": "Tem... alguém... lendo?",
        "lume_prologo_1": "Toda criatura deixa um Eco. E a Rede guardava todos eles.",
        "lume_prologo_2": "Até que ela começou a esquecer. Hoje, o Núcleo quase não acende.",
        "lume_prologo_3": "Hã? Tem alguém aí? Faz tanto tempo que ninguém vem...",
        "lume_prologo_4": "Esse aparelho no seu braço... Você é um Leitor! Você consegue ler os Ecos!",
        "lume_prologo_5": "Eu sou o Lume. Sou o registro de uma criatura, só que incompleto. Nem eu sei qual.",
        "lume_prologo_6": "Aquele portão leva para fora. Leia uma criatura e traga o Eco dela para cá.",
        "lume_prologo_7": "Vamos acordar a Rede, Leitor.",
        "lume_despertar_1": "Você conseguiu! O Eco já está indo para o Núcleo.",
        "lume_despertar_2": "Olha só! A Rede lembrou de uma criatura inteira.",
        "lume_despertar_3": "Os portões abriram! Agora dá para ir ao Acervo, ao treino e à Arena.",
        "lume_despertar_4": "Seis guardiões esperam na Arena. Vença cada um para acender a luz que ele guarda.",
        "lume_luneta_1": "Nenhuma dessas está na Rede. Que estranho.",
        "lume_bosque_morde": "Ele morde e cospe. Parece que esqueceu do que gosta.",
        "lume_bosque_fita": "Uma fita com número. Alguém já leu esta aqui antes de você.",
        "lume_bosque_porta": "Alguém morava aqui. Eu... acho que conheço esta porta.",
        "lume_bosque_craguil_leu": "Ele parou. Olha a cara dele: lembrou de alguma coisa.",
        "lume_bosque_craguil_vai": "Olha o Craguil! Ele sabe para onde vai.",
        "lume_bosque_abriu": "Era disso que ele gostava! E tinha uma porta ali atrás.",
        "lume_bosque_dentro": "Quatro canecas. E essas marcas na poeira... tinha mais gente.",
        "lume_bosque_fumaca": "Ele tem medo da própria fumaça.",
        "lume_bosque_fumarel_leu": "Ele parou de rodar. Lembrou que guardava alguma coisa.",
        "lume_bosque_fumarel_vai": "Olha o Fumarel! Ele está indo para o Posto.",
        "lume_bosque_fogo": "Tem fogo no Posto! Ele acendeu sozinho. Para quem?",
        "lume_bosque_seco": "É um bicho d'água, e está com medo do lago.",
        "lume_bosque_velamar_leu": "Ele está olhando para o lago de outro jeito.",
        "lume_bosque_velamar_vai": "Olha! Ele vai entrar na água.",
        "lume_bosque_lente": "Uma lente de leitura. Tem lugar para ela em algum canto.",
        "lume_costa_chega": "Três casas, e ninguém. A mesa ainda está posta.",
        "lume_nacarim_medo": "Ele foge até do barulho do mar.",
        "lume_nacarim_leu": "Ele parou de fugir. Está escutando.",
        "lume_nacarim_vai": "Ele ouviu alguma coisa! Vem, ele quer mostrar.",
        "lume_costa_concha": "A concha está brilhando. Encosta o ouvido.",
        "lume_forja_chega": "Sete lâminas no varal. Cada uma tem um nome.",
        "lume_pirocanto_rito": "Ele começa e para. Parece que falta gente na roda.",
        "lume_pirocanto_leu": "Ele olhou para os lugares vazios. Depois, para você.",
        "lume_pirocanto_vai": "Tem um lugar sem pano na roda. Acho que é o seu.",
        "lume_forja_fenda": "A fumaça da Fenda abriu! Enquanto ele canta, dá para passar.",
        "lume_caravana_chega": "As tendas ficaram armadas. Eles iam voltar.",
        "lume_dunamonte_anda": "Ele vai até onde o rastro acaba, e volta. Sempre.",
        "lume_dunamonte_leu": "Ele cansou. Esse peso não é dele.",
        "lume_dunamonte_vai": "Ele ajoelhou! Tira a carga dele.",
        "lume_caravana_vidro": "Caiu um vidro da carga. Tem luz dentro.",
        "lume_cinzalar": "O Cinzalar esperou os dois irem embora para descer.",
        "lume_prismolito": "Ele sempre acha o lugar onde bate o sol.",
        "lume_abissarca": "Eles dormem perto da anciã. Ela não tem medo de nada.",
        "lume_craguil_segue": "O Talhuno quebra, e o Craguil come. Acho que são amigos.",
        "lume_miragem": "Olha, a caravana! Não... É o Miralume, lembrando dela.",
        "lume_talhuno_parado": "Achei que era uma pedra! Ele não se mexe.",
        "lume_talhuno_leu": "Ele piscou. Acho que lembrou que anda.",
        "lume_talhuno_vai": "Ele saiu do lugar! Olha o que tinha atrás dele.",
        "costa_1": "Não levamos lâmina nenhuma.",
        "costa_2": "Venham ver com os próprios olhos.",
        "costa_3": "A mesa está posta há três dias.",
        "cla_1": "Contei três vezes. Está faltando uma.",
        "cla_2": "Só pode ter sido a Costa.",
        "cla_3": "Que venham devolver. Eu não sento mais com eles.",
        "caravana_1": "Mas ele foi sozinho. Ninguém devia ir sozinho.",
        "caravana_2": "Nós vamos atrás, antes que o vento apague o rastro.",
        "caravana_3": "Você fica. Mantém o fogo aceso, para a gente achar o caminho de volta.",
        "lume_costa_mesa": "Eles esperaram. Ninguém foi.",
        "lume_costa_farol": "Olha o farol! Ele acendeu.",
        "lume_forja_nome": "Nunca faltou lâmina nenhuma. Eles é que esqueceram de quem era.",
        "lume_caravana_fogo": "Alguém ficou para cuidar do fogo. Será que ela sabe?",
        "lume_colmeia_1": "Não são riscos. São nomes.",
        "lume_colmeia_2": "Ninguém usa mais esses sobrenomes. Eu não conheço nenhum.",
        "lume_colmeia_3": "Raspar não apagou. Só escondeu.",
        "mestre_9": "A Campeã veio falar comigo. Nunca faltou lâmina nenhuma.",
        "mestre_10": "Eu contei da mesa posta. Ela ficou quieta um tempão.",
        "duelista_10": "Achei que fossem riscos. Estragavam a parede.",
        "duelista_11": "Quem grava um nome na pedra quer ser lembrado. Eu devia saber.",
        "andarilha_9": "Eu achei que tinham me deixado para trás.",
        "andarilha_10": "Era para eu cuidar do fogo. Agora eu cuido.",
        "campeao_12": "Me contaram da lente do Posto. Você viu o rosto de quem estava lá?",
        "campeao_13": "Sem rosto. É. Eu também não lembro mais.",
        "mestre_11": "Na sua lente ele não tinha rosto. Na minha cabeça, também não.",
        "lume_luneta_2": "Tinha gente ali. Tem?",
        "leitor_1": "Nesta mesa já não cabia mais gente. Hoje sobra lugar, e ninguém acha estranho.",
        "leitor_2": "O Vigia passou aqui agora há pouco. Olhou a placa e perguntou o que eram aqueles riscos.",
        "leitor_3": "Então esta noite fica aqui, na lente. Um dia, alguém vai saber ler.",
        "leitor_4": "Você fica. Se eu não voltar, espera o próximo Leitor. Combinado?",
        "leitor_5": "Se eu chegar, faço assim. Três vezes. Quer dizer: estou aqui.",
        "lume_bosque_combinado": "Combinado.",
        "lume_bosque_porque": "...Por que eu disse isso?",
        "vigia_12": "Eu dividia o pão com alguém, nesse Posto.",
        "vigia_13": "Lembro onde a pessoa sentava. O nome, não.",
        "lume_bosque_falta_luz": "Falta luz. Aqui dentro, só de noite.",
        "lume_colunas": "Nove colunas. Não lembro de serem nove.",
        "lume_leitura": "Olha! Ela parou. Ela lembrou quem é.",
        "lume_luz_novato": "A primeira luz! Agora esse Eco está gravado de vez.",
        "lume_luz_duelista": "Duas luzes. O Núcleo está mais forte.",
        "duelista_5": "A luz é sua. Mas presta atenção no que eu vou dizer.",
        "duelista_6": "Os Nômades passam pela pedreira, e no dia seguinte sumiu mais um registro nosso.",
        "duelista_7": "Pergunta para a Andarilha por que ela nunca para quieta.",
        "lume_briga_1": "Roubar um registro... Dá para fazer isso?",
        "andarilha_5": "A Duelista falou de mim, não falou? Ela sempre fala.",
        "andarilha_6": "Pergunta quem raspou a parede da casa dela. Não foi o vento.",
        "duelista_8": "Eram só riscos! Estavam estragando a parede!",
        "andarilha_7": "Está vendo? Nem ela sabe o que apagou.",
        "lume_briga_2": "As duas estão com medo da mesma coisa. E nenhuma percebeu.",
        "lume_luz_andarilha": "Três luzes. A Rede já lembra de metade.",
        "vigia_5": "Ainda não. Volta ao Bosque primeiro.",
        "vigia_6": "Tem uma criatura lá que você leu. Ela esqueceu tudo outra vez.",
        "lume_recaida_1": "A gente leu ela! Como é que ela esqueceu de novo?",
        "lume_recaida_2": "Ela voltou. Mas então... o que a gente lê pode sumir.",
        "vigia_7": "Você passou. Então vem ver o que eu vigio de verdade.",
        "vigia_8": "Faz anos que eu olho por aqui, toda noite.",
        "vigia_9": "Isso não some. Vai para algum lugar.",
        "lume_virada_1": "É a nossa memória... indo embora.",
        "lume_virada_2": "Quatro povos. Cinco ilhas. Nove.",
        "lume_virada_3": "Não são ilhas. São terras daqui. Elas se soltam quando não sobra ninguém para lembrar.",
        "vigia_10": "E da Costa, só sobrou o Mestre.",
        "lume_luz_vigia": "Quatro luzes. Por um instante, eu quase lembrei de mim.",
        "mestre_5": "Eu já perdi assim, uma vez. Você se mexe igual a alguém.",
        "mestre_6": "Eu sou da Costa... da Costa... das...",
        "lume_costa_1": "Das Marés. Costa das Marés, Mestre.",
        "mestre_7": "Isso. Eu durmo lá toda noite... e o nome não vem.",
        "lume_costa_2": "Primeiro some o nome. Depois, a terra se solta.",
        "campeao_5": "Cinco luzes. Eu já vi isso antes.",
        "campeao_6": "Elas apagaram na minha frente, uma por uma.",
        "campeao_7": "Quem acendeu não veio à última luta. Fugiu.",
        "campeao_8": "E você? Você vem?",
        "lume_final_1": "A Costa voltou inteira.",
        "lume_final_2": "Aetheris. Era o nome disto tudo.",
        "lume_final_3": "Uma sétima luz? Ninguém acendeu essa.",
        "lume_final_4": "Leitor... olha pela luneta.",
        "lume_sinal_1": "Eu conheço isso.",
        "lume_sinal_2": "Vai, responde! Cobre a lente, três vezes.",
        "lume_sinal_3": "Tem alguém lá. Sempre teve.",
        "mestre_8": "Eu lembrei. Perdi para ele. Era meu amigo.",
        "campeao_9": "Ele não fugiu. Faltava uma luz, e ninguém sabia.",
        "campeao_10": "O título é seu.",
        "vigia_11": "Então era a casa dele que eu guardava.",
        "duelista_9": "Eram nomes. Eu raspei nomes. Desculpa.",
        "andarilha_8": "Acho que hoje eu durmo aqui.",
        "novato_4": "Eu falei que gravava de vez! Eu falei, né?",
        "campeao_11": "Você de novo? Que bom. Agora é só pela luta.",
        "lume_luz_mestre": "Cinco luzes. Falta só uma, Leitor.",
        "lume_luz_campeao": "Seis luzes! A Rede está acordada.",
    },
    "en": {},
}

# Como a voz deve ler o que ela pronuncia errado (a legenda continua a de FALAS).
LEITURA = {"pt": {"lume_final_2": "Etéris. Era o nome disto tudo."}, "en": {}}


def quem(id_):
    """Dono da fala: "lume" ou o id do rival."""
    return "lume" if id_.startswith("lume") else id_.rsplit("_", 1)[0]


def _chave(nome):
    return (Path.home() / ".claude" / "secrets" / nome).read_text().strip()


def _post(url, corpo, cab):
    r = urllib.request.Request(url, data=corpo, headers={"User-Agent": "game-audio-tool/1.0", **cab})
    with urllib.request.urlopen(r, timeout=120) as f:
        return f.read()


def gravar(idioma, ids):
    for id_, texto in FALAS[idioma].items():
        if ids and id_ not in ids:
            continue
        texto = LEITURA[idioma].get(id_, texto)
        if quem(id_) == "lume":
            b = _post("https://api.fish.audio/v1/tts", json.dumps({
                "text": texto, "reference_id": VOZ_LUME, "format": "mp3", "mp3_bitrate": 192, "temperature": 0.7}).encode(),
                {"Authorization": "Bearer " + _chave("fishaudio.key"), "Content-Type": "application/json",
                 "model": "s3-pro-free"})
        else:
            b = _post(f"https://api.deepgram.com/v2/speak?model={VOZES[idioma][quem(id_)]}&mip_opt_out=true",
                      json.dumps({"text": texto}).encode(),
                      {"Authorization": "Token " + _chave("deepgram.key"), "Content-Type": "application/json"})
        destino = FONTES / "vozes" / idioma / f"{id_}.mp3"
        destino.parent.mkdir(parents=True, exist_ok=True)
        destino.write_bytes(b)
        print("gravada", id_, len(b))


def conferir(idioma, ids):
    for id_, texto in FALAS[idioma].items():
        if ids and id_ not in ids:
            continue
        b = _post("https://api.deepgram.com/v1/listen?model=nova-3&mip_opt_out=true&language="
                  + ("pt-BR" if idioma == "pt" else idioma),
                  (RAIZ / "audio" / "vozes" / idioma / f"{id_}.ogg").read_bytes(),
                  {"Authorization": "Token " + _chave("deepgram.key"), "Content-Type": "audio/ogg"})
        a = json.loads(b)["results"]["channels"][0]["alternatives"][0]
        limpo = lambda s: "".join(c for c in s.lower() if c.isalnum() or c == " ").split()
        print("ok     " if limpo(texto) == limpo(a["transcript"]) else "DIFERE ", id_, round(a["confidence"], 3),
              "" if limpo(texto) == limpo(a["transcript"]) else a["transcript"])


def ler(caminho, filtro="anull"):
    with tempfile.TemporaryDirectory() as tmp:
        s = Path(tmp) / "x.wav"
        subprocess.run([g.achar_ffmpeg(), "-v", "error", "-y", "-i", str(caminho), "-af", filtro, "-ac", "1", "-ar",
                        str(SR), str(s)], check=True)
        _, x = wav.read(s)
    return x.astype(np.float64) / 32768.0


def salvar(x, destino, lufs):
    """x: mono ou [n, 2]. Iguala o volume percebido e grava OGG."""
    destino.parent.mkdir(parents=True, exist_ok=True)
    x = x / max(1e-9, np.abs(x).max()) * 0.8
    with tempfile.TemporaryDirectory() as tmp:
        e = Path(tmp) / "x.wav"
        wav.write(e, SR, (x * 32767).astype(np.int16))
        subprocess.run([g.achar_ffmpeg(), "-v", "error", "-y", "-i", str(e), "-af", f"loudnorm=I={lufs}:TP=-2:LRA=9",
                        "-ar", str(SR), "-c:a", "libvorbis", "-q:a", "5", str(destino)], check=True)


def aparar(x, limiar=0.012, folga=0.05):
    v = np.nonzero(np.abs(x) > limiar)[0]
    f = int(folga * SR)
    return x[max(0, v[0] - f):v[-1] + f] if len(v) else x


def estereo(seco, molhado_e, molhado_d, molhado):
    n = max(len(seco), len(molhado_e), len(molhado_d))
    s = g.pad_to(seco, n)
    return np.stack([s + g.pad_to(molhado_e, n) * molhado, s + g.pad_to(molhado_d, n) * molhado], axis=1)


def so_cauda(x, semente, rt60, abafo, pre):
    rng = g.rng_de(semente)
    ir = g.resposta_impulso(rt60 * 1.3, rt60, rng, abafo, pre)
    n = len(x) + len(ir)
    y = np.fft.irfft(np.fft.rfft(x, n) * np.fft.rfft(ir, n), n)
    return g.norma_rms(y, np.sqrt(np.mean(x * x)))


def mixar_lume(crua):
    """Voz pequena e feita de luz: sobe 2,5 semitons junto com o corpo da voz (tempo igual), ganha ar, uma sombra uma
    oitava acima que só aparece na reverberação e uma cauda curta e clara. A voz seca fica na frente: tudo se entende."""
    r = 2 ** (2.5 / 12)
    x = aparar(ler(crua, f"aresample={SR},asetrate={int(SR * r)},aresample={SR},atempo={1 / r:.5f},"
                         "highpass=f=150,equalizer=f=3600:t=q:w=1:g=2.5,highshelf=f=8000:g=2"))
    alto = aparar(ler(crua, f"aresample={SR},asetrate={int(SR * r * 2)},aresample={SR},atempo=0.5,atempo={1 / r:.5f},"
                            "highpass=f=900,lowpass=f=9000"))
    alto = g.pad_to(alto, len(x))[:len(x)] * 0.35
    fonte = x + alto
    return estereo(x, so_cauda(fonte, "lume_e", 1.0, 7500.0, 0.018), so_cauda(fonte, "lume_d", 1.1, 7000.0, 0.026), 0.17)


def mixar_estatica(crua):
    """A voz do Lume do outro lado da tela: estreita como um rádio, picotada e com chiado por baixo."""
    x = mixar_lume(crua)
    rng = g.rng_de("lume_abertura")
    n = len(x)
    t = np.arange(n) / SR
    falha = 0.62 + 0.38 * np.interp(t, np.arange(0, t[-1] + 0.2, 0.07), rng.random(int((t[-1] + 0.2) / 0.07) + 2)[:len(np.arange(0, t[-1] + 0.2, 0.07))])
    chiado = g.lp(rng.standard_normal(n), 5200, 2)
    chiado = g.norma_rms(chiado) * 0.012
    y = np.stack([g.lp(x[:, k] - g.lp(x[:, k], 420, 2), 3400, 2) * falha for k in (0, 1)], axis=1)
    return y + np.abs(y).max() * chiado[:, None]


# Rival -> (tom em semitons, filtro, rt60 do espaço, abafo do espaço (Hz), quanto de espaço). O lugar aparece na
# cauda: pedra perto, mar aberto e mole, areia quase seca, salão grande.
MIXAGEM = {
    # Lembranças: um pouco mais agudas que a voz de origem (não dizem quem era) e com a sala em volta.
    "leitor": (2.0, "highpass=f=130,lowpass=f=7500,equalizer=f=2600:t=q:w=1:g=2", 1.4, 3600.0, 0.24),
    # Dentro de uma concha: estreita, com muito mar em volta.
    "costa": (1.0, "highpass=f=220,lowpass=f=5200,equalizer=f=900:t=q:w=1:g=3", 1.8, 2600.0, 0.34),
    "cla": (2.0, "highpass=f=120,equalizer=f=3200:t=q:w=1:g=3", 0.9, 5200.0, 0.22),
    "caravana": (-2.0, "highpass=f=90,lowpass=f=6500,equalizer=f=1800:t=q:w=1:g=2", 0.8, 3000.0, 0.16),
    "novato": (1.0, "highpass=f=110,equalizer=f=3200:t=q:w=1:g=2", 1.1, 5000.0, 0.10),
    "duelista": (-1.0, "highpass=f=80,equalizer=f=220:t=q:w=1:g=2,equalizer=f=2800:t=q:w=1:g=1.5", 0.9, 4200.0, 0.13),
    # O lenço no rosto: um pouco menos de agudo, sem perder as consoantes.
    "andarilha": (0.0, "highpass=f=100,highshelf=f=6500:g=-4,equalizer=f=2500:t=q:w=1:g=2", 0.35, 3000.0, 0.05),
    "vigia": (0.0, "highpass=f=75,equalizer=f=180:t=q:w=1:g=2,equalizer=f=3000:t=q:w=1:g=1.5", 0.5, 3500.0, 0.07),
    "mestre": (-1.0, "highpass=f=65,equalizer=f=150:t=q:w=1:g=2,equalizer=f=3000:t=q:w=1:g=2", 1.2, 2600.0, 0.09),
    "campeao": (-1.5, "highpass=f=80,equalizer=f=200:t=q:w=1:g=2.5,equalizer=f=3000:t=q:w=1:g=2", 0.8, 3000.0, 0.09),
}


def mixar_rival(crua, rival):
    """Voz natural do rival, no tom dele e com o espaço do lugar onde ele fica."""
    tom, filtro, rt60, abafo, molhado = MIXAGEM[rival]
    r = 2 ** (tom / 12)
    muda = f"aresample={SR},asetrate={int(SR * r)},aresample={SR},atempo={1 / r:.5f}," if tom else ""
    x = aparar(ler(crua, muda + filtro))
    return estereo(x, so_cauda(x, rival + "_e", rt60, abafo, 0.03),
                   so_cauda(x, rival + "_d", rt60 * 1.1, abafo * 0.92, 0.037), molhado)


def acorde(freqs, dur, ataque, solta, rng):
    n = g.N(dur)
    t = np.arange(n) / SR
    y = np.zeros(n)
    for f in freqs:
        for d in (-0.0022, 0.0, 0.0025):
            fase = rng.random() * 2 * np.pi
            y += np.sin(2 * np.pi * f * (1 + d) * t + fase) + 0.22 * np.sin(4 * np.pi * f * (1 + d) * t + fase)
    env = np.minimum(1, t / ataque) * np.minimum(1, (dur - t) / solta)
    return g.norma_rms(y * env ** 1.5)


def por(base, x, em, ganho):
    i = g.N(em)
    fim = min(len(base), i + len(x))
    base[i:fim] += x[:fim - i] * ganho


def natureza(nome, dur, inicio, ganho, corte):
    x = ler(FONTES / nome)[g.N(inicio):]
    x = g.norma_rms(g.lp(g.pad_to(x, g.N(dur))[:g.N(dur)], corte, 2)) * ganho
    f = g.N(1.6)
    x[:f] *= np.linspace(0, 1, f)
    x[-f:] *= np.linspace(1, 0, f)
    return x


def base_bosque(dur=17.0):
    """Chegada: folhas e pássaros, um acorde quente que abre devagar e sinos raros, como a Rede tentando lembrar."""
    rng = g.rng_de("cena_bosque")
    y = natureza("passaro3.mp3", dur, 1.0, 0.30, 9000) + natureza("vento2.mp3", dur, 2.0, 0.22, 1500)
    por(y, acorde([146.8, 220.0, 293.7, 370.0], 8.0, 3.0, 3.5, rng), 0.0, 0.34)
    por(y, acorde([123.5, 185.0, 293.7, 440.0], 6.5, 2.5, 3.0, rng), 5.2, 0.30)
    por(y, acorde([98.0, 196.0, 293.7, 493.9], 7.0, 2.5, 4.0, rng), 9.6, 0.36)
    for em, f, v in [(1.2, 1174.7, .5), (2.6, 880.0, .4), (5.9, 1480.0, .35), (7.1, 987.8, .3), (9.9, 1174.7, .5),
                     (10.4, 1480.0, .45), (10.9, 1760.0, .45), (12.4, 2349.3, .3)]:
        por(y, g.norma_rms(g.sino_fm(f, 2.6, 3.5, 1.2)), em, 0.24 * v)
    return estereo(y, so_cauda(y, "be", 1.8, 5000, .02), so_cauda(y, "bd", 1.9, 4800, .03), 0.35)


def base(nome, dur, camas, acordes, sinos, espaco=(1.6, 4000), molhado=0.32, razao=3.5):
    """Base de uma cena: camas de natureza (arquivo, início, ganho, corte), acordes (notas, duração, ataque, solta, em,
    ganho) e notas soltas (em, frequência, ganho)."""
    rng = g.rng_de(nome)
    y = np.zeros(g.N(dur))
    for arq, ini, ganho, corte in camas:
        y += natureza(arq, dur, ini, ganho, corte)
    for notas, d, ataque, solta, em, ganho in acordes:
        por(y, acorde(notas, d, ataque, solta, rng), em, ganho)
    for em, f, v in sinos:
        por(y, g.norma_rms(g.sino_fm(f, 2.8, razao, 1.3)), em, 0.24 * v)
    rt, abafo = espaco
    return estereo(y, so_cauda(y, nome + "_e", rt, abafo, .02), so_cauda(y, nome + "_d", rt * 1.06, abafo * .95, .03), molhado)


def base_cinzas():
    """Fogo baixo, graves que sobem como a montanha respirando e sinos escuros."""
    return base("cena_cinzas", 17.0, [("fogo5.mp3", 1.0, .30, 5000), ("vento5.mp3", 2.0, .20, 900)],
                [([55.0, 82.4, 164.8], 8.0, 3.0, 3.5, 0.0, .42), ([51.9, 103.8, 155.6, 207.7], 6.5, 2.5, 3.0, 5.2, .36),
                 ([55.0, 110.0, 164.8, 246.9], 7.0, 2.5, 4.0, 9.6, .38)],
                [(1.4, 329.6, .7), (3.2, 311.1, .5), (6.4, 415.3, .5), (10.2, 493.9, .6), (11.4, 659.3, .4)],
                (1.5, 2800), razao=1.41)


def base_mares():
    """Ondas, acordes abertos e um sino de boia ao longe."""
    return base("cena_mares", 17.0, [("ondas4.mp3", 1.0, .40, 6500)],
                [([130.8, 196.0, 293.7, 329.6], 8.0, 3.0, 3.5, 0.0, .32), ([110.0, 164.8, 246.9, 392.0], 6.5, 2.5, 3.0, 5.2, .30),
                 ([87.3, 174.6, 261.6, 392.0], 7.0, 2.5, 4.0, 9.6, .34)],
                [(1.0, 523.3, .7), (4.0, 523.3, .5), (7.0, 659.3, .45), (10.0, 784.0, .5), (10.7, 987.8, .4), (12.6, 1046.5, .3)],
                (2.2, 4200), .38)


def base_dunas():
    """Vento seco e notas espaçadas numa escala aberta: muito lugar e quase ninguém."""
    return base("cena_dunas", 17.0, [("vento5.mp3", 4.0, .36, 3200), ("vento2.mp3", 3.0, .18, 1400)],
                [([73.4, 146.8, 220.0], 8.5, 3.0, 4.0, 0.0, .34), ([77.8, 155.6, 233.1], 6.0, 2.5, 3.0, 5.6, .28),
                 ([73.4, 146.8, 220.0, 293.7], 7.0, 2.5, 4.0, 9.8, .36)],
                [(1.2, 587.3, .6), (2.0, 622.3, .45), (2.8, 440.0, .5), (7.4, 392.0, .5), (10.4, 587.3, .5), (11.3, 880.0, .35)],
                (2.0, 3600), .36, 2.0)


def base_rocha():
    """Pedra e cristal: um grave parado, notas de vidro que respondem umas às outras e muita cauda."""
    return base("cena_rocha", 17.0, [("vento2.mp3", 1.0, .20, 800)],
                [([65.4, 98.0, 196.0], 8.0, 3.0, 3.5, 0.0, .40), ([69.3, 138.6, 207.7, 277.2], 6.5, 2.5, 3.0, 5.2, .32),
                 ([65.4, 130.8, 196.0, 311.1], 7.0, 2.5, 4.0, 9.6, .36)],
                [(1.0, 784.0, .6), (1.6, 1568.0, .3), (3.4, 932.3, .5), (4.0, 1864.7, .25), (6.2, 1108.7, .5), (6.8, 2217.5, .25),
                 (10.0, 1244.5, .5), (10.6, 1568.0, .4), (11.2, 1960.0, .3)],
                (3.0, 5200), .5)


def base_encontro(dur=15.0):
    """Encontro com um rival ao ar livre: vento alto, um grave contido e duas notas de cobre."""
    rng = g.rng_de("cena_encontro")
    y = natureza("vento2.mp3", dur, 8.0, 0.34, 2200)
    por(y, acorde([73.4, 110.0, 146.8], 9.0, 2.0, 4.0, rng), 0.0, 0.42)
    por(y, acorde([82.4, 123.5, 196.0], 8.0, 2.5, 4.5, rng), 6.8, 0.36)
    for em, f, v in [(0.5, 293.7, .7), (1.5, 440.0, .5), (7.0, 246.9, .5), (8.1, 370.0, .4)]:
        por(y, g.norma_rms(g.sino_fm(f, 3.2, 1.41, 1.6)), em, 0.34 * v)
    return estereo(y, so_cauda(y, "ee", 1.4, 3500, .02), so_cauda(y, "ed", 1.5, 3300, .03), 0.3)


def base_encontro_mares():
    """O Mestre: ondas e um acorde que não resolve."""
    return base("cena_encontro_mares", 16.0, [("ondas4.mp3", 5.0, .36, 4500)],
                [([65.4, 98.0, 155.6], 9.0, 2.0, 4.0, 0.0, .40), ([58.3, 116.5, 174.6, 220.0], 8.5, 2.5, 4.5, 7.0, .34)],
                [(0.6, 311.1, .8), (1.8, 233.1, .6), (7.2, 349.2, .6), (8.6, 311.1, .5)], (1.8, 3000), .34, 1.41)


def base_encontro_cinzas():
    """A Campeã: braseiro e uma quinta grave e firme."""
    return base("cena_encontro_cinzas", 16.0, [("fogo5.mp3", 4.0, .30, 5000)],
                [([55.0, 82.4, 110.0], 9.0, 1.5, 4.0, 0.0, .48), ([65.4, 98.0, 130.8, 164.8], 8.5, 2.5, 4.5, 7.0, .40)],
                [(0.5, 220.0, .9), (1.3, 329.6, .7), (7.0, 261.6, .7), (7.8, 392.0, .6)], (1.4, 3000), .3, 1.41)


def base_encontro_salao():
    """O Novato: acorde claro e notas que sobem, sem vento (é dentro do Salão)."""
    return base("cena_encontro_salao", 13.0, [],
                [([130.8, 196.0, 261.6, 329.6], 7.5, 1.2, 3.5, 0.0, .34), ([174.6, 220.0, 261.6, 392.0], 7.0, 2.0, 4.0, 5.6, .32)],
                [(0.4, 523.3, .6), (0.7, 659.3, .55), (1.0, 784.0, .55), (5.8, 698.5, .45), (6.1, 880.0, .45), (6.4, 1046.5, .4)],
                (1.6, 5200), .3)


def base_prologo():
    """Jogo novo: quase silêncio, notas soltas que não se completam; aquece quando o Lume acorda."""
    return base("cena_prologo", 46.0, [("vento2.mp3", 1.0, .12, 900)],
                [([110.0, 164.8, 246.9], 11.0, 4.0, 5.0, 0.0, .30), ([98.0, 146.8, 233.1], 9.0, 3.0, 4.0, 8.0, .28),
                 ([130.8, 196.0, 293.7, 329.6], 10.0, 3.5, 4.0, 15.0, .30), ([110.0, 220.0, 261.6, 329.6], 10.0, 3.0, 4.0, 23.0, .30),
                 ([87.3, 174.6, 261.6, 392.0], 9.0, 3.0, 4.0, 31.0, .32), ([98.0, 196.0, 293.7, 493.9], 8.5, 2.0, 5.0, 37.5, .38)],
                [(1.5, 659.3, .5), (3.2, 493.9, .4), (8.4, 466.2, .4), (13.6, 784.0, .5), (14.1, 1046.5, .45), (19.5, 987.8, .4),
                 (24.0, 880.0, .4), (31.5, 1046.5, .4), (37.6, 784.0, .5), (38.1, 987.8, .5), (38.6, 1174.7, .5), (39.6, 1568.0, .35)],
                (2.4, 4600), .4)


def base_despertar():
    """Despertar do Núcleo: um acorde que se abre e uma escada de sinos subindo quando ele acende."""
    return base("cena_despertar", 25.0, [],
                [([98.0, 196.0, 293.7], 6.0, 1.5, 3.0, 0.0, .28), ([130.8, 196.0, 261.6, 329.6, 392.0], 9.0, 1.2, 4.0, 3.9, .42),
                 ([174.6, 220.0, 261.6, 392.0], 8.0, 2.0, 4.0, 10.0, .34), ([130.8, 196.0, 293.7, 329.6, 493.9], 8.5, 2.0, 5.0, 15.5, .36)],
                [(3.9, 523.3, .6), (4.2, 659.3, .6), (4.5, 784.0, .6), (4.8, 1046.5, .6), (5.1, 1318.5, .55), (5.5, 1568.0, .5),
                 (10.2, 880.0, .4), (10.8, 1046.5, .4), (16.0, 1174.7, .4), (16.6, 1568.0, .35)],
                (2.2, 5600), .4)


def base_virada():
    """A virada na luneta: quase nada no começo; um acorde que sobe com os fios e fica aberto, sem resolver."""
    return base("cena_virada", 34.0, [("vento2.mp3", 6.0, .14, 700)],
                [([65.4, 98.0, 146.8], 11.0, 4.0, 5.0, 0.0, .36), ([73.4, 110.0, 174.6, 220.0], 10.0, 3.5, 4.5, 7.0, .32),
                 ([58.3, 116.5, 174.6, 261.6], 10.0, 3.0, 4.0, 14.0, .36), ([65.4, 130.8, 196.0, 311.1], 11.0, 3.0, 6.0, 21.5, .38)],
                [(1.0, 1046.5, .35), (1.5, 1174.7, .3), (2.1, 1568.0, .3), (8.0, 932.3, .4), (13.8, 784.0, .5), (14.6, 1174.7, .45),
                 (15.4, 1568.0, .4), (21.6, 622.3, .5), (27.5, 466.2, .4)], (2.8, 4200), .42)


def base_luz():
    """Uma luz do Núcleo acende: três sinos e um acorde claro curto."""
    return base("cena_luz", 8.0, [],
                [([130.8, 196.0, 329.6, 392.0], 7.5, 0.6, 5.0, 0.2, .36)],
                [(0.3, 784.0, .7), (0.55, 1046.5, .7), (0.85, 1568.0, .65), (2.4, 1174.7, .3)], (2.2, 6000), .42)


def base_final():
    """Aetheris: um grave que sustenta, a escada de sinos do despertar mais lenta e um acorde que enfim resolve."""
    return base("cena_final", 30.0, [],
                [([65.4, 130.8, 196.0], 9.0, 3.0, 4.0, 0.0, .34), ([87.3, 174.6, 261.6, 329.6], 9.0, 2.5, 4.0, 6.5, .36),
                 ([98.0, 196.0, 293.7, 392.0], 8.5, 2.0, 4.0, 13.0, .36),
                 ([65.4, 130.8, 196.0, 261.6, 329.6, 392.0], 11.0, 1.5, 6.0, 19.0, .46)],
                [(1.0, 523.3, .5), (1.8, 659.3, .5), (2.6, 784.0, .5), (3.4, 1046.5, .5), (8.0, 880.0, .4), (13.2, 987.8, .4),
                 (19.0, 784.0, .5), (19.4, 1046.5, .5), (19.8, 1318.5, .5), (20.2, 1568.0, .5), (20.8, 2093.0, .4)], (2.6, 5600), .42)


def base_sinal():
    """O sinal na luneta: quase silêncio. Quem preenche é o jogador."""
    return base("cena_sinal", 40.0, [("vento2.mp3", 6.0, .16, 700)],
                [([65.4, 98.0], 18.0, 6.0, 8.0, 0.0, .24), ([73.4, 110.0], 18.0, 6.0, 8.0, 13.0, .22),
                 ([65.4, 98.0, 146.8], 14.0, 5.0, 7.0, 26.0, .22)], [], (2.8, 4200), .42)


def base_lembranca():
    """Uma lembrança na luz: fogo baixo, um acorde que não resolve e três notas iguais, o sinal."""
    return base("cena_lembranca", 44.0, [("vento2.mp3", 4.0, .10, 600)],
                [([110.0, 164.8, 220.0, 277.2], 13.0, 4.0, 5.0, 0.0, .26), ([92.5, 185.0, 220.0, 329.6], 13.0, 4.0, 5.0, 9.5, .25),
                 ([98.0, 146.8, 246.9, 293.7], 13.0, 4.0, 5.0, 19.0, .25), ([110.0, 164.8, 220.0, 329.6], 14.0, 4.0, 7.0, 28.5, .26)],
                [(1.0, 880.0, .3), (9.8, 659.3, .25), (19.4, 740.0, .25), (28.8, 659.3, .25), (36.0, 880.0, .2)], (2.6, 4200), .45)


def base_festa():
    """Alguém respondeu: três notas rápidas que se repetem subindo, sobre um acorde claro."""
    notas = [(0.1 + 1.32 * k + 0.44 * i, f * 2 ** ([0, 5, 7, 12][k % 4] / 12), .55) for k in range(5) for i, f in
             enumerate((784.0, 987.8, 1174.7))]
    return base("cena_festa", 13.0, [], [([130.8, 196.0, 261.6, 329.6, 392.0], 12.0, 1.0, 6.0, 0.0, .40),
                                         ([174.6, 261.6, 349.2, 440.0], 8.0, 2.0, 5.0, 4.5, .30)], notas, (2.2, 6200), .42)


def base_guardioes():
    """Os seis juntos: acordes quentes e lentos, uma nota solta por fala."""
    return base("cena_guardioes", 40.0, [("vento2.mp3", 1.0, .08, 700)],
                [([87.3, 174.6, 220.0, 261.6], 10.0, 3.0, 4.0, 0.0, .34), ([98.0, 196.0, 246.9, 293.7], 9.0, 3.0, 4.0, 6.5, .32),
                 ([110.0, 164.8, 261.6, 329.6], 9.0, 3.0, 4.0, 13.0, .32), ([87.3, 174.6, 261.6, 349.2], 9.0, 3.0, 4.0, 19.5, .34),
                 ([98.0, 196.0, 293.7, 392.0], 9.0, 3.0, 4.0, 26.0, .34), ([65.4, 130.8, 196.0, 329.6], 9.0, 3.0, 6.0, 31.0, .36)],
                [(0.8, 1046.5, .4), (6.4, 880.0, .4), (12.6, 987.8, .4), (19.0, 1046.5, .4), (25.2, 1174.7, .4), (31.0, 1318.5, .4),
                 (31.5, 1568.0, .35)], (2.2, 5000), .4)


def base_creditos():
    """Créditos: o motivo do prólogo, que nunca se completava, agora inteiro, em oito acordes que voltam ao começo."""
    volta = [([130.8, 196.0, 261.6, 329.6], [784.0, 987.8, 1046.5]), ([98.0, 196.0, 246.9, 293.7], [1174.7, 987.8, 784.0]),
             ([110.0, 164.8, 261.6, 329.6], [1046.5, 1318.5, 1174.7]), ([87.3, 174.6, 261.6, 349.2], [880.0, 1046.5, 1318.5])]
    acordes, sinos = [], []
    for k in range(8):
        em, (notas, canto) = k * 4.4, volta[k % 4]
        acordes.append((notas, 6.6, 1.4, 2.8, em, .34))
        sinos += [(em + .2 + i * 1.1, f * (2 if k >= 4 and i == 2 else 1), .5) for i, f in enumerate(canto)]
        sinos += [(em + .2 + i * .55, notas[i % 4] * 2, .2) for i in range(8)]
    acordes.append(([65.4, 130.8, 196.0, 261.6, 392.0], 9.0, 2.0, 6.0, 35.2, .38))
    sinos += [(35.4, 1568.0, .45), (36.2, 1046.5, .4)]
    return base("cena_creditos", 45.0, [], acordes, sinos, (2.2, 5400), .4)


def base_quarto(dur=40.0):
    """Madrugada no quarto: vento longe, o tique do relógio e um acorde que mal se ouve."""
    rng = g.rng_de("abertura_quarto")
    y = natureza("vento2.mp3", dur, 3.0, 0.10, 500)
    por(y, acorde([110.0, 164.8, 220.0], 14.0, 5.0, 6.0, rng), 1.0, 0.13)
    por(y, acorde([98.0, 146.8, 233.1], 14.0, 5.0, 6.0, rng), 13.0, 0.15)
    por(y, acorde([92.5, 138.6, 196.0], 13.0, 4.0, 6.0, rng), 25.0, 0.15)
    for i in range(int(dur) - 1):
        f = 2100.0 if i % 2 else 1700.0
        por(y, g.norma_rms(g.sino_fm(f, 0.05, 2.7, 1.0)), 0.6 + i, 0.03)
    for em, f in ((4.0, 659.3), (9.0, 587.3), (15.0, 622.3), (21.0, 466.2)):
        por(y, g.norma_rms(g.sino_fm(f, 3.0, 3.5, 1.0)), em, 0.05)
    return estereo(y, so_cauda(y, "qe", 0.7, 3000, .01), so_cauda(y, "qd", 0.75, 2800, .015), 0.2)


def base_estatica(dur=16.0):
    """Estática do tablet: chiado que cresce, com falhas, e um grave que sobe até o toque."""
    rng = g.rng_de("abertura_estatica")
    n = g.N(dur)
    t = np.arange(n) / SR
    grade = np.arange(0, dur + 0.2, 0.09)
    falha = np.interp(t, grade, 0.35 + 0.65 * rng.random(len(grade)))
    y = g.norma_rms(g.lp(rng.standard_normal(n), 4200, 2)) * falha * np.minimum(1, 0.25 + t / 6.0) * 0.16
    grave = np.sin(2 * np.pi * np.cumsum(55.0 + 55.0 * np.minimum(1, t / 9.0) ** 2) / SR)
    y += grave * np.minimum(1, t / 7.0) * 0.12
    y *= np.minimum(1, t / 0.15) * np.minimum(1, (dur - t) / 0.6)
    return estereo(y, so_cauda(y, "te", 0.6, 4000, .01), so_cauda(y, "td", 0.65, 3800, .015), 0.2)


# Som de cena -> (como fazer, volume em LUFS).
BASES = {
    "cena_bosque": (base_bosque, -24), "cena_cinzas": (base_cinzas, -24), "cena_mares": (base_mares, -24),
    "cena_dunas": (base_dunas, -24), "cena_rocha": (base_rocha, -24), "cena_encontro": (base_encontro, -25),
    "cena_encontro_mares": (base_encontro_mares, -25), "cena_encontro_cinzas": (base_encontro_cinzas, -25),
    "cena_encontro_salao": (base_encontro_salao, -25),
    "abertura_quarto": (base_quarto, -30), "abertura_estatica": (base_estatica, -27),
    "cena_prologo": (base_prologo, -25), "cena_despertar": (base_despertar, -23), "cena_luz": (base_luz, -22), "cena_virada": (base_virada, -23),
    "cena_final": (base_final, -22), "cena_sinal": (base_sinal, -27), "cena_lembranca": (base_lembranca, -27), "cena_festa": (base_festa, -21),
    "cena_guardioes": (base_guardioes, -25), "cena_creditos": (base_creditos, -20),
}


def main():
    idioma = next((a.split("=")[1] for a in sys.argv[1:] if a.startswith("--idioma=")), "pt")
    ids = [a for a in sys.argv[1:] if not a.startswith("--")]
    if "--gravar" in sys.argv:
        gravar(idioma, ids)
        return
    if "--conferir" in sys.argv:
        conferir(idioma, ids)
        return
    for id_ in FALAS[idioma]:
        if ids and id_ not in ids:
            continue
        crua = FONTES / "vozes" / idioma / f"{id_}.mp3"
        dono = quem(id_)
        salvar(mixar_estatica(crua) if id_ == "lume_abertura" else mixar_lume(crua) if dono == "lume" else mixar_rival(crua, dono),
               RAIZ / "audio" / "vozes" / idioma / f"{id_}.ogg", -17)
        print("mixada", id_)
    for nome, (fazer, lufs) in BASES.items():
        if ids and nome not in ids:
            continue
        salvar(fazer(), RAIZ / "audio" / "sfx" / f"{nome}.ogg", lufs)
        print("base", nome)


if __name__ == "__main__":
    main()
