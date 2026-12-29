# outputs.tf — ce dont l'equipe a besoin apres le deploiement

output "dev_leaked_access_key_id" {
  description = "Cle d'acces de l'attaquant de depart (dev-leaked)"
  value       = aws_iam_access_key.dev_leaked.id
}

output "dev_leaked_secret_access_key" {
  description = "Secret de dev-leaked. A lire avec : terraform output -raw dev_leaked_secret_access_key"
  value       = aws_iam_access_key.dev_leaked.secret
  sensitive   = true
}

output "bucket_expose" {
  description = "Nom du bucket S3 expose (le joyau)"
  value       = aws_s3_bucket.company_secrets.bucket
}

output "web_box_ip_publique" {
  description = "IP publique de l'instance web-box (pour le scan nmap)"
  value       = aws_instance.web_box.public_ip
}

output "ec2_admin_role_arn" {
  description = "ARN du role admin portable par EC2 (cible Famille C)"
  value       = aws_iam_role.ec2_admin.arn
}

output "ops_admin_user" {
  description = "Nom de l'utilisateur privilegie (cible Famille B)"
  value       = aws_iam_user.ops_admin.name
}

output "dev_policy_arn" {
  description = "ARN de la policy de dev-leaked (cible Famille A)"
  value       = aws_iam_policy.dev_policy.arn
}
