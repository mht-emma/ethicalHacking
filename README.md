# Labo d'audit cloud AWS — code prêt à lancer

Dépôt de départ pour la **soirée AWS** : on déploie un labo volontairement
vulnérable, on l'audite, on exploite les failles, on corrige, on prouve
l'avant/après. Tout est en **Terraform + AWS CLI + boto3** (API stables) — rien
ne dépend de l'interface web d'AWS, qui, elle, change souvent.

> ⚠️ **À déployer uniquement dans un compte AWS dédié au labo.** Ces ressources
> sont *volontairement* vulnérables. Détruire après usage (`terraform destroy`).

## Prérequis
- Poste prêt (TP00) : `aws`, `terraform`, `python3`, `boto3` (venv), `jq`, `nmap`.
- Compte AWS (TP01) + `aws configure` avec un utilisateur **admin** (TP02).
- Région : `us-east-1` par défaut (modifiable dans `terraform/variables.tf`).

## Ordre d'exécution (le soir J)

### 1. Déployer le labo — TP04 (profil admin)
```bash
cd terraform
terraform init
terraform apply          # tape "yes"
terraform output         # note le bucket, l'IP de web-box, etc.
```
Récupère les clés de l'attaquant de départ et crée son profil :
```bash
aws configure set aws_access_key_id  "$(terraform output -raw dev_leaked_access_key_id)"     --profile dev-leaked
aws configure set aws_secret_access_key "$(terraform output -raw dev_leaked_secret_access_key)" --profile dev-leaked
aws configure set region us-east-1 --profile dev-leaked
```

### 2. Cartographie & inventaire — TP05 (profil admin)
```bash
cd scripts
python3 inventaire.py        # résumé + inventaire.json
```

### 3. Audit automatisé — TP06 (profil admin)
```bash
prowler aws                  # findings + IDs CIS
scout aws                    # rapport HTML
```

### 4. Exploitation des 3 chemins de privesc — TP07 (profil dev-leaked)
```bash
cd scripts
AWS_PROFILE=dev-leaked bash exploit_famille_A.sh   # s'auto-octroie admin
AWS_PROFILE=dev-leaked bash exploit_famille_B.sh   # prend ops-admin
AWS_PROFILE=dev-leaked bash exploit_famille_C.sh   # pivote via EC2 (le plus long)
```
> Astuce : la Famille A modifie la policy de dev-leaked. Pour tester B et C
> « proprement » depuis le point de départ, lance-les AVANT A, ou relance la
> remédiation entre deux.

### 5. Stockage & réseau — TP08
```bash
# S3 exposé : lecture SANS aucune authentification
aws s3 ls "s3://$(cd ../terraform && terraform output -raw bucket_expose)" --no-sign-request
# Port SSH ouvert à Internet
nmap -p22 "$(cd ../terraform && terraform output -raw web_box_ip_publique)"
```

### 6. Remédiation + avant/après — TP09 (profil admin)
```bash
python3 scripts/avant_apres.py        # AVANT : tout "allowed"
bash remediation/remediation.sh       # applique les correctifs
python3 scripts/avant_apres.py        # APRÈS : tout "denied"
# puis rejoue les exploits : ils doivent échouer (AccessDenied)
```

### 7. Nettoyage (important — coût + sécurité)
```bash
cd terraform
terraform destroy        # tape "yes"
```
(Si la Famille C a lancé des instances « attaquant », termine-les d'abord :
`aws ec2 terminate-instances --instance-ids <id>`.)

## Points « AWS à jour »
- Le code utilise les **API Terraform/CLI**, pas la console → insensible aux
  changements d'interface web.
- L'**AMI** est récupérée dynamiquement (paramètre SSM Amazon Linux 2023) :
  pas d'ID en dur, valable dans toute région.
- Les **droits IAM mettent ~10 s à se propager** : si une commande échoue juste
  après une modif, réessaie (les scripts attendent déjà un peu).
- `t2.micro` est éligible au palier gratuit dans la plupart des régions ;
  si ta région ne l'a pas, remplace par `t3.micro` dans `terraform/network.tf`.

## Contenu
```
terraform/   main.tf variables.tf iam.tf s3.tf network.tf outputs.tf
scripts/     _env.sh inventaire.py exploit_famille_A/B/C.sh avant_apres.py
remediation/ remediation.sh
```
