# PadelBook — Frontend

Frontend HTML / CSS / JavaScript Vanilla pour l'application de réservation de terrains de padel.

## Démarrage
1. Décompresser le projet.
2. Ouvrir le dossier dans VS Code.
3. Lancer `index.html` avec l'extension Live Server (recommandé).
4. Parcourir les pages via la navigation.

## Mode démonstration
Le projet démarre avec `USE_MOCK_DATA: true` dans `js/config/api.config.js`.
Les formulaires de connexion et d'inscription simulent une session locale. Pour tester le rôle administrateur, utiliser une adresse contenant `admin` (ex. `admin@padelbook.tn`) et un mot de passe d'au moins 6 caractères.

## Connexion au backend Flask
Dans `js/config/api.config.js` :
- Modifier `API_BASE_URL` selon l'adresse de votre API.
- Passer `USE_MOCK_DATA` à `false`.

Les routes utilisées dans les services sont des conventions à adapter aux routes réelles du backend :
- `POST /api/auth/login`
- `POST /api/auth/register`
- `GET /api/courts`
- `GET/POST/DELETE /api/reservations`
- `GET/POST /api/matches`
- `POST /api/matches/:id/join`
- `POST /api/payments`
- `GET /api/payments`

Format de connexion attendu (à adapter) :
```json
{
  "access_token": "JWT_TOKEN",
  "user": {
    "id": 1,
    "first_name": "Jean",
    "last_name": "Dupont",
    "email": "jean@example.com",
    "role": "player"
  }
}
```

## Arborescence
- `pages/` : pages publiques, joueur et administrateur
- `css/` : design system, styles globaux, composants et responsive
- `js/config/` : configuration API
- `js/services/` : communication REST
- `js/components/` : composants partagés
- `js/pages/` : comportements des pages
- `assets/` : répertoire prévu pour les images et icônes

## Important
Les données visibles dans les tableaux et cartes sont des données de démonstration. Elles ne sont ni réelles ni persistées. La sécurité des rôles et des autorisations doit impérativement être appliquée côté backend Flask : masquer un lien dans le frontend ne protège pas une route API.
=======
# PadelBook : infrastructure AWS 3-tiers

Projet ING-4-CIM. Reservation de terrains de padel sur AWS Academy Learner Lab (us-east-1).
Groupe : MSALMI Sarra, BARAKET Chaima, HAGGUI Maram, HDHILI Molka.

## Ce qui est deploye
- L3 : VPC, 6 sous-reseaux, Internet Gateway, groupes de securite, NAT instance.
- L4 : ALB, Launch Template, Auto Scaling Group (min 2, max 3, CPU 60 %).
- L5 : RDS MySQL prive, sauvegardes, bucket S3 (en cours).

Le front est decrit dans `README-frontend.md`.

## Prerequis
Git Bash, Git, Terraform 1.11 ou plus, AWS CLI.

## 1. Identifiants AWS (a chaque seance)
1. AWS Academy : Start Lab, AWS Details, Show.
2. Copier les 3 valeurs dans `~/.aws/credentials`.
3. Verifier : `aws sts get-caller-identity`

## 2. Premiere fois seulement
```bash
bash scripts/bootstrap-state.sh
bash scripts/apply.sh
bash scripts/verifier.sh
>>>>>>> 7a0574826664eab78eca41cac337eb63556530e7
- Rapport de coûts : [docs/rapport-couts.md](docs/rapport-couts.md)
- Sécurité : [docs/securite.md](docs/securite.md)