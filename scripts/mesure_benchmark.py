from pathlib import Path
import re

vcd = Path("implementation/pnr/base_netlist/riscv_core.pnr.vcd")
codes = {}
valeurs = {}
changements = {}
temps = 0
debut = None
entree_end = None
retraits = []

def valeur(nom, bit=None):
    return valeurs.get(codes[(nom, bit)], "x")

def traiter_instant():
    global debut, entree_end

    clock_code = codes[("i_clk", None)]
    front = valeur("i_clk") == "0" and changements.get(clock_code) == "1"

    if front and valeur("i_rstn") == "1":
        if debut is None and valeur("o_imem_en") == "1":
            debut = temps

        if debut is not None and valeur("valid_wb") == "1":
            retraits.append(temps)

        if debut is not None and entree_end is None and valeur("valid_id") == "1":
            instruction = "".join(
                valeur("i_imem_read", bit) for bit in range(31, -1, -1)
            )
            if instruction == f"{0x00048063:032b}":
                entree_end = temps

    valeurs.update(changements)
    changements.clear()

with vcd.open() as fichier:
    for ligne in fichier:
        ligne = ligne.strip()
        declaration = re.fullmatch(
            r"\$var wire 1 (\S+) (\w+)(?: \[(\d+)\])? \$end", ligne
        )
        if declaration:
            code, nom, bit = declaration.groups()
            cle = (nom, int(bit) if bit is not None else None)
            codes.setdefault(cle, code)
        if ligne.startswith("$enddefinitions"):
            break

    for ligne in fichier:
        ligne = ligne.strip()
        if ligne.startswith("#"):
            traiter_instant()
            temps = int(ligne[1:])
        elif ligne and ligne[0] in "01xXzZ":
            changements[ligne[1:]] = ligne[0].lower()

    traiter_instant()

if debut is None or entree_end is None:
    raise SystemExit("Début ou instruction terminale introuvable dans le VCD.")

# À l'entrée de BEQZ en EX, les instructions plus anciennes peuvent
# encore terminer jusqu'à deux fronts plus tard. La période est de 10 ns.
retraits_benchmark = [t for t in retraits if debut <= t <= entree_end + 20_000]
if not retraits_benchmark:
    raise SystemExit("Aucune instruction terminée dans la fenêtre.")

fin = retraits_benchmark[-1]
duree_ps = fin - debut
if duree_ps <= 0:
    raise SystemExit("La fenêtre mesurée est invalide.")

duree_us = duree_ps / 1_000_000
print(f"Début pour Voltus : {debut} ps")
print(f"Fin pour Voltus   : {fin} ps")
print(f"Durée             : {duree_us:.6f} µs")
print(f"Instructions      : {len(retraits_benchmark)}")
print(f"Performance       : {len(retraits_benchmark) / duree_us:.3f} MIPS")