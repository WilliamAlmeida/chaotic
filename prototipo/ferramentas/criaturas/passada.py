"""
Passada das criaturas com pernas: refaz as pernas do andar e do correr para as patas acompanharem o chão, em vez de
escorregar (a criatura parecia arrastada). O tronco, os braços soltos, a cabeça e a cauda continuam os do clipe do corpo;
aqui só mudam a altura do corpo e as pernas, por cinemática inversa no esqueleto da própria criatura.

Uso (em gerar_criatura.py): cada espécie com pernas declara PASSADA = {"andar": Ciclo(...), "correr": Ciclo(...)}. A
velocidade natural do clipe (velocidade_natural) vai para a cena do monstro (ModeloGlb, grupo "Passada"):
    ~/.venvs/bpy/bin/python passada.py <id> [<id>...]   (no WSL, nesta pasta; atualiza a cena)
O Fumarel tem andar e correr próprios (fumarel.py) e só usa os ajudantes daqui.
"""
import math
from dataclasses import dataclass, field

FPS = 30


@dataclass
class Ciclo:
    """Passada de um clipe. Medidas em metros do modelo, antes da escala."""
    passo: float  # quanto a pata recua enquanto apoia
    apoio: float  # fração do ciclo em que cada pata apoia
    inicios: dict  # {pata: instante (0 a 1) em que pousa}; patas "L"/"R" = braços, "TL"/"TR" = pernas
    quadros: int = 24
    desce: float = 0.06  # quanto o corpo baixa (dá alcance às pernas)
    balanco: float = 0.02  # sobe e desce do corpo
    alto: float = 0.25  # instante em que o corpo está mais alto (repete meio ciclo depois)
    altura: float = 0.12  # quanto a pata sobe no ar
    giro: float = 30.0  # graus que o calcanhar ergue ao empurrar
    giro_braco: float = 25.0
    centro: float = 0.03  # desloca o apoio para trás do repouso
    dedos: float = 0.16  # do pulso à ponta dos dedos da pata da frente
    abrir: dict = field(default_factory=dict)  # {pata: m para fora}


def velocidade_natural(ciclo, escala):
    """m/s em que o chão corre sob as patas com o clipe no ritmo normal."""
    return ciclo.passo * escala / (ciclo.apoio * ciclo.quadros / FPS)


def _suave(k):
    k = max(0.0, min(1.0, k))
    return k * k * (3 - 2 * k)


def _giro(lista):
    """Quaternion de uma lista [(eixo, graus)], na mesma ordem do gerador (o primeiro da lista gira primeiro)."""
    from mathutils import Quaternion
    q = Quaternion()
    for eixo, graus in lista:
        q = Quaternion(_vetor(*eixo).normalized(), math.radians(graus)) @ q
    return q


def _junta(pai, q, cabeca, loc=(0.0, 0.0, 0.0)):
    """Transformação (giro, deslocamento) do osso no espaço do esqueleto: gira em torno da própria cabeça e herda a
    do pai."""
    qp, tp = pai
    t = cabeca + _vetor(*loc) - q @ cabeca
    return qp @ q, qp @ t + tp


def _angulo(v):
    """Ângulo no plano yz, no sentido do giro positivo em X (de y para z)."""
    return math.atan2(v[1], v[0])


def _normal(ang):
    return (ang + math.pi) % math.tau - math.pi


def _ik2(r1, r2, alvo):
    """Dois ossos no plano yz. r1: ponta do 1º osso em repouso; r2: ponta do 2º; alvo: onde a ponta do 2º deve ir
    (tudo relativo à raiz, só y e z). Devolve os giros em X (radianos) do 1º e do 2º osso, dobrando para o mesmo lado
    do repouso. Fora do alcance, estica na direção do alvo."""
    a1 = (r1.y, r1.z)
    a2 = (r2.y - r1.y, r2.z - r1.z)
    l1, l2 = math.hypot(*a1), math.hypot(*a2)
    d = max(1e-6, math.hypot(*alvo))
    d2 = min(max(d, abs(l1 - l2) + 1e-4), (l1 + l2) * 0.9995)
    ty, tz = alvo[0] * d2 / d, alvo[1] * d2 / d
    alfa = math.acos(max(-1.0, min(1.0, (l1 * l1 + d2 * d2 - l2 * l2) / (2 * l1 * d2))))
    base = math.atan2(tz, ty)
    lado = r2.y * a1[1] - r2.z * a1[0]  # de que lado da reta raiz-ponta fica a dobra no repouso
    for sinal in (1.0, -1.0):
        ey, ez = l1 * math.cos(base + sinal * alfa), l1 * math.sin(base + sinal * alfa)
        if (ty * ez - tz * ey) * lado > 0:
            break
    g1 = _normal(_angulo((ey, ez)) - _angulo(a1))
    g2 = _normal(_angulo((ty - ey, tz - ez)) - _angulo(a2) - g1)
    return g1, g2


def _vetor(*v):
    from mathutils import Vector
    return Vector(v)


