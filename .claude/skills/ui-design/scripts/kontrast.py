#!/usr/bin/env python3
"""Kontrastverhältnis nach WCAG für Farbpaare.

Aufruf:  python3 kontrast.py "#e5e9f0" "#1b1c1e" ["#888c94" "#242528" ...]
Je zwei Farben (Vordergrund, Hintergrund). Ziel: Text >= 4.5:1 (große/fette Schrift >= 3:1),
Symbole, Rahmen von Bedienelementen und Flächen-Abgrenzungen >= 3:1.
"""
import sys


def kanal(c: float) -> float:
    c = c / 255.0
    return c / 12.92 if c <= 0.03928 else ((c + 0.055) / 1.055) ** 2.4


def leuchtdichte(hexfarbe: str) -> float:
    h = hexfarbe.lstrip("#")
    r, g, b = (int(h[i:i + 2], 16) for i in (0, 2, 4))
    return 0.2126 * kanal(r) + 0.7152 * kanal(g) + 0.0722 * kanal(b)


def verhaeltnis(a: str, b: str) -> float:
    la, lb = sorted((leuchtdichte(a), leuchtdichte(b)), reverse=True)
    return (la + 0.05) / (lb + 0.05)


if __name__ == "__main__":
    farben = sys.argv[1:]
    if len(farben) < 2 or len(farben) % 2:
        sys.exit(__doc__)
    for vorne, hinten in zip(farben[::2], farben[1::2]):
        v = verhaeltnis(vorne, hinten)
        bewertung = "Text ok" if v >= 4.5 else ("nur große Schrift/Symbole" if v >= 3 else "zu schwach")
        print(f"{vorne} auf {hinten}: {v:.2f}:1  {bewertung}")
