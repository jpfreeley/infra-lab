# Register top-level OUs with Control Tower.
#
# Landing zone 4.0 does not create or register OUs. Until an OU has an
# AWSControlTowerBaseline, its accounts get no Control Tower controls, no
# Config recorder and no baseline roles, even though the OU exists and SCPs
# apply. Enabling the baseline on an OU enrolls every account in it.

data "aws_organizations_organization" "org" {}

data "aws_organizations_organizational_units" "root" {
  parent_id = data.aws_organizations_organization.org.roots[0].id
}

locals {
  tags = {
    Project   = "infra-lab"
    ManagedBy = "terraform"
    Adr       = "ADR-039"
  }

  ou_arn_by_name = { for ou in data.aws_organizations_organizational_units.root.children : ou.name => ou.arn }

  baseline_arn = {
    aws_control_tower = "arn:aws:controltower:us-east-1::baseline/17BSJV3IGJ2QSGA2"
  }
}

resource "aws_controltower_baseline" "ou" {
  for_each = var.registered_ous

  baseline_identifier = local.baseline_arn.aws_control_tower
  baseline_version    = var.baseline_version
  target_identifier   = local.ou_arn_by_name[each.key]

  # Required while the landing zone manages IAM Identity Center
  # (manifest accessManagement.enabled = true).
  parameters {
    key   = "IdentityCenterEnabledBaselineArn"
    value = var.identity_center_enabled_baseline_arn
  }

  # Every account in these OUs must have AWSControlTowerExecution first.
  depends_on = [
    module.execution_role_workspaces,
    module.execution_role_mempalace,
    module.execution_role_netbird,
    module.execution_role_sandbox,
    module.execution_role_test_env,
  ]
}
