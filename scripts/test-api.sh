#!/usr/bin/env bash
# Teste les 5 routes de l'API via l'ALB : 200, 201, 409, 400, 204, 404.
# (BASE_URL peut etre donne pour tester une autre adresse.)
set -uo pipefail
cd "$(dirname "$0")/.."

if [ -n "${BASE_URL:-}" ]; then
  U="$BASE_URL"
else
  U="http://$(cd infra && terraform output -raw alb_dns_name | tr -d '\r')"
fi
JOUR=2030-01-15
OK=0; KO=0

code() { curl -s -o /dev/null -w "%{http_code}" --max-time 10 "$@"; }
verifier() {  # nom, attendu, obtenu
  if [ "$2" = "$3" ]; then echo "  OK     $1 -> $3"; OK=$((OK+1))
  else echo "  ECHEC  $1 : attendu $2, obtenu $3"; KO=$((KO+1)); fi
}

echo "== Test de l'API : $U"
verifier "GET /health" 200 "$(code "$U/health")"
verifier "GET /health/db" 200 "$(code "$U/health/db")"
verifier "GET /slots (date valide)" 200 "$(code "$U/slots?date=$JOUR")"
verifier "GET /slots (date invalide)" 400 "$(code "$U/slots?date=pas-une-date")"

CORPS='{"court_id":1,"date":"'$JOUR'","heure_debut":"09:30","nom_joueur":"Test API"}'
REP=$(curl -s --max-time 10 -X POST -H "Content-Type: application/json" -d "$CORPS" "$U/bookings" -w " HTTP%{http_code}")
verifier "POST /bookings (nouvelle reservation)" 201 "${REP##*HTTP}"
ID=$(echo "$REP" | sed -n 's/.*"id":\([0-9]*\).*/\1/p')
verifier "POST /bookings (meme creneau)" 409 "$(code -X POST -H "Content-Type: application/json" -d "$CORPS" "$U/bookings")"
verifier "POST /bookings (heure invalide)" 400 "$(code -X POST -H "Content-Type: application/json" -d '{"court_id":1,"date":"'$JOUR'","heure_debut":"10:00","nom_joueur":"X"}' "$U/bookings")"

if [ -n "$ID" ]; then
  verifier "DELETE /bookings/$ID" 204 "$(code -X DELETE "$U/bookings/$ID")"
  verifier "DELETE /bookings/$ID (deja annulee)" 404 "$(code -X DELETE "$U/bookings/$ID")"
else
  echo "  ECHEC  identifiant de la reservation introuvable"; KO=$((KO+1))
fi

echo
echo "Resultat : $OK reussis, $KO en echec."
[ "$KO" = "0" ]
