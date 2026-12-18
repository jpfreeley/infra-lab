# Control Tower enrollment (ADR-039)
#
# Separate root from mgmt/org on purpose: aws_controltower_baseline needs
# AWS provider >= 6.14, and mgmt/org is still on ~> 5.0. Keeping enrollment
# here avoids a major provider upgrade in the shared org stack.

terraform {
  required_version = ">= 1.7.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.14"
    }
  }

  backend "s3" {
    bucket         = "infra-lab-tf-state-551452024305"
    key            = "mgmt/controltower/terraform.tfstate"
    region         = "us-east-1"
    dynamodb_table = "infra-lab-tf-state-locks"
    encrypt        = true
    profile        = "infra-lab"
  }
}

# Management account (Control Tower home Region).
provider "aws" {
  region  = "us-east-1"
  profile = var.aws_profile

  default_tags {
    tags = local.tags
  }
}

# One provider per member account, through OrganizationAccountAccessRole.
# Provider blocks cannot use for_each, so each account is listed here and in
# execution_roles.tf.

provider "aws" {
  alias   = "workspaces"
  region  = "us-east-1"
  profile = var.aws_profile
  assume_role {
    role_arn     = "arn:aws:iam::${var.member_accounts.workspaces}:role/OrganizationAccountAccessRole"
    session_name = "terraform-controltower"
  }
  default_tags {
    tags = local.tags
  }
}

provider "aws" {
  alias   = "mempalace"
  region  = "us-east-1"
  profile = var.aws_profile
  assume_role {
    role_arn     = "arn:aws:iam::${var.member_accounts.mempalace}:role/OrganizationAccountAccessRole"
    session_name = "terraform-controltower"
  }
  default_tags {
    tags = local.tags
  }
}

provider "aws" {
  alias   = "netbird"
  region  = "us-east-1"
  profile = var.aws_profile
  assume_role {
    role_arn     = "arn:aws:iam::${var.member_accounts.netbird}:role/OrganizationAccountAccessRole"
    session_name = "terraform-controltower"
  }
  default_tags {
    tags = local.tags
  }
}

provider "aws" {
  alias   = "sandbox"
  region  = "us-east-1"
  profile = var.aws_profile
  assume_role {
    role_arn     = "arn:aws:iam::${var.member_accounts.sandbox}:role/OrganizationAccountAccessRole"
    session_name = "terraform-controltower"
  }
  default_tags {
    tags = local.tags
  }
}

provider "aws" {
  alias   = "test_env"
  region  = "us-east-1"
  profile = var.aws_profile
  assume_role {
    role_arn     = "arn:aws:iam::${var.member_accounts.test_env}:role/OrganizationAccountAccessRole"
    session_name = "terraform-controltower"
  }
  default_tags {
    tags = local.tags
  }
}
