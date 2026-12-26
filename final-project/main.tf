terraform {
  required_version = ">= 1.10.0, < 2.0.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
    kubernetes = {
      source  = "hashicorp/kubernetes"
      version = "~> 2.0"
    }
    helm = {
      source  = "hashicorp/helm"
      version = "~> 3.0"
    }
  }
}

provider "aws" {
  region = var.aws_region

  default_tags {
    tags = {
      Project     = var.project_name
      Environment = "learning"
      ManagedBy   = "Terraform"
    }
  }
}

data "aws_availability_zones" "available" {
  state = "available"

  filter {
    name   = "zone-type"
    values = ["availability-zone"]
  }
}

module "vpc" {
  source = "./modules/vpc"

  vpc_name       = "${var.project_name}-vpc"
  vpc_cidr_block = "10.0.0.0/16"

  public_subnets = [
    "10.0.1.0/24",
    "10.0.2.0/24",
    "10.0.3.0/24"
  ]

  private_subnets = [
    "10.0.4.0/24",
    "10.0.5.0/24",
    "10.0.6.0/24"
  ]

  availability_zones = slice(
    data.aws_availability_zones.available.names,
    0,
    3
  )

  enable_nat_gateway = true
}

module "rds" {
  source = "./modules/rds"

  name           = "${var.project_name}-db"
  use_aurora     = var.database.use_aurora
  engine         = var.database.engine
  engine_version = var.database.engine_version
  instance_class = var.database.instance_class
  multi_az       = var.database.multi_az

  vpc_id     = module.vpc.vpc_id
  subnet_ids = module.vpc.private_subnet_ids

  allowed_cidr_blocks        = var.allowed_cidr_blocks
  allowed_security_group_ids = var.allowed_security_group_ids

  database_name   = var.database.database_name
  master_username = var.database.master_username

  allocated_storage     = var.database.allocated_storage
  max_allocated_storage = var.database.max_allocated_storage
  storage_type          = var.database.storage_type

  backup_retention_period = var.database.backup_retention_period
  deletion_protection     = var.database.deletion_protection
  skip_final_snapshot     = var.database.skip_final_snapshot
  apply_immediately       = var.database.apply_immediately

  tags = {
    Project     = var.project_name
    Environment = "learning"
  }
}

module "ecr" {
  source       = "./modules/ecr"
  ecr_name     = "${var.project_name}-django"
  scan_on_push = true
}

module "eks" {
  depends_on          = [module.vpc]
  source              = "./modules/eks"
  cluster_name        = "${var.project_name}-eks"
  kubernetes_version  = var.kubernetes_version
  private_subnet_ids  = module.vpc.private_subnet_ids
  public_access_cidrs = var.cluster_public_access_cidrs
  node_instance_types = ["m7i-flex.large"]
  desired_nodes       = 2
  min_nodes           = 2
  max_nodes           = 3
}
