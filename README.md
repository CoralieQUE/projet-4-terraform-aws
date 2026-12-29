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