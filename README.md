# ECS CI/CD with Terraform

A production-style practice project: a Node.js app built by GitHub Actions,
pushed to Amazon ECR, and run on ECS Fargate behind an Application Load
Balancer with blue/green deployments. Infrastructure is written in Terraform.

## How it works

- Push to `main` triggers GitHub Actions (`.github/workflows/ci.yml`).
- The workflow assumes an AWS IAM role via OIDC. No long-lived AWS keys.
- The Docker image is tagged with the commit SHA and pushed to ECR
  (immutable tags).
- Terraform code in `infra/practice-stack/` defines the ALB, blue/green
  target groups, listener rules, ECS cluster, task definitions and services.
- Blue serves public traffic. Green is tested first via the
  `X-Test: green` header and the private `green.internal.local` host name,
  then traffic shifts by listener weights.

## Terraform

State is stored in S3 with native locking. The workflow
`.github/workflows/terraform.yml` runs plan, apply or destroy manually.

## Status

Terraform stack is written and pushed. Deployment is pending.
