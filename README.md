# Automatisation d'une infrastructure AWS avec Terraform et GitHub Actions

Projet individuel d'Infrastructure as Code (IaC) déployant une architecture multi-environnements (`dev`, `staging`, `prod`) sur AWS (`us-east-1`).

## Buckets S3 d'état Terraform (adaptation des noms)

Les noms de buckets S3 étant uniques à l'échelle mondiale, le préfixe `heh-tfstate-*` était déjà utilisé. Le préfixe **`heh-coralie`** a été retenu de manière cohérente pour l'ensemble du projet (script d'amorçage, backends et variables) :

| Environnement | Bucket S3 d'état | Région | Sécurisation |
| --- | --- | --- | --- |
| `dev` | `heh-coralie-tfstate-dev` | `us-east-1` | Accès public bloqué, versionnement, chiffrement AES-256 |
| `staging` | `heh-coralie-tfstate-staging` | `us-east-1` | Accès public bloqué, versionnement, chiffrement AES-256 |
| `prod` | `heh-coralie-tfstate-prod` | `us-east-1` | Accès public bloqué, versionnement, chiffrement AES-256 |

## Amorçage (Fiche 1)

Les buckets d'état sont créés et sécurisés une seule fois avant le premier `terraform init` via :

```bash
bash scripts/create_bucket.sh
```

## Architecture Terraform (Fiche 2)

Le code est découpé en deux composants indépendants (chacun avec son propre état S3) et un module réutilisable :

- `terraform/environments/<env>/network` : VPC, sous-réseaux publics/privés sur 2 AZ, Internet Gateway et NAT Gateway(s) via `terraform-aws-modules/vpc/aws`.
- `terraform/modules/application` : module réutilisable (AMI Amazon Linux 2023 via SSM, Security Group HTTP uniquement, instance EC2 avec `user_data` Nginx).
- `terraform/environments/<env>/application` : lit les sorties réseau via `terraform_remote_state` et appelle le module `application`.

### Ordre d'exécution local (`dev`)

- **Déploiement :** `network` puis `application`
- **Destruction :** `application` puis `network`

## Intégration continue — CI (Fiche 3)

Le workflow `.github/workflows/terraform-ci.yml` se déclenche à chaque Pull Request vers `main` pour les composants de `dev` (`dev/network` et `dev/application`) :

1. Vérification du formatage (`terraform fmt -check`), initialisation (`terraform init`) et validation (`terraform validate`).
2. Génération du plan (`terraform plan`), analyse de sécurité statique (**Checkov**) et estimation des coûts (**Infracost**).
3. Publication / mise à jour d'un commentaire récapitulatif par composant sur la Pull Request via `actions/github-script` (même en cas d'échec).
4. Job de synthèse unique **`Synthèse CI (alls-green)`** via `re-actors/alls-green` (`if: always()`), destiné à protéger `main`.

### Sécurité Checkov
- **Durcissements appliqués dans `modules/application` :** chiffrement du volume EBS racine, IMDSv2 obligatoire (`http_tokens = "required"`), `ebs_optimized = true`, trafic sortant restreint aux ports utiles à `dnf` (80, 443, 53).
- **Exceptions documentées (`# checkov:skip=...`) :** `CKV_TF_1` (module officiel du Terraform Registry versionné `~> 6.0`), `CKV_AWS_260` et `CKV_AWS_88` (serveur Nginx HTTP public imposé par l'architecture), `CKV_AWS_126` (coût CloudWatch), `CKV2_AWS_41` (pas d'accès API AWS + restrictions IAM du Learner Lab).

## Déploiement continu, protection de `main` et sécurité (Fiche 4)

