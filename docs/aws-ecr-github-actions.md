# AWS ECR and GitHub Actions CI/CD

**Project:** AI Document Assistant
**Cloud Provider:** Amazon Web Services (AWS)
**Region:** `ap-southeast-2` (Sydney)
**Container Registry:** Amazon ECR
**CI/CD Platform:** GitHub Actions
**Deployment Method:** AWS Systems Manager (SSM)

## 1. Project Objective

The objective is to automate Docker image building, publishing, and application deployment using GitHub Actions.

GitHub Actions authenticates with AWS using OpenID Connect (OIDC), avoiding the need to store long-term AWS access keys in GitHub Secrets.

The workflow supports automatic Docker image publishing and manually triggered EC2 deployment.

## 2. CI/CD Architecture

The project uses the following workflow:

1. A developer pushes code to the `main` branch.
2. GitHub Actions checks out the repository.
3. Docker Buildx builds the application image.
4. GitHub Actions authenticates with AWS using OIDC.
5. The workflow logs in to Amazon ECR.
6. The Docker image is pushed to ECR with `latest` and commit SHA tags.
7. EC2 deployment is performed separately through a manual GitHub Actions workflow trigger.

Pull requests build the Docker image without publishing it to ECR.

## 3. AWS and GitHub Configuration

| Component | Configuration |
|---|---|
| AWS Account ID | `513051133769` |
| AWS Region | `ap-southeast-2` |
| ECR Repository | `ai-document-assistant` |
| GitHub Repository | `Athiranidev/ai-document-assistant` |
| GitHub Branch | `main` |
| IAM Role | `GitHubActionsECRRole` |
| EC2 Instance | `i-02f61a72f8e944d1a` |

**ECR Repository URI:**

```text
513051133769.dkr.ecr.ap-southeast-2.amazonaws.com/ai-document-assistant
```

## 4. GitHub OIDC Authentication

GitHub Actions uses OpenID Connect to obtain temporary AWS credentials.

The IAM identity provider is:

```text
https://token.actions.githubusercontent.com
```

The audience is:

```text
sts.amazonaws.com
```

An IAM role named `GitHubActionsECRRole` was created.

Its trust policy restricts access to the intended GitHub repository and the `main` branch.

This allows GitHub Actions to assume the AWS role without storing permanent AWS credentials in GitHub.

## 5. IAM Permissions

The GitHub Actions IAM role has permissions for two main operations.

**ECR permissions**

These allow GitHub Actions to authenticate and push Docker images to the ECR repository.

The reusable policy template is:

```text
aws/ecr-push-policy.json
```

**EC2 deployment permissions**

These allow GitHub Actions to send deployment commands to the EC2 instance through AWS Systems Manager.

The policy file is:

```text
aws/ec2-ssm-deployment-policy.json
```

The deployment permissions include:

- `ssm:SendCommand`
- `ssm:GetCommandInvocation`

The deployment command is restricted to the intended EC2 instance and the AWS-managed `AWS-RunShellScript` document.

## 6. GitHub Actions Workflow

The workflow file is located at:

```text
.github/workflows/ci.yml
```

It supports three triggers:

- Push to `main`.
- Pull request targeting `main`.
- Manual execution using `workflow_dispatch`.

### Workflow behaviour

| Trigger | Docker Build | Push to ECR | EC2 Deployment |
|---|---|---|---|
| Push to `main` | Yes | Yes | No |
| Pull request | Yes | No | No |
| Manual run on `main` | Yes | Yes | Yes |

This separation prevents normal code pushes from automatically attempting to deploy to EC2.

The EC2 deployment job contains the condition:

```yaml
if: github.event_name == 'workflow_dispatch' && github.ref == 'refs/heads/main'
```

Therefore, deployment only runs when the workflow is manually triggered on the `main` branch.

## 7. Automated EC2 Deployment

The deployment script is located at:

```text
scripts/deploy-ec2.sh
```

