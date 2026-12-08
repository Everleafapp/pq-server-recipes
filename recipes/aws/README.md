# AWS: Application Load Balancer, Network Load Balancer, CloudFront

**Documented, not run here.** These are managed services; there is nothing to run locally. Check your own endpoint
with pq-site-check after the change.

## Application Load Balancer / Network Load Balancer

Hybrid key exchange is **opt-in**: pick a security policy with `PQ` in its name on each HTTPS (ALB) or TLS (NLB)
listener. AWS recommends `ELBSecurityPolicy-TLS13-1-2-Res-PQ-2025-09` (or the `-FIPS-PQ-` variant). The PQ policies
accept X25519MLKEM768, SecP256r1MLKEM768 and SecP384r1MLKEM1024, plus classical groups; the FIPS variants leave out
X25519. Hybrid key exchange is TLS 1.3 only: a TLS 1.2 client still gets a classical group.

```sh
aws elbv2 modify-listener \
  --listener-arn arn:aws:elasticloadbalancing:REGION:ACCOUNT:listener/app/NAME/ID/ID \
  --ssl-policy ELBSecurityPolicy-TLS13-1-2-Res-PQ-2025-09
```

```yaml
# CloudFormation
Listener:
  Type: AWS::ElasticLoadBalancingV2::Listener
  Properties:
    Protocol: HTTPS
    SslPolicy: ELBSecurityPolicy-TLS13-1-2-Res-PQ-2025-09
    # ...
```

**Watch out:** per the AWS docs (checked 2026-12-08), the console's default for a new HTTPS listener is
`ELBSecurityPolicy-TLS13-1-2-Res-PQ-2025-09`, but the CLI, CloudFormation and CDK default is still
`ELBSecurityPolicy-2016-08`, which has no hybrid. Infrastructure-as-code users must set the policy explicitly.

The connection from the load balancer to your targets is a separate TLS session; the docs list backend PQ policies
too. Your own servers behind it need one of the other recipes in this repository.

## CloudFront

Hybrid key exchange between viewers and CloudFront is **on by default** in every viewer security policy (AWS
announcement of 2025-09-05); the CloudFront docs list X25519MLKEM768 and SecP256r1MLKEM768, TLS 1.3 only. The
CloudFront-to-origin connection is separate: your origin needs one of the other recipes.

## Sources (checked 2026-12-08)

- ALB security policies (PQ policy names, groups, defaults per tool):
  https://docs.aws.amazon.com/elasticloadbalancing/latest/application/describe-ssl-policies.html
- NLB security policies: https://docs.aws.amazon.com/elasticloadbalancing/latest/network/describe-ssl-policies.html
- "AWS Application and Network Load Balancers now support post-quantum key exchange for TLS" (2025-11-21, opt-in):
  https://aws.amazon.com/about-aws/whats-new/2025/11/network-load-balancers-post-quantum-key-exchange-tls
- "Amazon CloudFront launches TLS security policy with post-quantum support" (2025-09-05):
  https://aws.amazon.com/about-aws/whats-new/2025/09/amazon-cloudfront-TLS-policy-post-quantum-support
- CloudFront viewer protocols and ciphers:
  https://docs.aws.amazon.com/AmazonCloudFront/latest/DeveloperGuide/secure-connections-supported-viewer-protocols-ciphers.html
