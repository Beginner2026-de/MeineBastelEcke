#!/usr/bin/env python3
"""Erzeugt die runden Pflanzensymbole (SVG) für alle Pflanzen aus PflanzenKatalog.NEUE_PFLANZEN.

Aufruf aus dem Projektordner:  python3 Gartenplaner/tools/pflanzen_icons.py
Vorhandene Symbole werden nur mit --alle überschrieben.

Jede Pflanze bekommt eine Grundform (MOTIV) und wird in ihrer Farbe aus der Datenbank gezeichnet.
"""
import colorsys
import json
import math
import pathlib
import sys

ORDNER = pathlib.Path(__file__).resolve().parent.parent
KATALOG = ORDNER / "data" / "pflanzen_katalog.gd"
ZIEL = ORDNER / "assets" / "pflanzen"

BLATT = "#4f9a48"
BLATT_DUNKEL = "#3a7a36"
STAMM = "#7a5232"

# Grundform je Pflanze; ohne Eintrag entscheidet die Art.
MOTIV = {
    # Kräuter
    "kamille": "strahl", "beinwell": "glocke", "brennnessel": "zweig", "schnittknoblauch": "kugel",
    "kuemmel": "dolde", "baerlauch": "dolde", "pimpinelle": "zweig", "ysop": "kerze",
    # Blumen mit Strahlenblüten (Korbblütler)
    "kornblume": "strahl", "zinnie": "strahl", "cosmea": "strahl", "strohblume": "strahl", "sonnenhut": "strahl",
    "rudbeckia": "strahl", "margerite": "strahl", "herbstaster": "strahl", "maedchenauge": "strahl",
    "kokardenblume": "strahl", "dahlie": "strahl", "flockenblume": "strahl", "portulakroeschen": "rund",
    # Schalen- und Rundblüten
    "klatschmohn": "rund", "kornrade": "rund", "jungfer_im_gruenen": "strahl", "geranie": "dolde",
    "petunie": "trichter", "begonie": "rund", "fleissiges_lieschen": "rund", "hornveilchen": "rund",
    "wilde_malve": "rund", "stockrose": "kerze", "nachtkerze": "rund", "pfingstrose": "rund",
    "storchschnabel": "rund", "kartaeusernelke": "rund", "lichtnelke": "rund", "seifenkraut": "rund",
    "christrose": "rund", "herbstanemone": "rund", "wunderblume": "trichter", "ziertabak": "trichter",
    "schluesselblume": "dolde", "taglilie": "trichter", "iris": "trichter", "madonnenlilie": "trichter",
    "duftwicke": "rund", "loewenmaeulchen": "kerze", "nachtviole": "dolde", "goldlack": "dolde",
    "bartnelke": "dolde", "vergissmeinnicht": "dolde",
    # Glocken
    "glockenblume": "glocke", "fingerhut": "glocke", "akelei": "glocke", "fuchsie": "glocke",
    "schneegloeckchen": "glocke", "lobelie": "dolde",
    # Kerzen und Ähren
    "rittersporn": "kerze", "lupine": "kerze", "steppensalbei": "kerze", "wiesensalbei": "kerze",
    "koenigskerze": "kerze", "natternkopf": "kerze", "gladiole": "kerze", "hyazinthe": "kerze",
    "traubenhyazinthe": "kerze", "phacelia": "kerze", "katzenminze": "kerze", "blutweiderich": "kerze",
    "verbene": "dolde",
    # Dolden
    "schafgarbe": "dolde", "wilde_moehre": "dolde", "fetthenne": "dolde", "wasserdost": "dolde",
    "phlox": "dolde",
    # Kugeln
    "zierlauch": "kugel", "kugeldistel": "kugel", "skabiose": "kugel", "karde": "kugel", "grasnelke": "kugel",
    "hornklee": "rund", "blaukissen": "polster", "schleifenblume": "polster",
    # Zwiebelblumen
    "tulpe": "tulpe", "krokus": "tulpe", "narzisse": "narzisse", "winterling": "tulpe", "blaustern": "strahl",
    # Blattpflanzen
    "funkie": "rosette", "bergenie": "rosette", "hauswurz": "rosette",
    # Sträucher
    "holunder": "strauch_dolde", "weissdorn": "strauch_bluete", "schlehe": "strauch_beeren",
    "sommerflieder": "strauch_rispe", "flieder": "strauch_rispe", "forsythie": "strauch_bluete",
    "hortensie": "strauch_kugel", "rhododendron": "strauch_kugel", "buchsbaum": "strauch_rund",
    "liguster": "strauch_beeren", "schneeball": "strauch_dolde", "efeu": "kletter",
    "geissblatt": "kletter", "weinrebe": "kletter", "wildrose_strauch": "strauch_bluete",
    "edelrose": "strauch_bluete", "hundsrose": "strauch_bluete", "haselnuss": "strauch_nuss",
    "salweide": "strauch_kaetzchen", "kornelkirsche": "strauch_bluete", "himbeere": "strauch_beeren",
    # Bäume
    "walnuss": "baum_nuss", "esskastanie": "baum_nuss", "baumhasel": "baum_nuss",
    "saeulenapfel": "baum_saeule", "eberesche": "baum_obst", "feldahorn": "baum",
    "hainbuche": "baum", "birke": "baum_birke", "winterlinde": "baum", "zierkirsche": "baum_bluete",
    "mandel": "baum_bluete", "feige": "baum_obst",
    # Ab Version 8 (Welt)
    "okra": "rund", "chili": "rund", "tomatillo": "rund", "physalis": "rund", "melone": "rund", "wassermelone": "rund", "artischocke": "kugel", "topinambur": "strahl", "maniok": "zweig", "taro": "rosette", "zitronengras": "zweig", "anis": "dolde", "schwarzkuemmel": "strahl", "lorbeer": "strauch_rund", "johanniskraut": "strahl", "engelwurz": "dolde", "ananassalbei": "kerze", "loewenzahn": "strahl", "tithonie": "strahl", "kapkoerbchen": "strahl", "gazanie": "strahl", "kalifornischer_mohn": "rund", "bechermalve": "rund", "sommeraster": "strahl", "mehlsalbei": "kerze", "canna": "kerze", "tigerlilie": "trichter", "chrysantheme": "strahl", "prachtspiere": "kerze", "ballonblume": "glocke", "traenendes_herz": "glocke", "schmucklilie": "kugel", "indianernessel": "kugel", "eisblume": "polster", "gaensebluemchen": "strahl", "schachbrettblume": "glocke", "kaiserkrone": "kerze", "garteneibisch": "strauch_bluete", "roseneibisch": "strauch_bluete", "bougainvillea": "kletter", "oleander": "strauch_bluete", "jasmin": "kletter", "passionsblume": "kletter", "kamelie": "strauch_bluete", "teestrauch": "strauch_rund", "faecherahorn": "strauch_rund", "bambus": "strauch_rund", "granatapfel": "strauch_beeren", "kiwi": "kletter", "kiwibeere": "kletter", "maibeere": "strauch_beeren", "cranberry": "strauch_beeren", "goji": "strauch_beeren", "erbsenstrauch": "strauch_bluete", "eibe": "strauch_rund", "olive": "baum_obst", "zitrone": "baum_obst", "orange": "baum_obst", "kaki": "baum_obst", "mango": "baum_obst", "avocado": "baum_obst", "banane": "rosette", "papaya": "baum_obst", "hanfpalme": "baum", "indianerbanane": "baum_obst", "zuckerahorn": "baum", "laerche": "baum", "zirbe": "baum", "waldkiefer": "baum", "rotbuche": "baum", "stieleiche": "baum_nuss", "trompetenbaum": "baum_bluete", "ginkgo": "baum", "magnolie": "baum_bluete",
}
STANDARD_JE_ART = {0: "rund", 1: "zweig", 2: "strahl", 3: "strauch_beeren", 4: "baum_obst"}


