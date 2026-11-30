#!/usr/bin/env bash
# Demonstration du cahier : 50 reservations SIMULTANEES du meme creneau.
# Resultat attendu : une seule reponse 201 et 49 reponses 409 (refusees par la base).
set -uo pipefail
cd "$(dirname "$0")/.."

if [ -n "${BASE_URL:-}" ]; then
  U="$BASE_URL"
else
  U="http://$(cd infra && terraform output -raw alb_dns_name | tr -d '\r')"
fi
JOUR="2031-$(printf '%02d' $((RANDOM % 12 + 1)))-$(printf '%02d' $((RANDOM % 28 + 1)))"
CORPS='{"court_id":2,"date":"'$JOUR'","heure_debut":"18:30","nom_joueur":"Joueur"}'
DOSSIER="build/simultane.$$"
mkdir -p "$DOSSIER"

echo "== 50 reservations simultanees : terrain 2, le $JOUR a 18:30"
for i in $(seq 1 50); do
  curl -s --max-time 30 -X POST -H "Content-Type: application/json" -d "$CORPS" "$U/bookings" \
    -o "$DOSSIER/corps$i" -w "%{http_code}\n" > "$DOSSIER/code$i" &
done
wait

echo "Reponses recues (code : nombre) :"
cat "$DOSSIER"/code* | tr -d '\r' | sort | uniq -c | awk '{print "  " $2 " : " $1}'
N201=$(cat "$DOSSIER"/code* | tr -d '\r' | grep -c "^201$")
N409=$(cat "$DOSSIER"/code* | tr -d '\r' | grep -c "^409$")

# nettoyage : on annule la reservation creee
ID=$(cat "$DOSSIER"/corps* | sed -n 's/.*"id":\([0-9]*\).*/\1/p' | head -n 1)
[ -n "$ID" ] && curl -s -o /dev/null -X DELETE "$U/bookings/$ID"
rm -rf "$DOSSIER"

echo
if [ "$N201" = "1" ] && [ "$N409" = "49" ]; then
  echo "RESULTAT : REUSSI (1 reservation acceptee, 49 refusees par la contrainte UNIQUE de la base)."
else
  echo "RESULTAT : ECHEC (attendu : 1 reponse 201 et 49 reponses 409)."; exit 1
fi
