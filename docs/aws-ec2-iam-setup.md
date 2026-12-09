
# AWS EC2 IAM Role and Instance Profile Setup

## 1. Overview

Configured a dedicated IAM role for the AI Document Assistant EC2 instance to securely access Amazon ECR and AWS Systems Manager (SSM).

The objective is to support automated deployment:

GitHub Actions → Amazon ECR → EC2

## 2. AWS Resources

| Resource | Name / ID |
|---|---|
| AWS Region | ap-southeast-2 |
| EC2 Instance | i-02f61a72f8e944d1a |
| EC2 Instance Type | m7i-flex.large |
| IAM Role | AIDocumentAssistantEC2Role |
| Instance Profile | AIDocumentAssistantEC2InstanceProfile |
| ECR Repository | ai-document-assistant |
| Security Group | sg-03a82352c51f51242 |

## 3. IAM Trust Policy

Created a trust policy allowing the EC2 service to assume the IAM role.

File: `/tmp/ai-document-assistant-ec2-trust-policy.json`

Principal:
- Service: ec2.amazonaws.com
- Action: sts:AssumeRole

Validated the JSON using:

```bash
python3 -m json.tool /tmp/ai-document-assistant-ec2-trust-policy.json
```

Created the IAM role:

```bash
aws iam create-role \
  --role-name AIDocumentAssistantEC2Role \
  --assume-role-policy-document file:///tmp/ai-document-assistant-ec2-trust-policy.json \
  --description "Dedicated EC2 role for AI Document Assistant ECR pull and SSM access" \
  --profile ai-doc-assistant
```

## 4. ECR Pull Permissions

Created a restricted inline policy named:

`AIDocumentAssistantECRPullPolicy`

Allowed actions:

- ecr:GetAuthorizationToken
- ecr:BatchCheckLayerAvailability
- ecr:BatchGetImage
- ecr:GetDownloadUrlForLayer

Repository-specific permissions are restricted to:

`arn:aws:ecr:ap-southeast-2:513051133769:repository/ai-document-assistant`

The policy does not grant image push or repository deletion permissions.

Attached the policy using:

```bash
aws iam put-role-policy \
  --role-name AIDocumentAssistantEC2Role \
  --policy-name AIDocumentAssistantECRPullPolicy \
  --policy-document file:///tmp/ai-document-assistant-ecr-pull-policy.json \
  --profile ai-doc-assistant
```

Verified using `aws iam get-role-policy`.

## 5. Systems Manager Permissions

Attached the AWS-managed policy:

`AmazonSSMManagedInstanceCore`

Command:

```bash
aws iam attach-role-policy \
  --role-name AIDocumentAssistantEC2Role \
  --policy-arn arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore \
  --profile ai-doc-assistant
```

Verified using `aws iam list-attached-role-policies`.

Purpose:
- Enable Systems Manager management.
- Support remote deployment using SSM Run Command.
- Avoid requiring GitHub Actions to connect directly through SSH.

## 6. EC2 Instance Profile

Created the instance profile:

`AIDocumentAssistantEC2InstanceProfile`

Added the IAM role:

```bash
aws iam add-role-to-instance-profile \
  --instance-profile-name AIDocumentAssistantEC2InstanceProfile \
  --role-name AIDocumentAssistantEC2Role \
  --profile ai-doc-assistant
```

Verified using:

```bash
aws iam get-instance-profile \
  --instance-profile-name AIDocumentAssistantEC2InstanceProfile \
  --profile ai-doc-assistant
```

The profile contains the expected IAM role.

## 7. Attach Instance Profile to EC2

Associated the instance profile with the existing EC2 instance:

```bash
aws ec2 associate-iam-instance-profile \
  --instance-id i-02f61a72f8e944d1a \
  --iam-instance-profile Name=AIDocumentAssistantEC2InstanceProfile \
  --profile ai-doc-assistant
```

Association ID:

`iip-assoc-0ea8585026bf93890`

Initial association state:

`associating`

A subsequent EC2 instance description confirmed that the instance profile ARN was visible in the instance configuration.

However, the association API continued returning `associating`.

**Pending:** Confirm that the association reaches `associated` before proceeding with deployment testing.

## 8. EC2 Status and Cost Considerations

Last inspected configuration:

| Property | Value |
|---|---|
| Instance state | stopped |
| Instance type | m7i-flex.large |
| Public IP | None |
| IAM profile | AIDocumentAssistantEC2InstanceProfile |
| Security group | sg-03a82352c51f51242 |

The instance was intentionally kept stopped to avoid compute charges.

Starting the instance for deployment testing requires a separate decision because EC2 compute and associated resources may incur charges.

## 9. Pending Tasks

- [ ] Verify IAM instance profile association reaches `associated`.
- [ ] Start EC2 only when ready for deployment testing.
- [ ] Verify SSM managed-instance connectivity.
- [ ] Verify EC2 can authenticate with Amazon ECR.
- [ ] Pull the latest Docker image from ECR.
- [ ] Configure automated deployment through GitHub Actions and SSM.
- [ ] Test application health and persistent storage.
- [ ] Stop EC2 after testing.

## 10. Deployment Architecture

GitHub Repository  
↓  
GitHub Actions  
↓  
AWS IAM OIDC Authentication  
↓  
Amazon ECR (Docker Image)  
↓  
AWS Systems Manager  
↓  
EC2 Instance  
↓  
AI Document Assistant Container

---

**Project:** AI Document Assistant  
**AWS Region:** ap-southeast-2 (Sydney)  
**Documentation:** EC2 IAM and Instance Profile Setup
