"""Compara dois GLB (antigo x novo) no que o jogo depende: nós do esqueleto (nomes, hierarquia, TRS de repouso),
juntas da pele e matrizes de bind, animações (nomes, duração, canais) e os valores amostrados das animações.
Também resume a malha (triângulos, atributos). Python puro + numpy. Sai com 1 se algo do contrato diferir.

Uso: python glb_comparar.py <antigo.glb> <novo.glb> [--permitir-repouso Osso1,Osso2,...]
--permitir-repouso: ossos cujo DESCANSO mudou de propósito (ajuste aprovado e documentado). Para eles a diferença de
TRS de repouso, de matriz de bind e dos VALORES de translação/rotação das animações vira aviso (o valor animado no
glTF é a transformação local completa, que muda junto com o descanso); nomes, hierarquia, canais e durações
continuam obrigatórios.
"""
import json, struct, sys
import numpy as np

TIPOS = {5126: np.float32, 5123: np.uint16, 5125: np.uint32, 5121: np.uint8, 5122: np.int16, 5120: np.int8}
COMP = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}


def ler(caminho):
    dados = open(caminho, "rb").read()
    _magic, _ver, _tam = struct.unpack_from("<III", dados, 0)
    tam_json, _ = struct.unpack_from("<II", dados, 12)
    js = json.loads(dados[20:20 + tam_json])
    off = 20 + tam_json
    tam_bin, _ = struct.unpack_from("<II", dados, off)
    binario = dados[off + 8: off + 8 + tam_bin]
    return js, binario


def acessor(js, binario, i):
    a = js["accessors"][i]
    bv = js["bufferViews"][a["bufferView"]]
    tipo = TIPOS[a["componentType"]]
    n = COMP[a["type"]]
    ini = bv.get("byteOffset", 0) + a.get("byteOffset", 0)
    passo = bv.get("byteStride", 0)
    tam = np.dtype(tipo).itemsize * n
    if passo and passo != tam:
        linhas = [np.frombuffer(binario, tipo, n, ini + k * passo) for k in range(a["count"])]
        arr = np.array(linhas)
    else:
        arr = np.frombuffer(binario, tipo, a["count"] * n, ini).reshape(a["count"], n)
    if a.get("normalized") and tipo != np.float32:
        arr = arr.astype(np.float64) / np.iinfo(tipo).max
    return arr.astype(np.float64)


def resumo(caminho):
    js, b = ler(caminho)
    nos = js["nodes"]
    pele = js["skins"][0]
    juntas = [nos[j]["name"] for j in pele["joints"]]
    pai = {}
    for i, no in enumerate(nos):
        for f in no.get("children", []):
            pai[f] = i
    ossos = {}
    for j in pele["joints"]:
        no = nos[j]
        ossos[no["name"]] = {
            "pai": nos[pai[j]]["name"] if j in pai else None,
            "t": no.get("translation", [0, 0, 0]), "r": no.get("rotation", [0, 0, 0, 1]), "s": no.get("scale", [1, 1, 1]),
        }
    ibm = acessor(js, b, pele["inverseBindMatrices"])
    anims = {}
    for an in js.get("animations", []):
        canais = {}
        dur = 0.0
        for c in an["channels"]:
            s = an["samplers"][c["sampler"]]
            t = acessor(js, b, s["input"]).ravel()
            v = acessor(js, b, s["output"])
            dur = max(dur, float(t.max()))
            canais[(nos[c["target"]["node"]]["name"], c["target"]["path"])] = (t, v)
        anims[an["name"]] = {"duracao": dur, "canais": canais}
    malhas = []
    for m in js["meshes"]:
        for p in m["primitives"]:
            idx = js["accessors"][p["indices"]]["count"] if "indices" in p else 0
            malhas.append({"nome": m.get("name"), "tris": idx // 3, "atributos": sorted(p["attributes"].keys()),
                           "verts": js["accessors"][p["attributes"]["POSITION"]]["count"]})
    raiz = [nos[i]["name"] for i in js["scenes"][0]["nodes"]]
    return {"js": js, "juntas": juntas, "ossos": ossos, "ibm": ibm, "anims": anims, "malhas": malhas, "raiz": raiz,
            "nos": [n["name"] for n in nos]}


