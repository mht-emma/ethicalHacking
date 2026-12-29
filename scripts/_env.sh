#!/usr/bin/env bash
# _env.sh — charge les valeurs du labo depuis "terraform output".
# Les scripts d'exploitation le sourcent : source ./_env.sh
# Par defaut on agit avec le profil "dev-leaked" (l'attaquant de depart).

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TF="$HERE/../terraform"

export DEV_POLICY_ARN="$(terraform -chdir="$TF" output -raw dev_policy_arn)"
export OPS_ADMIN="$(terraform -chdir="$TF" output -raw ops_admin_user)"
export EC2_ROLE_ARN="$(terraform -chdir="$TF" output -raw ec2_admin_role_arn)"
export BUCKET="$(terraform -chdir="$TF" output -raw bucket_expose)"
export WEBBOX_IP="$(terraform -chdir="$TF" output -raw web_box_ip_publique)"
export AWS_PROFILE="${AWS_PROFILE:-dev-leaked}"

echo "Profil AWS actif : $AWS_PROFILE"
echo "Bucket expose    : $BUCKET"
