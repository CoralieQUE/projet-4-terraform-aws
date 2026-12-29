#!/usr/bin/env bash
set -euo pipefail

# Région AWS
REGION="us-east-1"

# Préfixe personnalisé
PREFIX="heh-coralie"

ENVIRONMENTS=("dev" "staging" "prod")

for env in "${ENVIRONMENTS[@]}"; do
  BUCKET="${PREFIX}-tfstate-${env}"

  # Création du bucket uniquement s'il n'existe pas encore
  if aws s3api head-bucket --bucket "${BUCKET}" 2>/dev/null; then
    echo "Le bucket ${BUCKET} existe déjà, passage à la sécurisation..."
  else
    echo "Création du bucket S3 : ${BUCKET} dans ${REGION}..."
    aws s3api create-bucket \
      --bucket "${BUCKET}" \
      --region "${REGION}"
  fi

  # Blocage complet de l'accès public
  aws s3api put-public-access-block \
    --bucket "${BUCKET}" \
    --public-access-block-configuration \
      "BlockPublicAcls=true,IgnorePublicAcls=true,BlockPublicPolicy=true,RestrictPublicBuckets=true"

  # Activation du versionnement
  aws s3api put-bucket-versioning \
    --bucket "${BUCKET}" \
    --versioning-configuration Status=Enabled

  # Activation du chiffrement serveur par défaut (AES-256)
  aws s3api put-bucket-encryption \
    --bucket "${BUCKET}" \
    --server-side-encryption-configuration \
      '{"Rules":[{"ApplyServerSideEncryptionByDefault":{"SSEAlgorithm":"AES256"}}]}'

  echo "Bucket ${BUCKET} vérifié et sécurisé."
done