# ECS CI/CD with Terraform

A production-style practice project. A Node.js app is tested, scanned and
built by GitHub Actions, pushed to Amazon ECR, and deployed to ECS Fargate
behind an Application Load Balancer. All infrastructure is written in
Terraform, and Terraform owns deployment.

## Blue and green

The two services have fixed duties and never swap roles.

- Green receives new code first, for internal testing.
- Blue always carries public traffic on the known-good version.

Public traffic always goes to blue. Green is reached with the X-Test: green
header, or through the private green.internal.local host name. After green
is validated, the same image is promoted to blue. Traffic never shifts to
green; the version moves, the traffic path does not.

## Pipeline

One GitHub Actions workflow, one run, two manual approvals.

    push to main
      -> test            npm ci, npm test, npm audit
      -> build-and-push  docker build, Trivy scan, ECR push
      -> plan-green      Terraform plan for green, saved as an artifact
      -> approval        green-approval environment
      -> deploy-green    apply saved plan, wait for ECS stability, smoke test
      -> plan-blue       Terraform plan for blue, saved as an artifact
      -> approval        production environment
      -> deploy-blue     apply saved plan, wait for ECS stability, smoke test

- The image is tagged with the commit SHA and ECR tags are immutable, so
  the image tested on green is exactly the image promoted to blue.
- Trivy runs before the ECR push and fails the build on HIGH or CRITICAL
  findings.
- Deploy jobs record the image in infra/practice-stack/terraform.tfvars and
  commit it to main, so Git, Terraform state and AWS stay aligned. Changes
  under infra/ do not retrigger the pipeline.
- The plan that is reviewed before approval is the plan that is applied.

## AWS access

GitHub Actions assumes IAM roles through OIDC. There are no long-lived AWS
access keys in this repository or in GitHub secrets. Approval jobs use
GitHub Environments, so the IAM trust policy allows the branch subject and
both environment subjects.

## Image

- Node 26 on Alpine, multi-stage build.
- Production dependencies only, installed with npm ci from the lockfile.
- Runs as the non-root node user.
- npm and corepack are removed from the runtime image to reduce the
  attack surface.

## Infrastructure

Terraform in infra/practice-stack/ defines the ALB, listener and rules,
blue and green target groups, ECS cluster, task definitions and services,
security groups, IAM execution role, log group and a private Route 53 zone.

- Task security group allows port 3000 only from the ALB security group.
- Deployment keeps at least 100% healthy and allows 200%, so the new task
  is healthy before the old one is removed.
- State is stored in S3 with native locking.
- .github/workflows/terraform.yml runs plan, apply or destroy manually.

## Rollback

Images are never overwritten, so rollback is redeploying the previous image:
set blue_image in terraform.tfvars back to the previous URI, then run
Terraform plan and apply. The bad commit is then reverted so main matches
what is running. Automatic rollback on smoke-test failure is not implemented
yet.

## Status

Working end to end. The stack has been applied, the pipeline has deployed to
green and promoted the same image to blue, and the Node 26 image has passed
the same path. The stack is destroyed between practice sessions to avoid
hourly cost.