def quat_dist(a, b):
    a, b = np.asarray(a), np.asarray(b)
    return float(np.min([np.abs(a - b).max(), np.abs(a + b).max()]))


def main():
    antigo, novo = resumo(sys.argv[1]), resumo(sys.argv[2])
    permitir = set()
    if "--permitir-repouso" in sys.argv:
        permitir = set(sys.argv[sys.argv.index("--permitir-repouso") + 1].split(","))
    erros, avisos = [], []
    print("raiz antigo", antigo["raiz"], "novo", novo["raiz"])
    print("nós antigo", antigo["nos"]) ; print("nós novo  ", novo["nos"])
    if antigo["juntas"] != novo["juntas"]:
        erros.append(f"juntas diferentes: {antigo['juntas']} x {novo['juntas']}")
    for nome, o in antigo["ossos"].items():
        n = novo["ossos"].get(nome)
        if n is None:
            erros.append(f"osso {nome} sumiu"); continue
        if o["pai"] != n["pai"]:
            erros.append(f"{nome}: pai {o['pai']} -> {n['pai']}")
        dt = float(np.abs(np.subtract(o["t"], n["t"])).max())
        dr = quat_dist(o["r"], n["r"])
        ds = float(np.abs(np.subtract(o["s"], n["s"])).max())
        if dt > 1e-4 or dr > 1e-4 or ds > 1e-4:
            (avisos if nome in permitir else erros).append(f"{nome}: repouso difere (dt={dt:.2e} dr={dr:.2e} ds={ds:.2e})")
    if antigo["ibm"].shape == novo["ibm"].shape:
        d = float(np.abs(antigo["ibm"] - novo["ibm"]).max())
        print(f"matrizes de bind: diferença máx {d:.2e}")
        if d > 1e-4:
            ruins = [antigo["juntas"][i] for i in range(len(antigo["juntas"]))
                     if np.abs(antigo["ibm"][i] - novo["ibm"][i]).max() > 1e-4]
            fora = [n for n in ruins if n not in permitir]
            (erros if fora else avisos).append(f"inverseBindMatrices diferem ({d:.2e}) em {ruins}")
    for nome, a in sorted(antigo["anims"].items()):
        b = novo["anims"].get(nome)
        if b is None:
            erros.append(f"animação {nome} sumiu"); continue
        linha = f"{nome:15s} {a['duracao']:.4f}s -> {b['duracao']:.4f}s  canais {len(a['canais'])} -> {len(b['canais'])}"
        if abs(a["duracao"] - b["duracao"]) > 1e-3:
            erros.append(f"{nome}: duração {a['duracao']:.4f} -> {b['duracao']:.4f}")
        # Valores: amostra o canal novo nos tempos do antigo (interpolação linear por componente; quaternions perto).
        pior = 0.0
        for chave, (t, v) in a["canais"].items():
            if chave[0] in permitir and chave[1] in ("translation", "rotation"):
                if chave not in b["canais"] and np.abs(v - v[0]).max() > 1e-4:
                    erros.append(f"{nome}: canal {chave} sumiu")
                continue
            if chave not in b["canais"]:
                # canal constante removido pelo exportador: aceitável se o antigo for constante igual ao repouso
                if np.abs(v - v[0]).max() > 1e-4:
                    erros.append(f"{nome}: canal {chave} sumiu e não é constante")
                continue
            t2, v2 = b["canais"][chave]
            for k in range(v.shape[1]):
                vi = np.interp(t, t2, v2[:, k])
                dif = np.abs(vi - v[:, k])
                if chave[1] == "rotation":
                    dif = np.minimum(dif, np.abs(-np.interp(t, t2, v2[:, k]) - v[:, k]))
                pior = max(pior, float(dif.max()))
        linha += f"  dif. máx valores {pior:.2e}"
        if pior > 2e-3:
            erros.append(f"{nome}: valores diferem até {pior:.3f}")
        print(linha)
    for nome in novo["anims"]:
        if nome not in antigo["anims"]:
            avisos.append(f"animação nova inesperada: {nome}")
    print("malhas antigo", antigo["malhas"]); print("malhas novo  ", novo["malhas"])
    for e in avisos: print("AVISO", e)
    for e in erros: print("ERRO", e)
    print("RESULTADO", "OK" if not erros else f"{len(erros)} ERROS")
    sys.exit(1 if erros else 0)


if __name__ == "__main__":
    main()
