variable "aws_profile" {
  description = "AWS CLI profile for the management account."
  type        = string
  default     = "infra-lab"
}

variable "management_account_id" {
  description = "Management account ID (Control Tower home)."
  type        = string
  default     = "551452024305"
}

variable "member_accounts" {
  description = "Member account IDs that need the AWSControlTowerExecution role before their OU is registered."
  type = object({
    workspaces = string
    mempalace  = string
    netbird    = string
    sandbox    = string
    test_env   = string
  })
  default = {
    workspaces = "815802018602"
    mempalace  = "310697203282"
    netbird    = "300077301490"
    sandbox    = "743775793023"
    test_env   = "970353898303"
  }
}

variable "registered_ous" {
  description = "Names of the top-level OUs to register with Control Tower (AWSControlTowerBaseline)."
  type        = set(string)
  default     = ["Workloads", "Sandbox", "Infrastructure", "Security"]
}

variable "baseline_version" {
  description = "AWSControlTowerBaseline version. 5.0 is the version compatible with landing zone 4.0."
  type        = string
  default     = "5.0"
}

variable "identity_center_enabled_baseline_arn" {
  description = "Enabled-baseline ARN of the IdentityCenterBaseline on the management account (aws controltower list-enabled-baselines)."
  type        = string
  default     = "arn:aws:controltower:us-east-1:551452024305:enabledbaseline/XAKEPDN2JMI2CD0JM"
}
