# AWSControlTowerExecution role in one member account.
#
# Control Tower deploys its baseline StackSets into a member account through
# this role. Accounts vended by Account Factory get it automatically; accounts
# created with aws_organizations_account do not, so enrollment fails until it
# exists. Trust and permissions match the AWS-documented template for
# enrolling existing accounts.

terraform {
  required_version = ">= 1.7.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = ">= 6.14"
    }
  }
}

variable "management_account_id" {
  description = "Account that Control Tower runs in (trusted to assume the role)."
  type        = string
}

data "aws_iam_policy_document" "trust" {
  statement {
    actions = ["sts:AssumeRole"]
    principals {
      type        = "AWS"
      identifiers = ["arn:aws:iam::${var.management_account_id}:root"]
    }
  }
}

resource "aws_iam_role" "this" {
  name               = "AWSControlTowerExecution"
  assume_role_policy = data.aws_iam_policy_document.trust.json
  description        = "Used by AWS Control Tower to enroll and govern this account (ADR-039)."
}

resource "aws_iam_role_policy_attachment" "admin" {
  # checkov:skip=CKV_AWS_274:Control Tower requires AdministratorAccess on AWSControlTowerExecution to enroll an account
  role       = aws_iam_role.this.name
  policy_arn = "arn:aws:iam::aws:policy/AdministratorAccess"
}

output "role_arn" {
  value = aws_iam_role.this.arn
}
