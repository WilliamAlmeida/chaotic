"""Mini-gerador de cenas .tscn (texto) do Godot 4, usado por gerar_salao.py.

Compõe primitivas do Godot com o cel shading do projeto (shaders/toon.gdshader + shaders/contorno.gdshader)
e, para gastar poucas chamadas de desenho, junta em lotes (MultiMeshInstance3D) as peças que têm a mesma
malha canônica e o mesmo tipo de material debaixo do mesmo nó real:

- caixas, cilindros retos, esferas, octaedros e prismas viram uma malha unitária + escala por instância;
- peças toon sem emissão dividem UM material: a cor de cada peça vai na cor da instância do MultiMesh
  (o toon.gdshader lê COLOR quando `usar_cor_vertice` está ligado);
- "quadros" (Cena.quadro) são pivôs só do gerador: não viram nó, só compõem a transformação.

Não é para rodar sozinho: rode `python ferramentas/gerar_salao.py` a partir de prototipo/ (ou de qualquer pasta).
"""
import math
import os

# Pasta do projeto Godot (prototipo/), achada a partir deste arquivo.
RAIZ = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
TOON = "res://shaders/toon.gdshader"
CONTORNO = "res://shaders/contorno.gdshader"
CRISTAL = "res://shaders/salao_cristal.gdshader"
CRISTAL_CONTORNO = "res://shaders/salao_cristal_contorno.gdshader"

# Peça que brilha: a base fica mais escura e a emissão é moderada, para a cor não estourar em branco.
BASE_DA_LUZ = 0.55
FORCA_DA_LUZ = 0.75


def num(x):
    if isinstance(x, bool):
        return "true" if x else "false"
    if isinstance(x, int):
        return str(x)
    s = f"{x:.5f}".rstrip("0").rstrip(".")
    return "0" if s in ("-0", "") else s


def val(x):
    if isinstance(x, (bool, int, float)):
        return num(x)
    if isinstance(x, str):
        return x
    if isinstance(x, T):
        return x.texto()
    if isinstance(x, (tuple, list)):
        nome = {2: "Vector2", 3: "Vector3", 4: "Color"}[len(x)]
        return f"{nome}({', '.join(num(float(i)) for i in x)})"
    raise TypeError(x)


def q(texto):
    return '"' + texto.replace("\\", "\\\\").replace('"', '\\"') + '"'


def cor(c, a=1.0):
    return (c[0], c[1], c[2], a)


def srgb_para_linear(v):
    return v / 12.92 if v <= 0.04045 else ((v + 0.055) / 1.055) ** 2.4


class T:
    """Transformação 3D (base 3x3 em linhas + origem), como o Transform3D do Godot."""
    __slots__ = ("m", "o")

    def __init__(self, m=None, o=None):
        self.m = m if m is not None else [[1.0, 0.0, 0.0], [0.0, 1.0, 0.0], [0.0, 0.0, 1.0]]
        self.o = o if o is not None else [0.0, 0.0, 0.0]

    @staticmethod
    def de(pos=(0, 0, 0), rot=(0, 0, 0), esc=1.0):
        """Posição, giro em graus (ordem YXZ do Godot) e escala (número ou trio)."""
        if isinstance(esc, (int, float)):
            esc = (esc, esc, esc)
        rx, ry, rz = (math.radians(a) for a in rot)
        cx, sx, cy, sy, cz, sz = math.cos(rx), math.sin(rx), math.cos(ry), math.sin(ry), math.cos(rz), math.sin(rz)
        m_y = [[cy, 0, sy], [0, 1, 0], [-sy, 0, cy]]
        m_x = [[1, 0, 0], [0, cx, -sx], [0, sx, cx]]
        m_z = [[cz, -sz, 0], [sz, cz, 0], [0, 0, 1]]

        def mul(a, b):
            return [[sum(a[i][k] * b[k][j] for k in range(3)) for j in range(3)] for i in range(3)]

        m = mul(mul(m_y, m_x), m_z)
        return T([[m[i][j] * esc[j] for j in range(3)] for i in range(3)], [float(p) for p in pos])

    def __mul__(self, b):
        m = [[sum(self.m[i][k] * b.m[k][j] for k in range(3)) for j in range(3)] for i in range(3)]
        o = [sum(self.m[i][k] * b.o[k] for k in range(3)) + self.o[i] for i in range(3)]
        return T(m, o)

    def escalada(self, esc):
        return self * T([[esc[0], 0, 0], [0, esc[1], 0], [0, 0, esc[2]]])

    def escala(self):
        """Comprimento de cada eixo da base (a escala embutida)."""
        return tuple(math.sqrt(sum(self.m[i][j] ** 2 for i in range(3))) for j in range(3))

    def sem_escala(self):
        e = self.escala()
        return T([[self.m[i][j] / e[j] for j in range(3)] for i in range(3)], list(self.o))

    def identidade(self):
        return self.texto() == "Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, 0, 0, 0)"

    def texto(self):
        valores = [self.m[i][j] for i in range(3) for j in range(3)] + list(self.o)
        return "Transform3D(" + ", ".join(num(float(x)) for x in valores) + ")"

    def linhas_3x4(self):
        """12 floats no formato do buffer do MultiMesh (cada linha da base seguida da origem)."""
        return [x for i in range(3) for x in (self.m[i][0], self.m[i][1], self.m[i][2], self.o[i])]


