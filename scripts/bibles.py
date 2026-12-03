"""Prépare les Bibles hors ligne de l'appli à partir des fichiers complets de getbible.net (v2).

Usage : python -I scripts/bibles.py <dossier des .json téléchargés>
Téléchargement : https://api.getbible.net/v2/<code>.json pour ls1910, darby, martin, kjv, web.
Écrit HolyFire/Bibles/<code>.json : une liste de 66 livres, chaque livre une liste de chapitres,
chaque chapitre une liste de versets (index 0 = verset 1, "" si le verset manque).
"""
import json
import sys
from pathlib import Path

VERSIONS = ["ls1910", "darby", "martin", "kjv", "web"]
SORTIE = Path(__file__).resolve().parent.parent / "HolyFire" / "Bibles"


def preparer(source: Path, code: str) -> None:
    donnees = json.loads((source / f"{code}.json").read_text(encoding="utf-8"))
    livres = {b["nr"]: b for b in donnees["books"]}
    resultat = []
    for nr in range(1, 67):
        livre = livres.get(nr)
        chapitres = []
        if livre:
            for ch in sorted(livre["chapters"], key=lambda c: c["chapter"]):
                versets = [""] * max((v["verse"] for v in ch["verses"]), default=0)
                for v in ch["verses"]:
                    versets[v["verse"] - 1] = " ".join(v["text"].split())
                chapitres.append(versets)
        resultat.append(chapitres)
    SORTIE.mkdir(parents=True, exist_ok=True)
    cible = SORTIE / f"{code}.json"
    cible.write_text(json.dumps(resultat, ensure_ascii=False, separators=(",", ":")), encoding="utf-8")
    manquants = [nr for nr in range(1, 67) if not resultat[nr - 1]]
    print(f"{code}: {cible.stat().st_size // 1024} Ko, livres manquants : {manquants or 'aucun'}")


if __name__ == "__main__":
    dossier = Path(sys.argv[1])
    for code in VERSIONS:
        preparer(dossier, code)
