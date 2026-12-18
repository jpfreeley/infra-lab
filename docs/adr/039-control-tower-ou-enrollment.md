# ADR-039: Register OUs with Control Tower, Keep Terraform Account Vending

## Status

Accepted 2026-12-18. Amends ADR-005, which said accounts would come from
Account Factory. Applied 2026-12-18: the Workloads, Sandbox, Infrastructure
and Security OUs and all five member accounts report SUCCEEDED on baseline
5.0, with a Config recorder running in each governed Region.

## Context

A live check on 2026-11-20 found that Control Tower governed almost none of
the organization:

| Target | Control Tower state |
| --- | --- |
| Management, Audit, Log Archive | Enrolled through the landing zone's own account baselines |
| Core OU (Audit, Log Archive) | 16 controls, governed by the landing zone |
| Custom OU and its child OU | `AWSControlTowerBaseline` 1.0, registered by hand in the console; no accounts |
| Workloads OU (workspaces, mempalace, netbird) | Not registered |
| Sandbox OU (sandbox) | Not registered |
| Infrastructure OU, Security OU | Not registered, empty |
| test-env account (2019) | In the organization root, not enrolled |

None of the five member accounts had the `AWSControlTowerExecution` role or
an AWS Config recorder. The org conformance pack in
`infra/mgmt/org/config_conformance_packs.tf` therefore had nothing to evaluate
in member accounts, and no Control Tower detective or preventive controls
applied to them. The only guardrails in force were the hand-written SCPs
attached to each OU.

Two things combined to produce this:

1. Landing zone 4.0 does not create or register OUs. An OU is governed only
   after `EnableBaseline` puts `AWSControlTowerBaseline` on it. ADR-005 moved
   OU management to native Terraform (`ou_structure.tf`) but nothing in
   Terraform ever enabled a baseline; `control_tower.tf` holds only the
   landing zone.
2. Every member account was created with `aws_organizations_account`.
   Organizations creates the account and `OrganizationAccountAccessRole`,
   but not `AWSControlTowerExecution`, and does not enroll the account.
   ADR-005 assumed Account Factory, which does both, but Account Factory was
   never used after 2019. Its one provisioned product from that time is
   TAINTED and points at an account that has since left the organization.

Other findings that shape the fix:

- The landing zone manifest has no CloudTrail section, so Control Tower runs
  no organization trail. The custom `infra-lab-org-trail` in
  `cloudtrail.tf` is the only trail; enrollment does not add a competing one.
- `local.scp_exempt_role_arns` already exempts `AWSControlTowerExecution` and
  `AWSCloudFormationStackSetExecutionRole`. The deny-disable-security-services,
  region and service-boundary SCPs should not block the baseline StackSets,
  including in `us-east-2` and `eu-west-1`, which Control Tower governs but
  the region SCP otherwise denies.
- `aws_controltower_baseline` first shipped in AWS provider 6.14.0.
  `infra/mgmt/org` is pinned to `~> 5.0`.
- `AWSControlTowerBaseline` 5.0 is the version compatible with landing zone
  4.0. Because the landing zone manages IAM Identity Center, the baseline
  needs the `IdentityCenterEnabledBaselineArn` parameter.

## Decision

### Register the OUs in a new Terraform root

`infra/mgmt/controltower` (state key `mgmt/controltower/terraform.tfstate`)
holds:

- `AWSControlTowerExecution` in each member account (trust: management
  account root; policy: `AdministratorAccess`, as in the AWS template for
  enrolling existing accounts). One provider alias per account, through
  `OrganizationAccountAccessRole`.
- `aws_controltower_baseline` (`AWSControlTowerBaseline` 5.0) on the
  Workloads, Sandbox, Infrastructure and Security OUs, after the roles
  exist. Enabling the baseline on an OU enrolls every account in it.

A separate root, rather than adding these to `infra/mgmt/org`, keeps the
provider 6.x requirement out of the shared org stack. Upgrading that stack
across a major provider version is its own change with its own plan review,
and is not a prerequisite for enrollment.

The Custom OU and its child are left as they are. They are empty console
leftovers on baseline 1.0; registering or removing them is a separate
cleanup.

### Keep `aws_organizations_account` for new accounts

New accounts stay as `aws_organizations_account` resources in
`infra/mgmt/org`, placed in a registered OU. The account gets
`AWSControlTowerExecution` from this root, and Control Tower enrolls it
because its OU carries the baseline.

Account Factory and Account Factory for Terraform (AFT) were considered:

- Account Factory provisions through Service Catalog. Its products drift
  from Terraform, and the one product it made here (2019) was still sitting
  TAINTED when this review found it.
- AFT adds a pipeline (CodePipeline, CodeBuild, DynamoDB, several repos and a
  dedicated AFT management account) sized for organizations that vend
  accounts often. This organization added four accounts in 2026.

The cost of keeping Terraform vending is one extra step per account: add it
to `member_accounts` and an execution-role module call here before or along
with creating it.

### test-env and netbird

- test-env (in the root since 2019) moves to the Sandbox OU so it is
  enrolled with sandbox. It is not imported into Terraform: its root email
  address would have to appear in this public repository. The move is done
  once with `aws organizations move-account`.
- The netbird account is empty since ADR-038 was superseded, but it sits in
  Workloads and is enrolled with that OU. Closing it is a separate decision.

### Remove the TAINTED Account Factory product

The provisioned product `jpf-test2` was terminated with `--ignore-errors` on
2026-12-18. Its account is no longer in the organization, so there was nothing
to clean up behind it. The termination record reads FAILED (Control Tower could
not find the account), but the product itself is gone.

## Consequences

- Member accounts get Control Tower controls, a Config recorder in each
  governed Region and the baseline roles. The org conformance pack starts
  evaluating them.
- AWS Config recording in four governed Regions across five member accounts
  adds a small recurring cost (configuration items for mostly idle accounts).
  Watch the first full month in Cost Explorer.
- `AWSControlTowerExecution` is an administrator role trusted by the
  management account. The shared exemption list already exempts it from the
  hand-written SCPs, so access to the management account is what protects it.
- Enrolling an account that already has a Config recorder or delivery
  channel fails. None exist today; a future account must not create one
  before enrollment.
- Each new account needs two edits (the account in `infra/mgmt/org`, the
  execution role here). Apply the role before the account lands in a
  registered OU, or re-run enrollment for that account afterward.
- Landing zone upgrades can raise the required `AWSControlTowerBaseline`
  version. Bump `baseline_version` in this root when the console shows an
  OU as "Update required"; until then new accounts cannot enroll in that OU.
