# test scenario 4.7 module

data "aws_ssm_parameter" "al2023_ami" {
  name = "/aws/service/ami-amazon-linux-latest/al2023-ami-kernel-default-x86_64"
}

resource "aws_security_group" "web" {
  # checkov:skip=CKV_AWS_260:Architecture imposee sans ALB ni HTTPS - Nginx expose en HTTP (port 80)
  name        = "${var.project}-${var.env}-web-sg"
  description = "Autorise uniquement le trafic HTTP entrant vers le serveur web Nginx"
  vpc_id      = var.vpc_id

  ingress {
    description = "HTTP depuis Internet"
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    description = "HTTPS sortant pour les depots de paquets dnf"
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    description = "HTTP sortant pour les depots de paquets dnf"
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    description = "DNS UDP sortant pour la resolution de noms"
    from_port   = 53
    to_port     = 53
    protocol    = "udp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    description = "DNS TCP sortant pour la resolution de noms"
    from_port   = 53
    to_port     = 53
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "${var.project}-${var.env}-web-sg"
  }
}

resource "aws_instance" "web" {
  # checkov:skip=CKV_AWS_88:Architecture imposee - instance EC2 en sous-reseau public avec DNS public requis
  # checkov:skip=CKV_AWS_126:Monitoring detaille CloudWatch desactive pour maitriser les couts Learner Lab
  # checkov:skip=CKV2_AWS_41:Aucun acces API AWS requis par Nginx et creation de roles IAM restreinte en Learner Lab
  ami                         = data.aws_ssm_parameter.al2023_ami.value
  instance_type               = var.instance_type
  subnet_id                   = var.subnet_id
  vpc_security_group_ids      = [aws_security_group.web.id]
  associate_public_ip_address = true
  ebs_optimized               = true

  metadata_options {
    http_endpoint = "enabled"
    http_tokens   = "required"
  }

  root_block_device {
    encrypted = true
  }

  user_data = templatefile("${path.module}/templates/user_data.sh.tpl", {
    project = var.project
    env     = var.env
  })
  user_data_replace_on_change = true

  tags = {
    Name = "${var.project}-${var.env}-nginx"
  }
}