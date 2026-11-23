"""Cinzalar: serpe vulcânica que mergulha do céu envolta em brasas (Cinzas, Brasa + Tempestade).

Ficha: design/conteudo/criaturas-modelos.md. Esqueleto de serpente alada: corpo longo em S, sem pernas, flutuando,
com as asas de membrana nos ossos dos braços (dedos longos e a membrana presa entre eles e o corpo). A silhueta em
"S" no ar é o que a separa da Aerisca.
"""
from mathutils import Vector

NOME = "Cinzalar"
CORPO = "serpente"

# Paleta (sRGB). O vermelho-brasa é a cor do Cinzalar de primitivas; o laranja, a cor_detalhe dele.
ESCAMA = (0.77, 0.23, 0.14)
ESCAMA_ESCURA = (0.30, 0.10, 0.09)
VENTRE = (1.00, 0.70, 0.28)
MEMBRANA = (0.55, 0.14, 0.10)
BRASA = (1.00, 0.52, 0.12)
BRASA_CLARA = (1.00, 0.84, 0.36)
CHIFRE = (0.18, 0.13, 0.12)
PRETO = (0.04, 0.03, 0.03)

NOS = [
    ("bacia", (0, 0.30, 1.00), 0.16, None),
    ("lombo", (0, 0.06, 1.05), 0.18, "bacia"),
    ("peito", (0, -0.18, 1.10), 0.19, "lombo"),
    ("cernelha", (0, -0.40, 1.20), 0.15, "peito"),
    ("pescoco", (0, -0.58, 1.36), 0.11, "cernelha"),
    ("cabeca", (0, -0.72, 1.50), 0.14, "pescoco"),
    ("focinho", (0, -0.90, 1.48), 0.09, "cabeca"),
    ("nariz", (0, -1.00, 1.45), 0.05, "focinho"),
    ("cauda0", (0, 0.52, 0.96), 0.14, "bacia"),
    ("cauda1", (0, 0.78, 0.92), 0.115, "cauda0"),
    ("cauda2", (0, 1.04, 0.93), 0.09, "cauda1"),
    ("cauda3", (0, 1.28, 0.99), 0.07, "cauda2"),
    ("cauda4", (0, 1.48, 1.08), 0.05, "cauda3"),
    ("cauda5", (0, 1.64, 1.20), 0.035, "cauda4"),
]
for lado, s in (("L", 1.0), ("R", -1.0)):
    NOS += [
        # Asas de membrana: braço curto, dedo longo.
        (f"ombro.{lado}", (s * 0.15, -0.26, 1.22), 0.08, "peito"),
        (f"cotovelo.{lado}", (s * 0.48, -0.20, 1.40), 0.055, f"ombro.{lado}"),
        (f"pulso.{lado}", (s * 0.80, -0.12, 1.40), 0.04, f"cotovelo.{lado}"),
        (f"pata_d.{lado}", (s * 0.88, -0.10, 1.39), 0.035, f"pulso.{lado}"),
        (f"dedos_d.{lado}", (s * 1.00, -0.06, 1.38), 0.025, f"pata_d.{lado}"),
    ]


def pintar(osso, p, n, P):
    """Escamas vermelhas com anéis escuros, ventre laranja aceso e a ponta da cauda em brasa."""
    if osso.startswith("Tail") or osso in ("Hips", "Spine", "Chest", "Neck"):
        if n.z < -0.35:
            return VENTRE, 0.35  # ventre de brasa
        if (p.y * 7.0) % 1.0 < 0.14:
            return ESCAMA_ESCURA
        if osso == "Tail5":
            return BRASA, 0.8
        return ESCAMA
    if osso == "Head":
        return ESCAMA_ESCURA if n.z > 0.4 else ESCAMA
    return ESCAMA_ESCURA  # braço-asa


def pecas(cone, esfera, P, caixa=None):
    for lado, s in (("L", 1.0), ("R", -1.0)):
        # Membrana: lâminas finas do braço-asa até o corpo, como os dedos de um morcego.
        for i, (osso, base_y, comprimento) in enumerate(((f"UpperArm.{lado}", -0.22, 0.50), (f"Forearm.{lado}", -0.16, 0.58),
                (f"Forearm.{lado}", -0.12, 0.52), (f"Hand.{lado}", -0.08, 0.44))):
            x = s * (0.30 + 0.20 * i)
            cone(f"Membrana{i}.{lado}", osso, (x, base_y, 1.38), (x * 0.82, base_y + comprimento, 1.24), 0.20, MEMBRANA, BRASA,
                0.08, brilho=0.15, lamina=(0, 0, 1))
        # Garra na dobra da asa.
        pulso = P[f"pulso.{lado}"]
        cone(f"GarraAsa.{lado}", f"Hand.{lado}", pulso, pulso + Vector((s * 0.04, -0.10, 0.06)), 0.025, CHIFRE, PRETO,
            segmentos=6)
        # Chifres para trás.
        cone(f"Chifre.{lado}", "Head", (s * 0.08, -0.68, 1.60), (s * 0.16, -0.42, 1.78), 0.05, CHIFRE, BRASA, brilho=0.3)
        # Olhos em brasa.
        esfera(f"Olho.{lado}", "Head", (s * 0.08, -0.84, 1.55), 0.03, BRASA_CLARA, (1.3, 0.7, 0.8), brilho=1.0)
    # Crista de brasa ao longo do dorso.
    for i, (osso, nome_no) in enumerate((("Neck", "pescoco"), ("Chest", "cernelha"), ("Chest", "peito"), ("Spine", "lombo"),
            ("Hips", "bacia"), ("Tail1", "cauda0"), ("Tail2", "cauda1"), ("Tail3", "cauda2"))):
        no = P[nome_no]
        cone(f"Crista{i}", osso, no + Vector((0, -0.02, 0.0)), no + Vector((0, 0.10, 0.18 - i * 0.012)), 0.05, BRASA,
            BRASA_CLARA, 0.3, brilho=0.5)
    # Ponta da cauda: chama em leque.
    ponta = P["cauda5"]
    for i, (dx, dz) in enumerate(((0.0, 0.16), (0.08, 0.08), (-0.08, 0.08))):
        cone(f"ChamaCauda{i}", "Tail5", ponta, ponta + Vector((dx, 0.18, dz)), 0.05, BRASA, BRASA_CLARA, brilho=1.0)