### Workflow CD (`.github/workflows/terraform-cd.yml`)
- Déclenché automatiquement à chaque fusion sur `main` (`concurrency` activé avec `cancel-in-progress: false` pour protéger l'état S3).
- Enchaîne pour chaque environnement `network` puis `application` (`needs:`) : `terraform init`, `terraform plan -out=tfplan`, affichage du plan dans `$GITHUB_STEP_SUMMARY`, archivage de `tfplan` en artefact (rétention limitée à **5 jours**), `terraform apply tfplan`, puis export des outputs.
- **Approbation manuelle (`trstringer/manual-approval`) :** conditionnée strictement à `env.ENVIRONMENT == 'prod'` (testée temporairement sur `dev` puis rétablie). `dev` et `staging` se déploient en continu sans pause.

### Protection de `main` et durcissement
- **Ruleset actif sur `main` :** commit direct bloqué, 1 approbation obligatoire par un pair (*peer review*) et succès requis du job de synthèse `Synthèse CI (alls-green)`.
- **Moindre privilège :** `contents: read` uniquement sur les jobs `dev` et `staging` (`issues: write` réservé uniquement aux déploiements nécessitant l'approbation manuelle `prod`).
- **GitHub Environments (`dev`, `staging`, `prod`) :** restreints à la branche `main` uniquement pour tracer et encadrer les déploiements. *(Note : en AWS réel, chaque environnement utiliserait un rôle IAM dédié via OIDC ; sur AWS Academy Learner Lab, les jetons temporaires de session restent centralisés dans les Repository Secrets.)*

### Limites constatées des workflows statiques (préparation Fiche 5)
L'ajout de l'environnement `staging` a nécessité :
- L'ajout manuel de 2 chemins dans la matrice fixe de `.github/workflows/terraform-ci.yml`.
- La duplication complète de 2 jobs (~160 lignes) dans `.github/workflows/terraform-cd.yml`.
- Un déploiement en deux Pull Requests (`network` puis `application`) car la CI statique planifie tous les composants à chaque PR, même ceux non modifiés.

## Pipelines dynamiques et environnement `prod` (Fiche 5)

### Source d'inspiration et adaptations
Les workflows dynamiques `.github/workflows/terraform-ci.yml` et `.github/workflows/terraform-cd.yml` s'inspirent de l'article :
> *« The only Terraform pipeline you will ever need »* — Zencore  
> https://medium.com/zencore/the-only-terraform-pipeline-you-will-ever-need-github-actions-for-multi-environment-deployments-a2cb25d72473

Adaptations réalisées pour ce projet :
- **Unité de déploiement :** tout dossier `terraform/environments/<env>/<composant>` existant et contenant au moins un fichier `*.tf`. Toute modification hors de `terraform/environments/` (`README.md`, workflows, `terraform/modules/application/`) renvoie une liste vide `[]` et saute les jobs Terraform.
- **Détection dynamique (`detect`) :** script Python natif sur `git diff --name-only` (`origin/<base_ref>...HEAD` en CI, `before..sha` en CD) produisant un tableau JSON regroupé par environnement.
- **Matrice par environnement et ordre `network` → `application` :** la matrice lance un job indépendant par environnement touché (`fail-fast: false`), dans lequel `network` s'exécute avant `application`. Si `network` échoue, `application` du même environnement n'est pas exécuté, sans bloquer les autres environnements.
- **Authentification :** conservation des secrets temporaires AWS Academy Learner Lab (OIDC / Workload Identity Federation non disponibles dans ce contexte).
- **CI dynamique :** commentaire complet par composant via `actions/github-script` (y compris en cas d'échec), estimation **Infracost** exécutée sur `network` (NAT Gateways) et `application` (EC2/EBS), et job de synthèse `Synthèse CI (alls-green)` adapté avec `allowed-skips: terraform-ci`.
- **CD dynamique :** nommage d'artefact unique sans `/` (`tfplan-<env>-<composant>-<run_id>`, rétention 5 jours), rattachement dynamique aux GitHub Environments (`environment: ${{ matrix.target.env }}`) et approbation manuelle `trstringer/manual-approval` déclenchée automatiquement uniquement lorsque `matrix.target.env == 'prod'`.

### Déploiement de `prod` et gestion des coûts
L'environnement `prod` (`10.30.0.0/16`, `single_nat_gateway = false` soit 2 NAT Gateways, `t3.medium`, bucket `heh-coralie-tfstate-prod`) a été ajouté et déployé automatiquement par les pipelines dynamiques **sans aucune modification des workflows**, puis vérifié (HTTP `heh - prod` + console/CLI AWS) et détruit dans l'ordre inverse (`application` puis `network`) pour éviter tout coût continu.