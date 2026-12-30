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