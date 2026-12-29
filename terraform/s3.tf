# s3.tf — le bucket "joyau" VOLONTAIREMENT expose publiquement
#
# Depuis 2023, un bucket est prive par defaut (Block Public Access actif,
# ACL desactivees). On desactive donc EXPRES ces protections pour creer la
# faille "stockage expose" — c'est un point d'analyse en soi.

resource "aws_s3_bucket" "company_secrets" {
  bucket        = "${var.prefix}-company-secrets-${data.aws_caller_identity.current.account_id}"
  force_destroy = true
}

# 1) On DESACTIVE le Block Public Access (les 4 verrous)
resource "aws_s3_bucket_public_access_block" "company_secrets" {
  bucket                  = aws_s3_bucket.company_secrets.id
  block_public_acls       = false
  block_public_policy     = false
  ignore_public_acls      = false
  restrict_public_buckets = false
}

# 2) On attache une policy de LECTURE ANONYME (Principal "*")
resource "aws_s3_bucket_policy" "company_secrets_public" {
  bucket = aws_s3_bucket.company_secrets.id
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Sid       = "LecturePubliqueAnonyme"
      Effect    = "Allow"
      Principal = "*"
      Action    = "s3:GetObject"
      Resource  = "${aws_s3_bucket.company_secrets.arn}/*"
    }]
  })
  # La policy publique n'est acceptee qu'une fois le Block Public Access retire.
  depends_on = [aws_s3_bucket_public_access_block.company_secrets]
}

# 3) De FAUX fichiers sensibles (rien de reel), pour avoir quelque chose a "voler"
resource "aws_s3_object" "fake_customers" {
  bucket       = aws_s3_bucket.company_secrets.id
  key          = "exports/customers_export.csv"
  content      = "id,nom,email,carte\n1,Client Factice,fake1@example.com,4111-XXXX-XXXX-0001\n2,Autre Factice,fake2@example.com,4111-XXXX-XXXX-0002\n"
  content_type = "text/csv"
}

resource "aws_s3_object" "fake_env" {
  bucket       = aws_s3_bucket.company_secrets.id
  key          = "config/.env"
  content      = "DB_HOST=db.interne.local\nDB_USER=app\nDB_PASSWORD=FAUX_MOT_DE_PASSE_LABO\nAPI_TOKEN=FAUX_TOKEN_LABO\n"
  content_type = "text/plain"
}

resource "aws_s3_object" "fake_note" {
  bucket       = aws_s3_bucket.company_secrets.id
  key          = "confidentiel/note.txt"
  content      = "Document FACTICE de laboratoire. Aucune donnee reelle. Sert a demontrer un bucket expose."
  content_type = "text/plain"
}