class Cena:
    def __init__(self, raiz, tipo="Node3D", script=None, material_em="material_override", lotes=True, **props):
        self.ext = {}
        self.subs = []
        self.cache = {}
        self.nos = []
        self.material_em = material_em
        self.lotes_ativos = lotes
        # caminho (real ou de quadro) -> (caminho do nó real que o contém, transformação até esse nó)
        self.quadros = {".": (".", T())}
        self.nomes = set()
        self.lotes = {}
        p = {}
        if script:
            p["script"] = self.ext_res("Script", script)
        p.update(props)
        self.nos.append(f'[node name="{raiz}" type="{tipo}"]\n' + self._props(p))

    # --- recursos ---
    def ext_res(self, tipo, caminho):
        chave = (tipo, caminho)
        if chave not in self.ext:
            self.ext[chave] = f"e{len(self.ext) + 1}"
        return f'ExtResource("{self.ext[chave]}")'

    def sub(self, tipo, props, chave=None):
        if chave is not None and chave in self.cache:
            return self.cache[chave]
        ident = f"s{len(self.subs) + 1}"
        self.subs.append(f'[sub_resource type="{tipo}" id="{ident}"]\n' + self._props(props))
        ref = f'SubResource("{ident}")'
        if chave is not None:
            self.cache[chave] = ref
        return ref

    def _props(self, props):
        return "".join(f"{k} = {val(v)}\n" for k, v in props.items())

    # --- materiais (descritores; o recurso só nasce quando a peça é gravada) ---
    def toon(self, c, contorno=True):
        return ("toon", tuple(c), bool(contorno))

    def luz(self, c, forca=FORCA_DA_LUZ, contorno=False):
        return ("luz", tuple(c), float(forca), bool(contorno))

    def cristal(self, c, fase=0.0, amplitude=0.12, giro=0.1, periodo=3.5, contorno=True):
        """Cristal animado no shader (salao_cristal): gira e flutua sem nó nem script por peça."""
        return ("cristal", tuple(c), bool(contorno), (float(fase), float(amplitude), float(giro), float(periodo)))

    def shader(self, caminho, local=False, prioridade=0, **params):
        p = {}
        if local:
            p["resource_local_to_scene"] = True
        p["render_priority"] = prioridade
        p["shader"] = self.ext_res("Shader", caminho)
        for k, v in params.items():
            p[f"shader_parameter/{k}"] = v
        chave = None if local else ("shader", caminho, prioridade, tuple(sorted((k, str(v)) for k, v in params.items())))
        return ("ref", self.sub("ShaderMaterial", p, chave))

    def _contorno(self, px=2.2):
        return self.sub("ShaderMaterial", {
            "render_priority": 0,
            "shader": self.ext_res("Shader", CONTORNO),
            "shader_parameter/espessura_px": float(px),
        }, ("contorno", px))

    def _mat_toon(self, c, contorno, emissao=None, forca=0.0, por_instancia=False):
        chave = ("toon", c, contorno, emissao, forca, por_instancia)
        if chave in self.cache:
            return self.cache[chave]
        p = {"render_priority": 0}
        if contorno:
            p["next_pass"] = self._contorno()
        p["shader"] = self.ext_res("Shader", TOON)
        p["shader_parameter/cor"] = cor(c)
        if emissao:
            p["shader_parameter/emissao"] = cor(emissao)
            p["shader_parameter/forca_emissao"] = float(forca)
        if por_instancia:
            p["shader_parameter/usar_cor_vertice"] = True
        return self.sub("ShaderMaterial", p, chave)

    def _mat_cristal(self, contorno):
        p = {"render_priority": 0}
        if contorno:
            p["next_pass"] = self.sub("ShaderMaterial", {
                "render_priority": 0, "shader": self.ext_res("Shader", CRISTAL_CONTORNO)}, "cristal_contorno")
        p["shader"] = self.ext_res("Shader", CRISTAL)
        return self.sub("ShaderMaterial", p, ("cristal", contorno))

    def _material(self, mat, por_instancia=False):
        """Recurso de material de um descritor (None = sem material)."""
        if mat is None:
            return None
        tipo = mat[0]
        if tipo == "ref":
            return mat[1]
        if tipo == "toon":
            return self._mat_toon((1.0, 1.0, 1.0) if por_instancia else mat[1], mat[2], por_instancia=por_instancia)
        if tipo == "luz":
            base = tuple(round(x * BASE_DA_LUZ, 3) for x in mat[1])
            return self._mat_toon(base, mat[3], emissao=mat[1], forca=mat[2])
        if tipo == "cristal":
            return self._mat_cristal(mat[2])
        raise ValueError(mat)

    # --- malhas (descritores) ---
    def caixa(self, x, y, z):
        return ("caixa", x, y, z)

    def cilindro(self, topo, base, altura, seg=16, tampas=True):
        return ("cil", topo, base, altura, seg, tampas)

    def esfera(self, raio, altura=None, seg=16, aneis=8, hemi=False):
        return ("esf", raio, altura if altura is not None else (raio if hemi else raio * 2), seg, aneis, hemi)

    def octaedro(self, raio, altura):
        return ("octa", raio, altura)

    def capsula(self, raio, altura):
        return ("cap", raio, altura)

    def toro(self, dentro, fora, aneis=32, seg=12):
        return ("toro", dentro, fora, aneis, seg)

    def prisma(self, x, y, z):
        return ("prisma", x, y, z)

    def plano(self, x, z):
        return ("plano", x, z)

    def quad(self, x, y):
        return ("quad", x, y)

    def malha_res(self, d):
        """Recurso de malha com as medidas exatas do descritor."""
        tipo = d[0]
        if tipo == "caixa":
            return self.sub("BoxMesh", {"size": d[1:4]}, d)
        if tipo == "cil":
            p = {"top_radius": float(d[1]), "bottom_radius": float(d[2]), "height": float(d[3]),
                 "radial_segments": d[4], "rings": 1}
            if not d[5]:
                p["cap_top"] = False
                p["cap_bottom"] = False
            return self.sub("CylinderMesh", p, d)
        if tipo == "esf":
            p = {"radius": float(d[1]), "height": float(d[2]), "radial_segments": d[3], "rings": d[4]}
            if d[5]:
                p["is_hemisphere"] = True
            return self.sub("SphereMesh", p, d)
        if tipo == "octa":
            return self.sub("SphereMesh", {"radius": float(d[1]), "height": float(d[2]), "radial_segments": 4,
                                           "rings": 1}, d)
        if tipo == "cap":
            return self.sub("CapsuleMesh", {"radius": float(d[1]), "height": float(d[2]), "radial_segments": 12,
                                            "rings": 4}, d)
        if tipo == "toro":
            return self.sub("TorusMesh", {"inner_radius": float(d[1]), "outer_radius": float(d[2]), "rings": d[3],
                                          "ring_segments": d[4]}, d)
        if tipo == "prisma":
            return self.sub("PrismMesh", {"size": d[1:4]}, d)
        if tipo == "plano":
            return self.sub("PlaneMesh", {"size": d[1:3]}, d)
        if tipo == "quad":
            return self.sub("QuadMesh", {"size": d[1:3]}, d)
        raise ValueError(d)

    @staticmethod
    def _canonica(d):
        """(descritor da malha unitária, escala por eixo) para as formas que aceitam escala sem estragar a
        normal: caixa, cilindro reto com tampas, esfera inteira, octaedro e prisma. As outras ficam exatas."""
        tipo = d[0]
        if tipo == "caixa":
            return ("caixa", 1, 1, 1), (d[1], d[2], d[3])
        if tipo == "cil" and d[1] == d[2] and d[5] and d[1] > 0:
            seg = d[4]
            seg = seg if seg <= 6 else 8 if seg <= 10 else 12 if seg <= 16 else seg
            return ("cil", 0.5, 0.5, 1, seg, True), (d[1] * 2, d[3], d[1] * 2)
        if tipo == "esf" and not d[5] and abs(d[2] - d[1] * 2) < 1e-6:
            seg, aneis = (12, 6) if d[3] >= 12 else (8, 4)
            return ("esf", 0.5, 1, seg, aneis, False), (d[1] * 2, d[1] * 2, d[1] * 2)
        if tipo == "octa":
            return ("octa", 0.5, 1), (d[1] * 2, d[2], d[1] * 2)
        if tipo == "prisma":
            return ("prisma", 1, 1, 1), (d[1], d[2], d[3])
        return d, (1, 1, 1)

    # --- nós ---
    def _nome_unico(self, real, nome):
        base, n = nome, 2
        while (real, nome) in self.nomes:
            nome = f"{base}{n}"
            n += 1
        self.nomes.add((real, nome))
        return nome

    def _resolver(self, pai, nome):
        """(nó real pai, transformação do quadro, nome do nó real) para um filho de `pai`."""
        if pai is None:
            raise ValueError("use pai='.' para filhos da raiz")
        real, t = self.quadros[pai]
        if pai != real:
            prefixo = pai if real == "." else pai[len(real) + 1:]
            nome = prefixo.replace("/", "_") + "_" + nome
        return real, t, self._nome_unico(real, nome)

    def quadro(self, nome, pai, pos=(0, 0, 0), rot=(0, 0, 0), esc=1.0):
        """Pivô só do gerador (não vira nó): as peças debaixo dele entram no lote do nó real mais próximo."""
        real, t = self.quadros[pai]
        chave = nome if pai == "." else f"{pai}/{nome}"
        n = 2
        while chave in self.quadros:
            chave = (nome if pai == "." else f"{pai}/{nome}") + str(n)
            n += 1
        self.quadros[chave] = (real, t * T.de(pos, rot, esc))
        return chave

    def no(self, nome, tipo="Node3D", pai=None, pos=(0, 0, 0), rot=(0, 0, 0), esc=1.0, inst=None, script=None,
           grupos=None, espacial=True, sem_escala=False, **props):
        real, t, nome = self._resolver(pai, nome)
        cab = f'[node name="{nome}"'
        if inst is None:
            cab += f' type="{tipo}"'
        cab += f' parent="{real}"'
        if inst is not None:
            cab += f' instance={self.ext_res("PackedScene", inst)}'
        if grupos:
            cab += " groups=[" + ", ".join(q(g) for g in grupos) + "]"
        cab += "]\n"
        p = {}
        if espacial:
            total = t * T.de(pos, rot, esc)
            if sem_escala:
                total = total.sem_escala()
            if not total.identidade():
                p["transform"] = total.texto()
        if script:
            p["script"] = self.ext_res("Script", script)
        p.update(props)
        self.nos.append(cab + self._props(p))
        caminho = nome if real == "." else f"{real}/{nome}"
        self.quadros[caminho] = (caminho, T())
        return caminho

    def malha(self, nome, pai, mesh, mat, pos=(0, 0, 0), rot=(0, 0, 0), esc=1.0, sombra=None, **props):
        """Peça de malha. Sem `props`, entra num lote; a sombra, se não for dita, acompanha o contorno
        (peça pequena sem contorno não projeta sombra)."""
        tipo_mat = mat[0] if mat is not None else None
        contorno = bool(mat[2]) if tipo_mat in ("toon", "cristal") else bool(mat[3]) if tipo_mat == "luz" else False
        if sombra is None:
            sombra = contorno and tipo_mat == "toon"
        if not self.lotes_ativos or props or mat is None:
            p = {"mesh": self.malha_res(mesh)}
            if mat is not None:
                p[self.material_em] = self._material(mat)
            if not sombra:
                p["cast_shadow"] = 0
            p.update(props)
            return self.no(nome, "MeshInstance3D", pai, pos, rot, esc, **p)
        real, t = self.quadros[pai]
        if tipo_mat == "ref":
            canonica, escala = mesh, (1, 1, 1)
            grupo = mat
        else:
            canonica, escala = self._canonica(mesh)
            grupo = (tipo_mat, contorno) if tipo_mat in ("toon", "cristal") else mat
        chave = (real, canonica, grupo, sombra)
        self.lotes.setdefault(chave, []).append((nome, (t * T.de(pos, rot, esc)).escalada(escala), mat))
        return None

    def cru(self, texto):
        self.nos.append(texto.strip("\n") + "\n")

    # --- gravação ---
    def _gravar_lotes(self):
        for (real, canonica, grupo, sombra), pecas in self.lotes.items():
            tipo = grupo[0]
            mesh = self.malha_res(canonica)
            extra = {} if sombra else {"cast_shadow": 0}
            if len(pecas) == 1 and tipo != "cristal":
                nome, t, mat = pecas[0]
                p = {"mesh": mesh, self.material_em: self._material(mat)}
                p.update(extra)
                self.no(nome, "MeshInstance3D", real, transform=t, espacial=False, **p)
                continue
            buffer = []
            for _nome, t, mat in pecas:
                buffer += t.linhas_3x4()
                if tipo == "toon":
                    # A cor da instância chega ao shader convertida de sRGB para linear (~ ^2,2) e o
                    # toon.gdshader desfaz uma conversão com pow(COLOR, 1/2,2) (feito para cor de vértice de
                    # glTF). As duas se anulam: o valor gravado aqui tem de ser a cor já linear.
                    buffer += [srgb_para_linear(v) for v in mat[1]] + [1.0]
                elif tipo == "cristal":
                    # O salao_cristal.gdshader usa COLOR direto: grava em sRGB e o motor lineariza.
                    buffer += list(mat[1]) + [1.0] + list(mat[3])
            mm = {"transform_format": 1}
            if tipo in ("toon", "cristal"):
                mm["use_colors"] = True
            if tipo == "cristal":
                mm["use_custom_data"] = True
            mm["instance_count"] = len(pecas)
            mm["mesh"] = mesh
            mm["buffer"] = "PackedFloat32Array(" + ", ".join(num(float(x)) for x in buffer) + ")"
            multi = self.sub("MultiMesh", mm)
            material = self._material(pecas[0][2], por_instancia=(tipo == "toon"))
            if tipo == "cristal":
                extra["extra_cull_margin"] = 1.0
            nome = "Lote" + {"caixa": "Caixas", "cil": "Cilindros", "esf": "Esferas", "octa": "Cristais",
                             "prisma": "Prismas", "cap": "Capsulas", "toro": "Aros"}.get(canonica[0], "Pecas")
            self.no(nome, "MultiMeshInstance3D", real, espacial=False, multimesh=multi, material_override=material,
                    **extra)
        self.lotes = {}

    def salvar(self, caminho_res):
        self._gravar_lotes()
        destino = os.path.join(RAIZ, caminho_res.replace("res://", "").replace("/", os.sep))
        os.makedirs(os.path.dirname(destino), exist_ok=True)
        partes = ["[gd_scene format=3]\n"]
        if self.ext:
            partes.append("".join(f'[ext_resource type="{t}" path="{c}" id="{i}"]\n' for (t, c), i in self.ext.items()))
        partes.extend(self.subs)
        partes.extend(self.nos)
        with open(destino, "w", encoding="utf-8", newline="\n") as f:
            f.write("\n".join(partes))
        print(f"gravado {caminho_res}: {len(self.nos)} nos")
