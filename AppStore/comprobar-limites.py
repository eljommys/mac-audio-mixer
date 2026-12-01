#!/usr/bin/env python3
"""Comprueba que cada campo de las fichas cabe en su límite de App Store Connect.

Los campos se leen de los bloques ``` que siguen a cada encabezado
«### Campo · límite N» de ficha-app-store.md y ficha-app-store-en.md, así que los
documentos y esta comprobación no se pueden desincronizar.

    python3 AppStore/comprobar-limites.py
"""
import re
import sys
from pathlib import Path

carpeta = Path(__file__).parent
fallos = 0
campos = 0

for nombre in ("ficha-app-store.md", "ficha-app-store-en.md"):
    texto = (carpeta / nombre).read_text(encoding="utf-8")
    print(nombre)
    # Cada encabezado con límite, y el primer bloque ``` (sin lenguaje) que lo sigue.
    for encabezado in re.finditer(r"^#{2,4} (.+?) · límite (\d+)\s*$", texto, flags=re.MULTILINE):
        titulo, limite = encabezado.group(1).strip(), int(encabezado.group(2))
        resto = texto[encabezado.end():]
        siguiente = re.search(r"^#{1,4} ", resto, flags=re.MULTILINE)
        seccion = resto[: siguiente.start()] if siguiente else resto
        bloque = re.search(r"^```\n(.*?)\n```", seccion, flags=re.MULTILINE | re.DOTALL)
        if not bloque:
            print(f"  MAL  {titulo}: no tiene bloque de texto")
            fallos += 1
            continue
        largo = len(bloque.group(1).strip())
        ok = largo <= limite
        campos += 1
        fallos += not ok
        print(f"  {'ok ' if ok else 'MAL'}  {titulo:<26} {largo:>4} / {limite}")
        if not ok:
            print(f"       sobran {largo - limite} caracteres")
        if "palabras clave" in titulo.lower() or "keywords" in titulo.lower():
            contenido = bloque.group(1).strip()
            if ", " in contenido:
                print("       hay espacios después de las comas: cuentan como caracteres")
    print()

if fallos:
    print(f"{fallos} campo(s) con problemas.")
    sys.exit(1)
print(f"Los {campos} campos caben.")
