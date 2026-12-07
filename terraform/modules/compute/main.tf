# TODO: Substitua ec2_public_key pelo conteúdo real da sua chave pública SSH antes do apply.

# ---------------------------------------------------------------------------
# Busca a AMI mais recente do Amazon Linux 2023
# ---------------------------------------------------------------------------
data "aws_ami" "amazon_linux_2023" {
  most_recent = true
  owners      = ["amazon"]

  filter {
    name   = "name"
    values = ["al2023-ami-*-x86_64"]
  }

  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }
}

# ---------------------------------------------------------------------------
# Referencia o LabRole existente no AWS Learn Lab via data source
# NÃO crie aws_iam_role — o Learn Lab bloqueia criação de roles IAM
# ---------------------------------------------------------------------------
data "aws_iam_instance_profile" "lab_role" {
  name = "LabInstanceProfile"
}

# ---------------------------------------------------------------------------
# Par de chaves SSH
# ---------------------------------------------------------------------------
resource "aws_key_pair" "moodle" {
  key_name   = "${var.project_name}-key"
  public_key = var.ec2_public_key
}

# ---------------------------------------------------------------------------
# Instância EC2
# ---------------------------------------------------------------------------
resource "aws_instance" "moodle" {
  ami                    = data.aws_ami.amazon_linux_2023.id
  instance_type          = var.ec2_instance_type
  subnet_id              = var.public_subnet_id
  vpc_security_group_ids = [var.ec2_security_group_id]
  key_name               = aws_key_pair.moodle.key_name
  iam_instance_profile   = data.aws_iam_instance_profile.lab_role.name

  user_data = templatefile("${path.module}/user_data.sh", {
    db_host     = var.db_host
    db_port     = var.db_port
    db_name     = var.db_name
    db_username = var.db_username
    db_password = var.db_password
  })

  tags = {
    Name = "${var.project_name}-ec2"
  }
}