GitHub Actions sends this script to EC2 through AWS Systems Manager.

The deployment process performs the following operations:

1. Checks deployment prerequisites such as Docker, AWS CLI, curl, and the environment file.
2. Verifies that the existing persistent Docker volume is available.
3. Authenticates with Amazon ECR.
4. Pulls the Docker image using the Git commit SHA tag.
5. Stops and renames the existing application container as a backup.
6. Starts the new application container using the existing environment file and persistent volume.
7. Checks the application health endpoint.
8. Attempts to restore the previous container if the new container fails to start or pass its health check.

The deployment uses the existing Docker volume:

```text
ai-document-assistant-data
```

The application port remains bound to EC2 localhost:

```text
127.0.0.1:8000
```

The deployment script has passed shell syntax validation. Its automated execution on EC2 through GitHub Actions still needs to be tested.

**Rollback note:** The script can restore the previous container, but it does not reverse changes made to the shared ChromaDB volume.

## 8. Manual Deployment Procedure

The EC2 deployment is intentionally manual to avoid unnecessary instance runtime charges.

When ready to deploy:

1. Start the EC2 instance.
2. Verify that the instance is running.
3. Confirm that the instance is Online in AWS Systems Manager.
4. Open the GitHub repository.
5. Navigate to **Actions**.
6. Select **AI Document Assistant CI/CD**.
7. Click **Run workflow**.
8. Select the `main` branch.
9. Click **Run workflow** to start the deployment.

GitHub Actions will build and push the image, then execute the deployment job through SSM.

The deployment must not be triggered while the EC2 instance is stopped or unavailable through SSM.

## 9. CI/CD Verification

The GitHub Actions workflow was tested on 16 December 2026.

The successful run was associated with commit:

```text
7db22d4
```

Observed results:

| Job | Result |
|---|---|
| Build and Push Docker Image | Successful |
| Docker image build | Successful |
| ECR image push | Successful |
| Deploy to EC2 through SSM | Skipped |

The deployment job was skipped because the workflow was triggered by a normal push to `main`.

This was the expected behaviour after introducing the manual deployment condition.

It does not indicate a deployment failure.

## 10. Current Project Status

| Component | Status |
|---|---|
| Amazon ECR repository | Completed |
| GitHub OIDC provider | Completed |
| IAM trust policy | Configured |
| ECR permissions | Configured |
| EC2 deployment permissions | Configured |
| GitHub Actions workflow | Configured |
| Automatic Docker build | Successful |
| Automatic ECR image push | Successful |
| Pull request build path | Configured; testing pending |
| Manual deployment trigger | Configured |
| Deployment script syntax validation | Successful |
| Automated EC2 deployment test | Pending |
| EC2 instance | Stopped |

## 11. Security and Cost Management

- Use GitHub OIDC instead of long-term AWS access keys.
- Restrict IAM permissions to the required AWS resources.
- Keep application API keys in the EC2 environment file.
- Never commit `.env` files or credentials to GitHub.
- Keep the application bound to localhost unless secure external access is configured.
- Check AWS billing and resource usage regularly.
- Stop the EC2 instance after deployment testing.

Stopping EC2 prevents further instance compute charges while stopped, but EBS storage and other retained resources may still incur charges.

## 12. Next Steps

1. Start the EC2 instance when ready for deployment testing.
2. Verify that Systems Manager reports the instance as Online.
3. Trigger the workflow manually from GitHub Actions.
4. Verify the automated deployment through SSM.
5. Test the application health endpoint and other application functionality.
6. Confirm that existing ChromaDB data is preserved.
7. Stop EC2 after testing.
8. Update the deployment documentation with the final results.

---

**Project Milestone:**

Successfully configured GitHub Actions to build and push Docker images automatically to Amazon ECR using OIDC authentication.

The manual EC2 deployment workflow through AWS Systems Manager is configured. Automated EC2 deployment testing remains pending.

The EC2 instance is currently stopped to control AWS costs.