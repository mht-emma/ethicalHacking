# iam.tf — identites IAM du labo + les 3 failles d'elevation de privileges
#
# Point de depart de l'attaquant : l'utilisateur "dev-leaked" (cle fuitee).
# Sa politique "dev-policy" lui donne la reconnaissance (lecture) PLUS trois
# permissions "equivalentes-admin" plantees volontairement (familles A, B, C).

locals {
  # ARN de la policy dev construit a la main pour eviter une reference circulaire
  # (la policy se cite elle-meme dans la faille Famille A).
  dev_policy_arn = "arn:aws:iam::${data.aws_caller_identity.current.account_id}:policy/${var.prefix}-dev-policy"
}

# --- Utilisateur de depart : dev-leaked -------------------------------------
resource "aws_iam_user" "dev_leaked" {
  name          = "${var.prefix}-dev-leaked"
  force_destroy = true
}

resource "aws_iam_access_key" "dev_leaked" {
  user = aws_iam_user.dev_leaked.name
}

# --- Utilisateur privilegie cible (Famille B) : ops-admin -------------------
resource "aws_iam_user" "ops_admin" {
  name          = "${var.prefix}-ops-admin"
  force_destroy = true
}

resource "aws_iam_user_policy_attachment" "ops_admin_admin" {
  user       = aws_iam_user.ops_admin.name
  policy_arn = "arn:aws:iam::aws:policy/AdministratorAccess"
}

# --- Role administrateur portable par EC2 (Famille C) : ec2-admin-role ------
resource "aws_iam_role" "ec2_admin" {
  name = "${var.prefix}-ec2-admin-role"
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Service = "ec2.amazonaws.com" }
      Action    = "sts:AssumeRole"
    }]
  })
}

resource "aws_iam_role_policy_attachment" "ec2_admin_admin" {
  role       = aws_iam_role.ec2_admin.name
  policy_arn = "arn:aws:iam::aws:policy/AdministratorAccess"
}

resource "aws_iam_instance_profile" "ec2_admin" {
  name = "${var.prefix}-ec2-admin-profile"
  role = aws_iam_role.ec2_admin.name
}

# --- La politique de dev-leaked : recon + 3 failles -------------------------
resource "aws_iam_policy" "dev_policy" {
  name        = "${var.prefix}-dev-policy"
  description = "Politique du dev (labo) : contient 3 failles d'elevation de privileges intentionnelles"
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "Recon"
        Effect = "Allow"
        Action = [
          "iam:Get*", "iam:List*", "iam:SimulatePrincipalPolicy",
          "sts:GetCallerIdentity",
          "s3:ListAllMyBuckets", "s3:GetBucketPolicy", "s3:GetBucketPublicAccessBlock",
          "ec2:Describe*"
        ]
        Resource = "*"
      },
      {
        # FAMILLE A : dev-leaked peut reecrire SA PROPRE policy en version admin
        Sid      = "FamilleA_CreatePolicyVersion"
        Effect   = "Allow"
        Action   = ["iam:CreatePolicyVersion", "iam:SetDefaultPolicyVersion", "iam:DeletePolicyVersion"]
        Resource = local.dev_policy_arn
      },
      {
        # FAMILLE B : dev-leaked peut s'emparer de l'utilisateur ops-admin
        Sid      = "FamilleB_PrendreOpsAdmin"
        Effect   = "Allow"
        Action   = ["iam:CreateAccessKey", "iam:CreateLoginProfile", "iam:UpdateLoginProfile"]
        Resource = aws_iam_user.ops_admin.arn
      },
      {
        # FAMILLE C (1/2) : dev-leaked peut passer le role admin a une instance
        Sid      = "FamilleC_PassRole"
        Effect   = "Allow"
        Action   = "iam:PassRole"
        Resource = aws_iam_role.ec2_admin.arn
      },
      {
        # FAMILLE C (2/2) : ... et lancer une instance qui le porte
        Sid    = "FamilleC_RunInstances"
        Effect = "Allow"
        Action = [
          "ec2:RunInstances", "ec2:AssociateIamInstanceProfile",
          "ec2:CreateTags", "ec2:TerminateInstances",
          "ec2:CreateKeyPair", "ec2:DeleteKeyPair"
        ]
        Resource = "*"
      }
    ]
  })
}

resource "aws_iam_user_policy_attachment" "dev_leaked_attach" {
  user       = aws_iam_user.dev_leaked.name
  policy_arn = aws_iam_policy.dev_policy.arn
}