def hex_zu_rgb(h):
    h = h.lstrip("#")
    return tuple(int(h[i:i + 2], 16) / 255.0 for i in (0, 2, 4))


def rgb_zu_hex(rgb):
    return "#" + "".join("%02x" % max(0, min(255, round(c * 255))) for c in rgb)


def heller(h, f):
    r, g, b = hex_zu_rgb(h)
    return rgb_zu_hex((r + (1 - r) * f, g + (1 - g) * f, b + (1 - b) * f))


def dunkler(h, f):
    r, g, b = hex_zu_rgb(h)
    return rgb_zu_hex((r * (1 - f), g * (1 - f), b * (1 - f)))


def hintergrund(h):
    r, g, b = hex_zu_rgb(h)
    hh, ll, ss = colorsys.rgb_to_hls(r, g, b)
    return rgb_zu_hex(colorsys.hls_to_rgb(hh, 0.11, min(ss, 0.35))), rgb_zu_hex(colorsys.hls_to_rgb(hh, 0.15, min(ss, 0.32)))


def mitte_farbe(farbe):
    r, g, b = hex_zu_rgb(farbe)
    # Weiße und helle Blüten: gelbe Mitte, sonst dunkle
    return "#e8b020" if (r + g + b) / 3 > 0.75 else dunkler(farbe, 0.55)


