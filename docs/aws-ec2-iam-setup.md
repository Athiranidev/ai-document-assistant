# AWS EC2 IAM Role and Instance Profile Setup

## 1. Overview

Configured a dedicated IAM role and instance profile for the AI Document Assistant EC2 instance.

The objective is to support automated deployment:

GitHub Actions → Amazon ECR → AWS Systems Manager → EC2

The EC2 instance uses an IAM role to authenticate with AWS services without storing long-term AWS credentials on the server.

## 2. AWS Resources

| Resource | Name / ID |
|---|---|
| AWS Region | ap-southeast-2 |
| AWS Account | 513051133769 |
| EC2 Instance | i-02f61a72f8e944d1a |
| EC2 Instance Type | m7i-flex.large |
| IAM Role | AIDocumentAssistantEC2Role |
| Instance Profile | AIDocumentAssistantEC2InstanceProfile |
| Instance Profile ID | AIPAXO5B3A5E5E6AKCE2O |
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

Verified that the trust policy allows EC2 to assume the role.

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

Verified using:

```bash
aws iam get-role-policy
```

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

Verified using:

```bash
aws iam list-attached-role-policies \
  --role-name AIDocumentAssistantEC2Role \
  --profile ai-doc-assistant
```

Purpose:
- Enable Systems Manager management.
- Support remote deployment using SSM Run Command.
- Avoid requiring GitHub Actions to connect directly through SSH.

Note: Successful SSM managed-instance connectivity still requires separate verification.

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

Verified profile details:

- Instance profile contains `AIDocumentAssistantEC2Role`.
- Role ARN: `arn:aws:iam::513051133769:role/AIDocumentAssistantEC2Role`
- Instance profile ID: `AIPAXO5B3A5E5E6AKCE2O`

## 7. Attach Instance Profile to EC2

Associated the instance profile with the existing EC2 instance:

```bash
aws ec2 associate-iam-instance-profile \
  --instance-id i-02f61a72f8e944d1a \
  --iam-instance-profile Name=AIDocumentAssistantEC2InstanceProfile \
  --profile ai-doc-assistant
```

Initial association ID:

`iip-assoc-0ea8585026bf93890`

The initial association remained in the `associating` state.

A subsequent association operation produced:

`iip-assoc-05b04a2dc06aca178`

### Final verification — December 10, 2026

The subsequent association successfully reached:

`associated`

The EC2 instance description also confirmed that the expected instance profile ARN was visible.

Instance profile ARN:

`arn:aws:iam::513051133769:instance-profile/AIDocumentAssistantEC2InstanceProfile`

The instance profile association is now successfully configured.

## 8. EC2 Status and Cost Considerations

Final verified configuration on December 10, 2026:

| Property | Value |
|---|---|
| Instance ID | i-02f61a72f8e944d1a |
| Instance state | stopped |
| Instance type | m7i-flex.large |
| Public IP | None |
| IAM profile | AIDocumentAssistantEC2InstanceProfile |
| Profile association | associated |
| Association ID | iip-assoc-05b04a2dc06aca178 |
| Security group | sg-03a82352c51f51242 |
| AWS Region | ap-southeast-2 |

The EC2 instance was intentionally stopped after configuration and verification.

Cost considerations:
- Keep EC2 stopped when not testing.
- Starting EC2 can incur compute charges.
- EBS volumes and other associated resources may continue to incur charges while the instance is stopped.
- Check AWS Billing before performing extended deployment tests.

## 9. Pending Tasks

- [x] Create dedicated EC2 IAM role.
- [x] Configure EC2 trust policy.
- [x] Create restricted ECR pull policy.
- [x] Attach AmazonSSMManagedInstanceCore.
- [x] Create EC2 instance profile.
- [x] Add IAM role to instance profile.
- [x] Associate instance profile with EC2.
- [x] Verify association reaches `associated`.
- [x] Verify instance profile ARN on EC2.
- [x] Confirm EC2 is stopped after configuration.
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

## 11. Next Phase

The EC2 IAM role and instance profile configuration is complete.

The next phase is to configure and test the deployment pipeline.

The intended deployment flow:

1. GitHub Actions builds the Docker image.
2. GitHub Actions authenticates with AWS using OIDC.
3. Docker image is pushed to Amazon ECR.
4. GitHub Actions triggers deployment through AWS Systems Manager.
5. EC2 authenticates with ECR using its attached IAM role.
6. EC2 pulls the latest image.
7. The application container is restarted.
8. Application health and persistent storage are verified.

EC2 should remain stopped until deployment testing is ready.

---

**Project:** AI Document Assistant  
**AWS Region:** ap-southeast-2 (Sydney)  
**Documentation:** EC2 IAM and Instance Profile Setup  
**Last Updated:** December 10, 2026