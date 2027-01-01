#!/usr/bin/env bash
# TP09 — Remediation. A lancer AVEC UN PROFIL ADMIN (pas dev-leaked).
# Applique le moindre privilege et referme les expositions, puis les attaques
# des TP07/TP08 doivent echouer (verifier avec avant_apres.py et en rejouant).
#
#   bash remediation/remediation.sh
set -e
HERE="$(cd "$(dirname "$0")" && pwd)"
TF="$HERE/../terraform"
PREFIX="${PREFIX:-labo}"

# Valeurs du labo : depuis _env.local.sh (coequipier sans Terraform) sinon terraform output
LOCAL="$HERE/../scripts/_env.local.sh"
if [ -f "$LOCAL" ]; then
  # shellcheck source=/dev/null
  source "$LOCAL"   # fournit DEV_POLICY_ARN, BUCKET, ...
  echo "[*] Valeurs chargees depuis scripts/_env.local.sh"
else
  DEV_POLICY_ARN="$(terraform -chdir="$TF" output -raw dev_policy_arn)"
  BUCKET="$(terraform -chdir="$TF" output -raw bucket_expose)"
  echo "[*] Valeurs chargees depuis terraform output"
fi
SG=$(aws ec2 describe-security-groups --filters "Name=group-name,Values=${PREFIX}-sg-open" --query 'SecurityGroups[0].GroupId' --output text)

echo "[*] IAM : on remplace la policy de dev-leaked par une version recon SEULEMENT"
cat > /tmp/dev_recon.json <<'EOF'
{ "Version": "2012-10-17",
  "Statement": [ {
    "Sid": "ReconSeulement", "Effect": "Allow",
    "Action": ["iam:Get*","iam:List*","sts:GetCallerIdentity","ec2:Describe*","s3:ListAllMyBuckets"],
    "Resource": "*"
  } ] }
EOF
aws iam create-policy-version --policy-arn "$DEV_POLICY_ARN" --policy-document file:///tmp/dev_recon.json --set-as-default
echo "    -> familles A, B et C fermees (plus de CreatePolicyVersion / Create* / PassRole)."

echo "[*] S3 : on retire la policy publique et on reactive le Block Public Access"
aws s3api delete-bucket-policy --bucket "$BUCKET" || true
aws s3api put-public-access-block --bucket "$BUCKET" \
  --public-access-block-configuration BlockPublicAcls=true,IgnorePublicAcls=true,BlockPublicPolicy=true,RestrictPublicBuckets=true
echo "    -> bucket redevenu prive."

echo "[*] Reseau : on ferme SSH (22) ouvert au monde"
aws ec2 revoke-security-group-ingress --group-id "$SG" --protocol tcp --port 22 --cidr 0.0.0.0/0 || true
echo "    -> port 22 n'est plus ouvert a 0.0.0.0/0."

echo
echo "[+] Remediation appliquee. Verifie :"
echo "    - python3 scripts/avant_apres.py   (doit tout afficher 'denied')"
echo "    - rejoue exploit_famille_A/B/C.sh   (doivent renvoyer AccessDenied)"
echo "    - rejoue l'acces anonyme au bucket  (doit etre refuse)"