# --- Bausteine ---

def stiel(x1=64, y1=116, x2=64, y2=70, breite=5):
    return f'<path d="M{x1} {y1} L{x2} {y2}" stroke="{BLATT_DUNKEL}" stroke-width="{breite}" stroke-linecap="round"/>'


def blaetter_unten():
    return (f'<path d="M64 104 C48 104 38 94 36 84 C48 84 58 92 64 104 Z '
            f'M64 98 C80 98 90 88 92 78 C80 78 70 86 64 98 Z" fill="{BLATT}"/>')


def bluetenblaetter(cx, cy, anzahl, abstand, rx, ry, farbe, versatz=0.0):
    teile = []
    for i in range(anzahl):
        w = versatz + 360.0 * i / anzahl
        teile.append(f'<ellipse cx="0" cy="{-abstand:.1f}" rx="{rx}" ry="{ry}" fill="{farbe}" transform="rotate({w:.1f})"/>')
    return f'<g transform="translate({cx} {cy})">' + "".join(teile) + "</g>"


def krone(cx, cy, r, farbe=BLATT):
    # Wolkige Baumkrone aus mehreren Kreisen
    teile = [f'<circle cx="{cx}" cy="{cy}" r="{r}" fill="{dunkler(farbe, 0.12)}"/>']
    for i in range(7):
        w = math.tau * i / 7
        teile.append(f'<circle cx="{cx + math.cos(w) * r * 0.55:.1f}" cy="{cy + math.sin(w) * r * 0.5:.1f}" '
                     f'r="{r * 0.5:.1f}" fill="{farbe}"/>')
    teile.append(f'<circle cx="{cx - r * 0.25:.1f}" cy="{cy - r * 0.3:.1f}" r="{r * 0.35:.1f}" fill="{heller(farbe, 0.15)}"/>')
    return "".join(teile)


def punkte_im_kreis(cx, cy, r, anzahl, rp, farbe, saat=1):
    teile = []
    for i in range(anzahl):
        w = (i * 2.39996 + saat) % math.tau
        d = r * math.sqrt((i + 0.5) / anzahl)
        teile.append(f'<circle cx="{cx + math.cos(w) * d:.1f}" cy="{cy + math.sin(w) * d:.1f}" r="{rp}" fill="{farbe}"/>')
    return "".join(teile)


# --- Motive ---

def m_strahl(f):
    return (stiel() + blaetter_unten()
            + bluetenblaetter(64, 52, 16, 20, 5, 12, f) + f'<circle cx="64" cy="52" r="12" fill="{mitte_farbe(f)}"/>')


def m_rund(f):
    return (stiel() + blaetter_unten()
            + bluetenblaetter(64, 52, 5, 15, 15, 17, f, 18) + bluetenblaetter(64, 52, 5, 9, 6, 9, heller(f, 0.25), 54)
            + f'<circle cx="64" cy="52" r="7" fill="{mitte_farbe(f)}"/>')


def m_trichter(f):
    return (stiel() + blaetter_unten()
            + bluetenblaetter(64, 50, 6, 16, 11, 19, f) + f'<circle cx="64" cy="50" r="10" fill="{dunkler(f, 0.3)}"/>'
            + f'<circle cx="64" cy="50" r="4" fill="#f0e080"/>')


def m_glocke(f):
    teile = [f'<path d="M40 34 C56 28 76 30 90 44" stroke="{BLATT_DUNKEL}" stroke-width="4" fill="none" stroke-linecap="round"/>',
             stiel(64, 116, 50, 34, 4), blaetter_unten()]
    for x, y in ((48, 56), (68, 52), (86, 64)):
        teile.append(f'<path d="M{x - 9} {y} C{x - 9} {y - 16} {x + 9} {y - 16} {x + 9} {y} L{x + 12} {y + 8} L{x - 12} {y + 8} Z" fill="{f}"/>')
        teile.append(f'<path d="M{x} {y - 12} L{x} {y - 20}" stroke="{BLATT_DUNKEL}" stroke-width="2"/>')
    return "".join(teile)


