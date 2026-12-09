
terraform {
  required_version = ">= 1.5.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

provider "aws" {
  region = var.aws_region
}
locals {
  frontend_hash = sha256(join("", [
    for file in sort(fileset("${path.root}/../../../frontend", "**")) :
    filesha256("${path.root}/../../../frontend/${file}")
  ]))
}

locals {
  frontend_hash = sha256(join("", [
    for file in sort(fileset("${path.root}/../../../frontend", "**")) :
    filesha256("${path.root}/../../../frontend/${file}")
  ]))
}

module "application" {
  source = "../../modules/application"

  environment        = var.environment
  vpc_cidr           = var.vpc_cidr
  subnet_cidr        = var.subnet_cidr
  availability_zone  = var.availability_zone

  ami_id        = var.ami_id
  instance_type = var.instance_type
  frontend_deployment_hash = local.frontend_hash
}

