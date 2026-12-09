# Negative-caching TTL for the lintwiselabs.com zone (2026-12-09).
#
# Why this lives here: the mempalace DNS records are deleted on every
# teardown (they alias the ALB, which is destroyed). While the stack is
# down, any lookup of mempalace.lintwiselabs.com gets NXDOMAIN, and
# resolvers cache that answer for min(SOA TTL, SOA minimum). With the
# Route53 defaults (TTL 900, minimum 86400) that is 15 minutes. The wake
# script checks health once before it triggers "up", so the client cached
# NXDOMAIN and could not see the new record for minutes after the stack
# was healthy. On the 2026-12-09 wake the workflow finished at 15:03:21,
# but the first request from the client reached the ALB at 15:04:32.
#
# Setting the SOA minimum (last field) to 60 caps negative caching at 60s.
# Everything else in the record is the Route53 default and unchanged. The
# zone lives in the management account, hence the aws.dns provider.
#
# This is not in the toggle workflow's target lists, so up/down never
# touch it. Route53 cannot delete a zone's SOA record, so prevent_destroy
# makes a full-stack destroy fail loudly here instead of erroring halfway;
# drop it from state (terraform state rm) if the stack is ever retired.

resource "aws_route53_record" "lintwiselabs_soa" {
  provider        = aws.dns
  zone_id         = data.aws_route53_zone.lintwiselabs.zone_id
  name            = "lintwiselabs.com"
  type            = "SOA"
  ttl             = 900
  allow_overwrite = true
  records         = ["ns-1517.awsdns-61.org. awsdns-hostmaster.amazon.com. 1 7200 900 1209600 60"]

  lifecycle {
    prevent_destroy = true
  }
}