def m_kerze(f):
    teile = [stiel(64, 116, 64, 22, 5), blaetter_unten()]
    for i in range(9):
        y = 30 + i * 7
        b = 6 + i * 1.2
        teile.append(f'<ellipse cx="{64 - b:.1f}" cy="{y}" rx="{b * 0.7:.1f}" ry="4.5" fill="{heller(f, 0.1 * (i % 2))}"/>')
        teile.append(f'<ellipse cx="{64 + b:.1f}" cy="{y + 3}" rx="{b * 0.7:.1f}" ry="4.5" fill="{f}"/>')
    return "".join(teile)


def m_dolde(f):
    teile = [stiel(), blaetter_unten()]
    for w in range(-60, 61, 20):
        x = 64 + math.sin(math.radians(w)) * 26
        y = 50 - math.cos(math.radians(w)) * 14
        teile.append(f'<path d="M64 74 L{x:.1f} {y:.1f}" stroke="{BLATT_DUNKEL}" stroke-width="2"/>')
    teile.append(f'<ellipse cx="64" cy="44" rx="34" ry="16" fill="{dunkler(f, 0.15)}"/>')
    teile.append(punkte_im_kreis(64, 42, 28, 34, 4.2, f))
    return "".join(teile)


def m_kugel(f):
    return (stiel(64, 116, 64, 62, 4) + blaetter_unten() + f'<circle cx="64" cy="44" r="26" fill="{dunkler(f, 0.2)}"/>'
            + punkte_im_kreis(64, 44, 24, 46, 4, f) + punkte_im_kreis(58, 38, 10, 8, 3, heller(f, 0.3), 3))


def m_polster(f):
    return (f'<ellipse cx="64" cy="78" rx="44" ry="26" fill="{BLATT_DUNKEL}"/>'
            + punkte_im_kreis(64, 74, 38, 40, 5, f) + punkte_im_kreis(64, 74, 38, 20, 2, heller(f, 0.4), 2))


def m_tulpe(f):
    return (stiel() + f'<path d="M64 108 C50 100 44 84 46 66 C56 76 62 90 64 108 Z" fill="{BLATT}"/>'
            + f'<path d="M64 106 C76 98 84 86 82 70 C72 78 66 92 64 106 Z" fill="{BLATT}"/>'
            + f'<path d="M44 36 C44 64 84 64 84 36 L74 46 L64 30 L54 46 Z" fill="{f}"/>'
            + f'<path d="M54 46 L64 30 L74 46 C70 58 58 58 54 46 Z" fill="{heller(f, 0.2)}"/>')


def m_narzisse(f):
    return (stiel() + blaetter_unten() + bluetenblaetter(64, 50, 6, 15, 9, 15, heller(f, 0.55))
            + f'<circle cx="64" cy="50" r="11" fill="{f}"/><circle cx="64" cy="50" r="6" fill="{dunkler(f, 0.25)}"/>')


def m_zweig(f):
    teile = [stiel(64, 116, 64, 26, 4)]
    for i, y in enumerate((96, 80, 64, 48, 34)):
        l = 22 - i * 3
        teile.append(f'<path d="M64 {y} C{64 - l} {y - 2} {64 - l - 4} {y - 12} {64 - l - 2} {y - 14} C{64 - 8} {y - 12} 64 {y - 6} 64 {y} Z" fill="{BLATT}"/>')
        teile.append(f'<path d="M64 {y} C{64 + l} {y - 2} {64 + l + 4} {y - 12} {64 + l + 2} {y - 14} C{64 + 8} {y - 12} 64 {y - 6} 64 {y} Z" fill="{heller(BLATT, 0.12)}"/>')
    # Kräuter mit grüner Farbe bekommen keine Blüten, die anderen ein paar Blütenpunkte
    r, g, b = hex_zu_rgb(f)
    if not (g > r and g > b):
        teile.append(punkte_im_kreis(64, 26, 9, 7, 3.5, f))
    return "".join(teile)


def m_rosette(f):
    teile = []
    for i in range(8):
        w = 360 * i / 8 + 22
        teile.append(f'<ellipse cx="0" cy="-22" rx="13" ry="24" fill="{BLATT if i % 2 else heller(BLATT, 0.15)}" transform="translate(64 70) rotate({w})"/>')
    teile.append(f'<circle cx="64" cy="70" r="12" fill="{BLATT_DUNKEL}"/>')
    teile.append(f'<path d="M64 60 L64 28" stroke="{BLATT_DUNKEL}" stroke-width="3"/>' + punkte_im_kreis(64, 30, 9, 8, 3.6, f))
    return "".join(teile)


