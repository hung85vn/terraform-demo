resource "random_password" "db" {
  length           = 20
  special          = true
  override_characters = "!#$%&*+-=?"
}

resource "aws_db_subnet_group" "db" {
  name       = "${var.project}-db-subnets"
  subnet_ids = [for s in aws_subnet.private : s.id]
  tags       = { Name = "${var.project}-db-subnets" }
}

resource "aws_security_group" "db" {
  name        = "${var.project}-db-sg"
  description = "RDS security group"
  vpc_id      = aws_vpc.main.id

  egress {
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }
}

resource "aws_security_group" "db_proxy" {
  name        = "${var.project}-db-proxy-sg"
  description = "RDS Proxy security group"
  vpc_id      = aws_vpc.main.id
}

resource "aws_security_group_rule" "db_ingress_from_proxy" {
  type                     = "ingress"
  from_port                = 3306
  to_port                  = 3306
  protocol                 = "tcp"
  security_group_id        = aws_security_group.db.id
  source_security_group_id = aws_security_group.db_proxy.id
}


resource "aws_security_group_rule" "proxy_ingress_from_app" {
  type                     = "ingress"
  from_port                = 3306
  to_port                  = 3306
  protocol                 = "tcp"
  security_group_id        = aws_security_group.db_proxy.id
  source_security_group_id = aws_security_group.app.id
}

resource "aws_security_group_rule" "proxy_egress_db" {
  type                            = "egress"
  from_port                       = 3306
  to_port                         = 3306
  protocol                        = "tcp"
  security_group_id               = aws_security_group.db_proxy.id
  destination_security_group_id   = aws_security_group.db.id
}

resource "aws_db_instance" "mysql" {
  identifier                 = "${var.project}-mysql"
  engine                     = "mysql"
  engine_version             = "8.0"
  instance_class             = var.db_instance_class
  allocated_storage          = var.db_allocated_storage
  db_name                    = replace(var.project, "-", "_")
  username                   = var.db_username
  password                   = random_password.db.result
  db_subnet_group_name       = aws_db_subnet_group.db.name
  vpc_security_group_ids     = [aws_security_group.db.id]
  multi_az                   = var.db_multi_az
  publicly_accessible        = false
  skip_final_snapshot        = true
  deletion_protection        = false
  auto_minor_version_upgrade = true
  storage_encrypted          = true
  backup_retention_period    = 30
  backup_window              = "03:00-04:00"
  maintenance_window         = "sun:04:00-sun:05:00"
  tags = { Name = "${var.project}-mysql" }
}

# Store DB master credentials in Secrets Manager (JSON)
resource "aws_secretsmanager_secret" "db" {
  name = "${var.project}/db/master"
}

resource "aws_secretsmanager_secret_version" "db" {
  secret_id     = aws_secretsmanager_secret.db.id
  secret_string = jsonencode({
    username = var.db_username,
    password = random_password.db.result,
    engine   = "mysql",
    host     = aws_db_instance.mysql.address,
    port     = 3306,
    dbname   = aws_db_instance.mysql.db_name
  })
}

# IAM role for RDS Proxy to read secret
data "aws_iam_policy_document" "rds_proxy_secrets" {
  statement {
    actions   = ["secretsmanager:GetSecretValue"]
    resources = [aws_secretsmanager_secret.db.arn]
  }
}

resource "aws_iam_role" "rds_proxy" {
  name = "${var.project}-rds-proxy-role"
  assume_role_policy = jsonencode({
    Version = "2012-10-17",
    Statement = [{
      Effect = "Allow",
      Principal = { Service = "rds.amazonaws.com" },
      Action = "sts:AssumeRole"
    }]
  })
}

resource "aws_iam_policy" "rds_proxy" {
  name   = "${var.project}-rds-proxy-secrets"
  policy = data.aws_iam_policy_document.rds_proxy_secrets.json
}

resource "aws_iam_role_policy_attachment" "rds_proxy" {
  role       = aws_iam_role.rds_proxy.name
  policy_arn = aws_iam_policy.rds_proxy.arn
}

resource "aws_db_proxy" "proxy" {
  name                   = "${var.project}-proxy"
  engine_family          = "MYSQL"
  idle_client_timeout    = 1800
  require_tls            = true
  role_arn               = aws_iam_role.rds_proxy.arn
  vpc_security_group_ids = [aws_security_group.db_proxy.id]
  vpc_subnet_ids         = [for s in aws_subnet.private : s.id]

  auth {
    auth_scheme = "SECRETS"
    description = "Master auth"
    iam_auth    = "DISABLED"
    secret_arn  = aws_secretsmanager_secret.db.arn
  }
  depends_on = [aws_secretsmanager_secret_version.db]
}

resource "aws_db_proxy_default_target_group" "this" {
  db_proxy_name = aws_db_proxy.proxy.name
}

resource "aws_db_proxy_target" "this" {
  db_proxy_name          = aws_db_proxy.proxy.name
  target_group_name      = aws_db_proxy_default_target_group.this.name
  db_instance_identifier = aws_db_instance.mysql.id
}
