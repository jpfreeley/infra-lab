# AWSControlTowerExecution in every member account that sits in (or is moving
# to) a registered OU. Must exist before the OU baseline is enabled, or the
# enrollment of that account fails and the OU reports FAILED.

module "execution_role_workspaces" {
  source                = "./modules/execution_role"
  management_account_id = var.management_account_id
  providers             = { aws = aws.workspaces }
}

module "execution_role_mempalace" {
  source                = "./modules/execution_role"
  management_account_id = var.management_account_id
  providers             = { aws = aws.mempalace }
}

module "execution_role_netbird" {
  source                = "./modules/execution_role"
  management_account_id = var.management_account_id
  providers             = { aws = aws.netbird }
}

module "execution_role_sandbox" {
  source                = "./modules/execution_role"
  management_account_id = var.management_account_id
  providers             = { aws = aws.sandbox }
}

module "execution_role_test_env" {
  source                = "./modules/execution_role"
  management_account_id = var.management_account_id
  providers             = { aws = aws.test_env }
}
