#!/usr/bin/env python3
"""Test de charge simple (bibliotheque standard uniquement).

Usage : python scripts/charge.py URL_DE_BASE [requetes_par_seconde] [duree_en_secondes]
Exemple : python scripts/charge.py http://padelbook-alb-123.us-east-1.elb.amazonaws.com 50 300

Envoie des GET /slots?date=... a cadence reguliere et affiche les codes de reponse,
le taux d'erreurs 5xx (objectif du cahier : moins de 1 %) et les temps de reponse.
"""
import sys
import threading
import time
import urllib.error
import urllib.request
from collections import Counter

base = sys.argv[1].rstrip("/")
rps = int(sys.argv[2]) if len(sys.argv) > 2 else 50
duree = int(sys.argv[3]) if len(sys.argv) > 3 else 60
url = base + "/slots?date=2030-01-15"

codes = Counter()
latences = []
verrou = threading.Lock()


def requete():
    debut = time.time()
    try:
        with urllib.request.urlopen(url, timeout=10) as r:
            code = r.status
            r.read()
    except urllib.error.HTTPError as e:
        code = e.code
    except Exception:
        code = 0          # connexion impossible ou delai depasse
    ms = (time.time() - debut) * 1000
    with verrou:
        codes[code] += 1
        latences.append(ms)


print("Test de charge : %d requetes/s pendant %d s sur %s" % (rps, duree, url))
debut = time.time()
envoyees = 0
dernier_affichage = 0
threads = []
while True:
    ecoule = time.time() - debut
    if ecoule >= duree:
        break
    # nombre de requetes qu'on aurait du envoyer a cet instant
    a_envoyer = int(ecoule * rps) - envoyees
    for _ in range(max(a_envoyer, 0)):
        t = threading.Thread(target=requete, daemon=True)
        t.start()
        threads.append(t)
        envoyees += 1
    if int(ecoule) // 10 > dernier_affichage:
        dernier_affichage = int(ecoule) // 10
        with verrou:
            fait = sum(codes.values())
            erreurs = sum(v for c, v in codes.items() if c == 0 or c >= 500)
        print("  %3d s : %d envoyees, %d terminees, %d erreurs" % (int(ecoule), envoyees, fait, erreurs))
    time.sleep(0.01)

for t in threads:
    t.join(timeout=15)

total = sum(codes.values())
erreurs = sum(v for c, v in codes.items() if c == 0 or c >= 500)
taux = 100.0 * erreurs / total if total else 100.0
latences.sort()
def pct(p):
    return latences[min(int(len(latences) * p), len(latences) - 1)] if latences else 0

print()
print("Codes de reponse : " + ", ".join("%s x%d" % (c if c else "echec", n) for c, n in sorted(codes.items())))
print("Requetes : %d en %d s (%.1f/s)" % (total, duree, total / duree))
print("Erreurs (5xx ou echec) : %d, soit %.2f %%  (objectif : moins de 1 %%)" % (erreurs, taux))
print("Temps de reponse : mediane %.0f ms, 95e centile %.0f ms, max %.0f ms" % (pct(0.5), pct(0.95), pct(1.0) if latences else 0))
print("RESULTAT : " + ("REUSSI" if taux < 1.0 else "ECHEC"))
sys.exit(0 if taux < 1.0 else 1)