def resolver(a, cabeca, pai, ossos, ponta, orientacao):
    """Giros de uma perna para o 3º osso ficar com a cabeça em `ponta` e a `orientacao` pedida (no mundo)."""
    from mathutils import Quaternion
    ex, ey = _vetor(1.0, 0.0, 0.0), _vetor(0.0, 1.0, 0.0)
    qp, tp = pai
    o1, o2, o3 = ossos
    raiz = cabeca[o1]
    v = qp.inverted() @ (ponta - tp) - raiz
    r1, r2 = cabeca[o2] - raiz, cabeca[o3] - raiz  # cotovelo/joelho e pulso/jarrete
    # O giro em X mantém x; um giro em Y depois põe o plano da pata no x do alvo.
    uz = -math.sqrt(max(1e-6, v.x * v.x + v.z * v.z - r2.x * r2.x))
    abre = _normal(math.atan2(v.x, v.z) - math.atan2(r2.x, uz))
    g1, g2 = _ik2(r1, r2, (v.y, uz))
    q3 = (qp @ Quaternion(ey, abre) @ Quaternion(ex, g1 + g2)).inverted() @ orientacao
    eixo, ang = q3.to_axis_angle()
    return {o1: [(a.X, math.degrees(g1)), (a.Y, math.degrees(abre))], o2: [(a.X, math.degrees(g2))],
        o3: [(eixo, math.degrees(ang))] if abs(ang) > 1e-6 else []}


def pata_no_ciclo(u, c, giro):
    """(dy, dz, inclinar) de uma pata; pousa em u = 0. No apoio recua em velocidade constante e, no fim, rola para a
    ponta dos dedos; depois volta pelo ar, dobrada."""
    u %= 1.0
    if u < c.apoio:
        k = u / c.apoio
        return c.centro - c.passo / 2 + c.passo * k, 0.0, giro * _suave((k - 0.45) / 0.55)
    v = (u - c.apoio) / (1 - c.apoio)
    if v < 0.35:
        inc = giro * (1 + 0.25 * _suave(v / 0.35))
    else:
        inc = giro * 1.25 * (1 - _suave((v - 0.35) / 0.5))
    return c.centro + c.passo / 2 - c.passo * _suave(v), c.altura * math.sin(math.pi * v), inc


def refazer(a, base, c, t):
    """A pose `base` do clipe com as pernas de `c` (Ciclo) no lugar das dela."""
    from mathutils import Quaternion
    ossos_pose = a.pose.bones
    cabeca = {pb.name: pb.bone.head_local.copy() for pb in ossos_pose}
    pernas = {}
    for pata in c.inicios:
        lado = pata[-1]
        pernas[pata] = ("Chest", f"UpperArm.{lado}", f"Forearm.{lado}", f"Hand.{lado}") if len(pata) == 1 else \
            ("Hips", f"Thigh.{lado}", f"Shin.{lado}", f"Foot.{lado}", f"Toe.{lado}")
    trocados = {osso for ossos in pernas.values() for osso in ossos[1:]}
    saida = {osso: valor for osso, valor in base.items() if osso not in trocados}
    z = -c.desce + c.balanco * math.cos(2 * math.tau * (t - c.alto))
    saida["Hips_loc"] = (0.0, 0.0, z / a.ALTURA)  # o gerador multiplica por ALTURA
    bacia = _junta((Quaternion(), _vetor(0, 0, 0)), _giro(saida.get("Hips", [])), cabeca["Hips"], (0, 0, z))
    lombo = _junta(bacia, _giro(saida.get("Spine", [])), cabeca["Spine"])
    peito = _junta(lombo, _giro(saida.get("Chest", [])), cabeca["Chest"])
    troncos = {"Hips": bacia, "Chest": peito}
    for pata, ossos in pernas.items():
        frente = len(ossos) == 4
        s = 1.0 if pata[-1] == "L" else -1.0
        dy, dz, inc = pata_no_ciclo(t - c.inicios[pata], c, c.giro_braco if frente else c.giro)
        q = Quaternion(_vetor(1, 0, 0), math.radians(inc))
        desloca = _vetor(s * c.abrir.get(pata, 0.0), dy, dz)
        junta = cabeca[ossos[3]]
        # Pivô: a ponta dos dedos da frente ou a bola do pé de trás. É ele que fica preso ao chão.
        pivo = _vetor(junta.x, junta.y - c.dedos, 0.0) if frente else cabeca[ossos[4]]
        saida.update(resolver(a, cabeca, troncos[ossos[0]], ossos[1:4], pivo + desloca + q @ (junta - pivo), q))
        if not frente:
            saida[ossos[4]] = [(a.X, -inc)]  # dedos rentes ao chão
    return saida


def _atualizar_cena(id_):
    import importlib
    import io
    import os
    import re
    especie = importlib.import_module(id_)
    caminho = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "cenas", "monstros", f"{id_}.tscn")
    texto = io.open(caminho, encoding="utf-8").read()
    escala = abs(float(re.search(r'name="Malha"[^\n]*\ntransform = Transform3D\(([-0-9.]+)', texto).group(1)))
    v = {nome: velocidade_natural(especie.PASSADA[nome], escala) for nome in ("andar", "correr")}
    texto = re.sub(r"(velocidade_andar|velocidade_correr|limiar_correr|ritmo_andar|ritmo_correr) = .*\n", "", texto)
    bloco = (f"velocidade_andar = {v['andar']:.3f}\nvelocidade_correr = {v['correr']:.3f}\nlimiar_correr = 3.2\n"
        "ritmo_andar = Vector2(0.4, 2.2)\nritmo_correr = Vector2(0.5, 2.6)\n")
    texto = texto.replace("encaixe_mao_dir = NodePath(", bloco + "encaixe_mao_dir = NodePath(", 1)
    io.open(caminho, "w", encoding="utf-8", newline="\n").write(texto)
    print(id_, {k: round(x, 2) for k, x in v.items()})


if __name__ == "__main__":
    import sys
    import bpy  # noqa: F401 (traz o mathutils, que as espécies importam)
    for nome_id in sys.argv[1:]:
        _atualizar_cena(nome_id)
