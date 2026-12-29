#!/usr/bin/env bash
set -euo pipefail

# Région AWS imposée par le projet
REGION="us-east-1"

# Préfixe des buckets
PREFIX="heh-coralie"

ENVIRONMENTS=("dev" "staging" "prod")

for env in "${ENVIRONMENTS[@]}"; do
  BUCKET="${PREFIX}-tfstate-${env}"
  echo "Création du bucket S3 : ${BUCKET} dans ${REGION}..."

  aws s3api create-bucket \
    --bucket "${BUCKET}" \
    --region "${REGION}"

  echo "Bucket ${BUCKET} créé avec succès."
done