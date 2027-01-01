#!/usr/bin/env bash
# _env.sh — charge les valeurs du labo pour les scripts d'exploitation.
# Les scripts le sourcent : source ./_env.sh
#
# Deux modes, detectes automatiquement :
#   1) un fichier _env.local.sh existe a cote -> on prend les valeurs dedans.
#      (pour un coequipier qui n'a PAS Terraform : Emma lui donne ces valeurs,
#       voir _env.local.sh.example)
#   2) sinon -> on lit "terraform output" (machine d'Emma, qui a le state).
# Par defaut on agit avec le profil "dev-leaked" (l'attaquant de depart).

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TF="$HERE/../terraform"

if [ -f "$HERE/_env.local.sh" ]; then
  # shellcheck source=/dev/null
  source "$HERE/_env.local.sh"
  echo "Valeurs chargees depuis _env.local.sh"
else
  export DEV_POLICY_ARN="$(terraform -chdir="$TF" output -raw dev_policy_arn)"
  export OPS_ADMIN="$(terraform -chdir="$TF" output -raw ops_admin_user)"
  export EC2_ROLE_ARN="$(terraform -chdir="$TF" output -raw ec2_admin_role_arn)"
  export BUCKET="$(terraform -chdir="$TF" output -raw bucket_expose)"
  export WEBBOX_IP="$(terraform -chdir="$TF" output -raw web_box_ip_publique)"
  echo "Valeurs chargees depuis terraform output"
fi

export AWS_PROFILE="${AWS_PROFILE:-dev-leaked}"

echo "Profil AWS actif : $AWS_PROFILE"
echo "Bucket expose    : $BUCKET"