def strauch_basis(farbe=BLATT):
    return (f'<path d="M58 112 L60 92 M70 112 L68 92" stroke="{STAMM}" stroke-width="5" stroke-linecap="round"/>'
            + f'<ellipse cx="64" cy="70" rx="40" ry="32" fill="{dunkler(farbe, 0.12)}"/>'
            + punkte_im_kreis(64, 68, 34, 14, 12, farbe, 5) + f'<circle cx="50" cy="54" r="12" fill="{heller(farbe, 0.12)}"/>')


def m_strauch_beeren(f):
    return strauch_basis() + punkte_im_kreis(64, 72, 30, 18, 4.5, f, 2) + punkte_im_kreis(62, 70, 30, 9, 1.6, heller(f, 0.5), 2)


def m_strauch_bluete(f):
    teile = [strauch_basis()]
    for i in range(7):
        w = i * 2.4
        x = 64 + math.cos(w) * 26 * math.sqrt((i + 0.5) / 7)
        y = 68 + math.sin(w) * 22 * math.sqrt((i + 0.5) / 7)
        teile.append(bluetenblaetter(round(x, 1), round(y, 1), 5, 5, 4.5, 5.5, f) + f'<circle cx="{x:.1f}" cy="{y:.1f}" r="2.2" fill="{mitte_farbe(f)}"/>')
    return "".join(teile)


def m_strauch_dolde(f):
    teile = [strauch_basis()]
    for x, y in ((48, 58), (76, 56), (62, 78), (84, 80), (42, 82)):
        teile.append(f'<circle cx="{x}" cy="{y}" r="9" fill="{dunkler(f, 0.15) if f != "#2a2a2a" else "#f4f0e0"}"/>')
        teile.append(punkte_im_kreis(x, y, 8, 9, 2.2, f if f != "#2a2a2a" else "#2a2a2a", x))
    return "".join(teile)


def m_strauch_rispe(f):
    teile = [strauch_basis()]
    for x, y, w in ((46, 52, -25), (66, 44, 0), (86, 54, 25), (56, 70, -10), (78, 72, 15)):
        teile.append(f'<ellipse cx="0" cy="0" rx="6" ry="13" fill="{f}" transform="translate({x} {y}) rotate({w})"/>')
        teile.append(f'<ellipse cx="0" cy="-3" rx="3" ry="7" fill="{heller(f, 0.3)}" transform="translate({x} {y}) rotate({w})"/>')
    return "".join(teile)


def m_strauch_kugel(f):
    teile = [strauch_basis()]
    for x, y in ((48, 58), (78, 56), (62, 80), (86, 80), (42, 82)):
        teile.append(f'<circle cx="{x}" cy="{y}" r="11" fill="{dunkler(f, 0.12)}"/>' + punkte_im_kreis(x, y, 10, 10, 3, heller(f, 0.15), y))
    return "".join(teile)


def m_strauch_rund(f):
    return strauch_basis(f) + punkte_im_kreis(64, 70, 32, 30, 2.2, heller(f, 0.25))


def m_strauch_nuss(f):
    teile = [strauch_basis()]
    for x, y in ((50, 66), (74, 60), (66, 82)):
        teile.append(f'<circle cx="{x}" cy="{y}" r="6.5" fill="{f}"/><path d="M{x - 7} {y - 3} C{x - 4} {y - 11} {x + 4} {y - 11} {x + 7} {y - 3}" fill="{BLATT}"/>')
    return "".join(teile)


def m_strauch_kaetzchen(f):
    teile = [strauch_basis()]
    for x, y in ((46, 56), (66, 48), (84, 60), (56, 78), (78, 80)):
        teile.append(f'<ellipse cx="{x}" cy="{y}" rx="5" ry="8" fill="{f}"/>' + punkte_im_kreis(x, y, 4, 5, 1.4, heller(f, 0.5), x))
    return "".join(teile)


