# network.tf — VPC avec un sous-reseau public, un Security Group et un NACL
# volontairement trop ouverts, et une instance exposee "web-box".

# --- VPC + sous-reseau public ----------------------------------------------
resource "aws_vpc" "lab" {
  cidr_block           = "10.0.0.0/16"
  enable_dns_hostnames = true
  tags                 = { Name = "${var.prefix}-vpc" }
}

resource "aws_internet_gateway" "lab" {
  vpc_id = aws_vpc.lab.id
  tags   = { Name = "${var.prefix}-igw" }
}

resource "aws_subnet" "public" {
  vpc_id                  = aws_vpc.lab.id
  cidr_block              = "10.0.1.0/24"
  map_public_ip_on_launch = true
  tags                    = { Name = "${var.prefix}-public-subnet" }
}

resource "aws_route_table" "public" {
  vpc_id = aws_vpc.lab.id
  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.lab.id
  }
  tags = { Name = "${var.prefix}-public-rt" }
}

resource "aws_route_table_association" "public" {
  subnet_id      = aws_subnet.public.id
  route_table_id = aws_route_table.public.id
}

# --- FAILLE : Security Group avec SSH (22) ouvert a tout Internet ----------
resource "aws_security_group" "open" {
  name        = "${var.prefix}-sg-open"
  description = "LABO : SSH ouvert a 0.0.0.0/0 (mauvaise configuration intentionnelle)"
  vpc_id      = aws_vpc.lab.id

  ingress {
    description = "SSH ouvert au monde entier (faille)"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = { Name = "${var.prefix}-sg-open" }
}

# --- FAILLE : Network ACL permissif (tout autorise, entree et sortie) ------
resource "aws_network_acl" "permissive" {
  vpc_id     = aws_vpc.lab.id
  subnet_ids = [aws_subnet.public.id]

  ingress {
    protocol   = "-1"
    rule_no    = 100
    action     = "allow"
    cidr_block = "0.0.0.0/0"
    from_port  = 0
    to_port    = 0
  }
  egress {
    protocol   = "-1"
    rule_no    = 100
    action     = "allow"
    cidr_block = "0.0.0.0/0"
    from_port  = 0
    to_port    = 0
  }
  tags = { Name = "${var.prefix}-nacl-permissif" }
}

# --- Instance exposee "web-box" --------------------------------------------
# AMI recuperee dynamiquement (Amazon Linux 2023) : pas d'ID en dur, donc
# valable dans n'importe quelle region et robuste aux mises a jour AWS.
data "aws_ssm_parameter" "al2023" {
  name = "/aws/service/ami-amazon-linux-latest/al2023-ami-kernel-default-x86_64"
}

resource "aws_instance" "web_box" {
  ami                         = data.aws_ssm_parameter.al2023.value
  instance_type               = "t2.micro" # eligible au palier gratuit dans la plupart des regions
  subnet_id                   = aws_subnet.public.id
  vpc_security_group_ids      = [aws_security_group.open.id]
  associate_public_ip_address = true

  # IMDS laisse accessible (par defaut IMDSv2) : utile pour la demo Famille C
  metadata_options {
    http_tokens   = "optional"
    http_endpoint = "enabled"
  }

  tags = { Name = "${var.prefix}-web-box" }
}
