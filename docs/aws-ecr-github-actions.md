# AWS ECR and GitHub Actions CI/CD Setup

## 1. Project Objective

This project uses GitHub Actions to build a Docker image and push it to Amazon Elastic Container Registry (ECR).

GitHub Actions authenticates with AWS using OpenID Connect (OIDC), so long-lived AWS access keys are not stored in GitHub.

## 2. CI/CD Architecture

1. Developer pushes code to the `main` branch.
2. GitHub Actions checks out the repository.
3. Docker Buildx builds the application image.
4. GitHub Actions authenticates with AWS through OIDC.
5. The workflow logs in to Amazon ECR.
6. The Docker image is pushed to ECR with `latest` and commit SHA tags.

Pull requests to `main` run the Docker build but do not push an image to ECR.

## 3. Project Structure

```text
ai-document-assistant/
├── .github/
│   └── workflows/
│       └── ci.yml
├── aws/
│   ├── ecr-push-policy.json
│   └── github-ecr-trust-policy.json
└── docs/
    └── aws-ecr-github-actions.md
```

## 4. Prerequisites

- An AWS account.
- An ECR repository.
- An IAM OIDC identity provider for GitHub Actions.
- An IAM role with a GitHub OIDC trust policy.
- An IAM permissions policy allowing the required ECR operations.
- A GitHub repository with Actions enabled.

## 5. Amazon ECR Repository

Create an ECR repository for the application.

Example repository name:

```text
ai-document-assistant
```

The repository URI follows this format:

```text
ACCOUNT_ID.dkr.ecr.REGION.amazonaws.com/REPOSITORY_NAME
```

Replace the example values with your own AWS account ID, region, and repository name.

## 6. GitHub OIDC Identity Provider

GitHub Actions uses OIDC to request temporary AWS credentials.

Create an IAM identity provider with:

- Provider URL: `https://token.actions.githubusercontent.com`
- Audience: `sts.amazonaws.com`

If the provider already exists in your AWS account, do not create a duplicate.

## 7. IAM Role and Trust Policy

Create an IAM role that GitHub Actions can assume.

The trust policy is available in:

```text
aws/github-ecr-trust-policy.json
```

This is a reusable template. Replace the placeholders with your own values:

- `ACCOUNT_ID`: AWS account ID.
- `OWNER`: GitHub repository owner.
- `OWNER_ID`: GitHub owner ID.
- `REPOSITORY`: GitHub repository name.
- `REPOSITORY_ID`: GitHub repository ID.

The GitHub OIDC subject (`sub`) must match the actual claim issued for your repository and branch. Inspect the claim rather than blindly copying an example.

This project restricts role assumption to the `main` branch.

Example role name:

```text
GitHubActionsECRRole
```

## 8. ECR Permissions Policy

The reusable ECR permissions template is:

```text
aws/ecr-push-policy.json
```

Replace the placeholders in its repository ARN:

```text
arn:aws:ecr:REGION:ACCOUNT_ID:repository/REPOSITORY_NAME
```

The policy grants the ECR actions required to authenticate and push Docker images, including:

- `ecr:GetAuthorizationToken`
- `ecr:BatchCheckLayerAvailability`
- `ecr:BatchGetImage`
- `ecr:InitiateLayerUpload`
- `ecr:UploadLayerPart`
- `ecr:CompleteLayerUpload`
- `ecr:PutImage`

Attach this permissions policy to the IAM role assumed by GitHub Actions.

The trust policy controls who can assume the role. The permissions policy controls what the role can do.

## 9. GitHub Actions Workflow

The workflow is located at:

```text
.github/workflows/ci.yml
```

It is configured to run on:

- Pushes to `main`.
- Pull requests targeting `main`.

The workflow uses:

- `actions/checkout`
- `docker/setup-buildx-action`
- `aws-actions/configure-aws-credentials`
- `aws-actions/amazon-ecr-login`
- `docker/build-push-action`

For pushes to `main`, the workflow:

1. Configures AWS credentials using OIDC.
2. Logs in to Amazon ECR.
3. Builds the Docker image.
4. Pushes two image tags:
   - `latest`
   - The Git commit SHA.

For pull requests, the workflow builds the Docker image without pushing it to ECR.

### Important: Customize the workflow

Before using this workflow in another repository, update its AWS-specific values:

- IAM role ARN.
- AWS region.
- ECR repository URI.

Do not copy another account's identifiers into your own workflow.

## 10. CI/CD Verification

Verify the workflow in the GitHub repository:

1. Open the repository on GitHub.
2. Select the Actions tab.
3. Open the latest workflow run.
4. Confirm that the Docker build and ECR push steps succeeded.

Verify the image tags in the Amazon ECR console.

This project previously completed a successful build and push using the `latest` and commit SHA tags.

The workflow run after removal of the temporary OIDC diagnostic step still needs separate verification.

## 11. Troubleshooting

### OIDC role assumption fails

Check:

- The GitHub OIDC provider exists in AWS IAM.
- The provider audience is `sts.amazonaws.com`.
- The IAM trust policy matches the actual GitHub OIDC subject claim.
- The role ARN in the workflow is correct.

### ECR push fails with AccessDenied

Check:

- The ECR permissions policy is attached to the correct IAM role.
- The repository ARN matches the actual ECR repository.
- Required upload and image permissions are included.
- `ecr:BatchGetImage` is included where required by the build/push process.

## 12. Security Considerations

- Use GitHub OIDC instead of long-lived AWS access keys.
- Restrict the IAM trust policy to the intended repository and branch.
- Grant only the permissions required for ECR operations.
- Never commit AWS credentials, private keys, or secret values.
- Monitor AWS usage and costs.

## 13. Current Project Status

| Component | Status |
|---|---|
| ECR repository | Created |
| GitHub OIDC provider | Created |
| IAM trust policy | Configured |
| ECR permissions policy | Configured |
| GitHub Actions workflow | Configured |
| Docker image push | Previously successful |
| Verification after diagnostic cleanup | Pending |
| EC2 deployment | Not started |

## 14. Next Steps

- Verify the latest GitHub Actions run after the diagnostic cleanup.
- Test the pull request build path.
- Plan EC2 deployment separately, after reviewing AWS costs.