def m_kletter(f):
    teile = [f'<path d="M36 112 L36 26 M92 112 L92 26 M36 40 L92 40 M36 66 L92 66 M36 92 L92 92" stroke="#8a6a45" stroke-width="3"/>',
             f'<path d="M60 114 C40 96 84 84 62 66 C44 50 86 42 64 22" stroke="{BLATT_DUNKEL}" stroke-width="4" fill="none"/>']
    for x, y in ((48, 98), (76, 86), (52, 70), (78, 54), (54, 40), (70, 28)):
        teile.append(f'<path d="M{x} {y} c-8 -2 -10 -10 -8 -14 c6 0 10 6 8 14 z" fill="{BLATT}"/>'
                     f'<path d="M{x} {y} c8 -2 10 -10 8 -14 c-6 0 -10 6 -8 14 z" fill="{heller(BLATT, 0.12)}"/>')
    teile.append(punkte_im_kreis(66, 60, 22, 10, 4, f))
    return "".join(teile)


def baum_basis(farbe=BLATT, stamm=STAMM):
    return (f'<path d="M64 116 L64 74 M64 92 L52 80 M64 86 L76 76" stroke="{stamm}" stroke-width="7" stroke-linecap="round"/>'
            + krone(64, 52, 32, farbe))


def m_baum(f):
    return baum_basis() + punkte_im_kreis(64, 52, 26, 8, 3, heller(BLATT, 0.25), 4)


def m_baum_obst(f):
    return baum_basis() + punkte_im_kreis(64, 54, 26, 9, 5.5, f, 3) + punkte_im_kreis(62, 52, 26, 9, 1.8, heller(f, 0.5), 3)


def m_baum_nuss(f):
    teile = [baum_basis()]
    for x, y in ((50, 50), (76, 44), (68, 66), (48, 68), (84, 62)):
        teile.append(f'<ellipse cx="{x}" cy="{y}" rx="6" ry="5" fill="{f}"/><path d="M{x - 5} {y} L{x + 5} {y}" stroke="{dunkler(f, 0.35)}" stroke-width="1.4"/>')
    return "".join(teile)


def m_baum_bluete(f):
    return baum_basis() + punkte_im_kreis(64, 52, 30, 34, 4.2, f) + punkte_im_kreis(64, 52, 30, 14, 1.8, heller(f, 0.4), 2)


def m_baum_saeule(f):
    return (f'<path d="M64 116 L64 22" stroke="{STAMM}" stroke-width="6" stroke-linecap="round"/>'
            + f'<ellipse cx="64" cy="64" rx="16" ry="44" fill="{BLATT}"/>'
            + punkte_im_kreis(64, 66, 13, 6, 5, f) + f'<ellipse cx="58" cy="50" rx="6" ry="18" fill="{heller(BLATT, 0.15)}"/>')


def m_baum_birke(f):
    return (f'<path d="M64 116 L64 60" stroke="#f0f0e8" stroke-width="7" stroke-linecap="round"/>'
            + f'<path d="M61 104 L67 104 M61 90 L67 90 M61 76 L66 76" stroke="#2a2a2a" stroke-width="2"/>'
            + krone(64, 46, 30, "#7ab858"))


MOTIVE = {name[2:]: funktion for name, funktion in globals().items() if name.startswith("m_")}


def svg(motiv, farbe):
    bg, ring = hintergrund(farbe)
    inhalt = MOTIVE[motiv](farbe)
    return (f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 128 128">\n'
            f'  <circle cx="64" cy="64" r="60" fill="{bg}"/>\n'
            f'  <circle cx="64" cy="64" r="56" fill="{ring}" stroke="{heller(farbe, 0.1)}" stroke-opacity="0.35" stroke-width="2"/>\n'
            f'  <clipPath id="k"><circle cx="64" cy="64" r="55"/></clipPath>\n'
            f'  <g clip-path="url(#k)">{inhalt}</g>\n'
            f'</svg>\n')


def lies_pflanzen():
    text = KATALOG.read_text(encoding="utf-8")
    teil = text.split("const NEUE_PFLANZEN")[1].split("const BEZIEHUNGEN")[0]
    return [json.loads(z.strip().rstrip(",")) for z in teil.splitlines() if z.strip().startswith('["')]


def main():
    alle = "--alle" in sys.argv
    neu = 0
    for zeile in lies_pflanzen():
        pflanzen_id, art, farbe = zeile[0], zeile[3], zeile[15]
        ziel = ZIEL / f"{pflanzen_id}.svg"
        if ziel.exists() and not alle:
            continue
        motiv = MOTIV.get(pflanzen_id, STANDARD_JE_ART[art])
        ziel.write_text(svg(motiv, farbe), encoding="utf-8")
        neu += 1
    print(f"{neu} Symbole geschrieben nach {ZIEL}")


if __name__ == "__main__":
    main()
