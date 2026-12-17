# AWS EC2 Docker Deployment – AI Document Assistant

**Project:** AI Document Assistant  
**Cloud Provider:** Amazon Web Services (AWS)  
**Region:** Asia Pacific (Sydney) – `ap-southeast-2`  
**Container Platform:** Docker  
**Application Framework:** FastAPI  
**Operating System:** Ubuntu (EC2)

## 1. Overview

This document describes the deployment of the AI Document Assistant application on an AWS EC2 Ubuntu server using Docker.

The objective was to install Docker, clone the GitHub repository, configure environment variables, build a Docker image, create persistent storage, and run the FastAPI application inside a Docker container.

## 2. Connect to EC2 Using SSH

Connected to the EC2 instance from a local Linux laptop using SSH key-based authentication.

Command:

```bash
ssh -i /path/to/private-key.pem ubuntu@EC2_PUBLIC_IP
```

Private key permissions:

```bash
chmod 400 /path/to/private-key.pem
```

**Learning:** SSH provides secure remote access to the Ubuntu EC2 server using public-key authentication.

## 3. Docker Installation and Verification

Installed Docker Engine on the Ubuntu EC2 instance.

Verified the installation:

```bash
docker --version
docker compose version
```

Tested Docker:

```bash
sudo docker run hello-world
```

Configured Docker access for the Ubuntu user:

```bash
sudo usermod -aG docker $USER
newgrp docker
```

Verified Docker without sudo:

```bash
docker run hello-world
```

## 4. Clone the GitHub Repository

Cloned the existing AI Document Assistant project from GitHub.

```bash
git clone https://github.com/Athiranidev/ai-document-assistant.git
```

Entered the project directory:

```bash
cd ai-document-assistant
```

Verified the project files:

```bash
ls -la
```

The repository contained the application source code and Docker configuration files.

## 5. Docker Configuration

Used the existing Dockerfile to define the application image.

Important Docker configuration files:

| File | Purpose |
|---|---|
| Dockerfile | Defines the application image |
| .dockerignore | Excludes unnecessary files from the build context |
| .gitignore | Prevents sensitive and unnecessary files from being committed |
| requirements-docker.txt | Contains Docker application dependencies |
| constraints-docker.txt | Defines dependency constraints |

The Dockerfile configures the application to run using Uvicorn.

Application startup command:

```bash
uvicorn app.main:app --host 0.0.0.0 --port 8000
```

The container listens on port 8000.

## 6. Environment Variables and API Configuration

Created an environment configuration file on EC2.

The configuration included:

```env
GEMINI_API_KEY=<YOUR_GEMINI_API_KEY>
GEMINI_MODEL=gemini-3.5-flash-lite
```

Secured the environment file:

```bash
chmod 600 .env
```

**Security practices:**

- Keep API keys inside environment variables.
- Never commit `.env` to GitHub.
- Never expose private SSH keys.
- Ensure `.env` is included in `.gitignore` and `.dockerignore`.

## 7. Build the Docker Image

Built the Docker image from the project directory.

```bash
docker build -t ai-document-assistant:latest .
```

Verified the image:

```bash
docker images
```

Image name:

`ai-document-assistant:latest`

**Learning:** A Docker image is a packaged application template used to create Docker containers.

Building the image locally or on EC2 does not automatically upload it to GitHub. Container images can be published separately to Docker Hub or Amazon ECR.

## 8. Docker Persistent Storage

Created a named Docker volume to preserve application data.

```bash
docker volume create ai-document-assistant-data
```

Verified:

```bash
docker volume ls
```

The volume was mounted at:

```text
/app/storage
```

**Learning:** Docker named volumes provide persistent storage outside the container's writable layer.

The application uses ChromaDB for persistent vector storage.

## 9. Run the Docker Container

Started the application container in detached mode.

```bash
docker run -d \
  --name ai-document-assistant \
  -p 127.0.0.1:8000:8000 \
  --env-file .env \
  -v ai-document-assistant-data:/app/storage \
  ai-document-assistant:latest
```

Verified the running container:

```bash
docker ps
```

Observed port mapping:

```text
127.0.0.1:8000 -> 8000/tcp
```

Container name:

`ai-document-assistant`

**Learning:** Detached mode (`-d`) allows the container to run in the background.

Port mapping connects the EC2 host's localhost port 8000 to the container's port 8000.

## 10. Application Startup Verification

Checked application logs:

```bash
docker logs --tail 40 ai-document-assistant
```

Successful startup messages included:

```text
Gemini client initialized.
ChromaDB persistent client initialized.
Embedding model loaded successfully.
Application startup complete.
Uvicorn running on http://0.0.0.0:8000
```

This confirmed successful initialization of the main application components.

A Hugging Face unauthenticated-request warning appeared during model loading but did not prevent startup.

## 11. Application Testing

The application exposed the following FastAPI endpoints:

| Endpoint | Purpose |
|---|---|
| `/` | Application welcome endpoint |
| `/health` | Application health check |
| `/docs` | Swagger API documentation |
| `/documents/upload` | Document upload |
| `/documents/search` | Document search |
| `/documents/ask` | AI-powered document question answering |

Verified the health endpoint:

```bash
curl http://localhost:8000/health
```

Response:

```json
{"status":"healthy"}
```

The root endpoint returned:

```json
{"message":"Welcome to AI Document Assistant","status":"running"}
```

Swagger UI was accessible through:

```text
http://localhost:8000/docs
```

## 12. SSH Port Forwarding

The application was bound to EC2 localhost rather than being directly exposed to the public internet.

Used SSH local port forwarding to access the application from the laptop.

Command:

```bash
ssh -i /path/to/private-key.pem \
  -L 8000:127.0.0.1:8000 \
  ubuntu@EC2_PUBLIC_IP
```

Accessed Swagger UI from the local browser:

```text
http://localhost:8000/docs
```

**Learning:** SSH tunnelling securely forwards traffic from a local port to a remote service.

## 13. Gemini API Troubleshooting

During testing of the `/documents/ask` endpoint, the request returned an HTTP 502 error associated with a Gemini API 503 response.

Error:

```text
503 UNAVAILABLE
This model is currently experiencing high demand.
```

Updated the Gemini model configuration in `.env`:

```env
GEMINI_MODEL=gemini-3.5-flash-lite
```

The Docker container was recreated to load the updated environment configuration.

However, the subsequent question-answering test remained loading and was not confirmed successful.

**Status:** Further investigation of Gemini API availability and request handling is required.

## 14. SSH Connectivity Troubleshooting

Later, SSH connectivity became unavailable.

Checked EC2 status checks in AWS Console:

- System status: Passed
- Instance status: Passed
- EBS status: Passed

Checked the laptop's public IPv4 address:

```bash
curl -4 https://api.ipify.org
```

Reviewed the EC2 security group's SSH inbound rule.

The SSH connection continued returning:

```text
ssh: connect to host EC2_PUBLIC_IP port 22:
Connection timed out
```

The problem was not confirmed to be caused by SSH authentication.

Further network and instance troubleshooting is required before reconnecting.

## 15. AWS Cost Management

Service cost breakdown:

| Service | Cost |
|---|---:|
| EC2-Other | $0.02 |
| EC2-Instances | $0.01 |
| VPC | $0.00 |
| S3 | $0.00 |
| Other listed services | $0.00 |

The account showed that current usage was covered by AWS Free Plan credits.

Stopped the EC2 instance from the AWS Management Console to avoid further compute charges.

**Important:** Stopping an EC2 instance does not stop EBS storage charges or charges from other billable resources.

## 16. Current Deployment Status

| Component | Status |
|---|---|
| EC2 infrastructure | Created |
| Ubuntu environment | Prepared |
| Docker installation | Completed |
| GitHub repository clone | Completed |
| Docker image build | Completed |
| Docker named volume | Created |
| Environment configuration | Completed |
| Container startup | Successful |
| Gemini initialization | Successful |
| ChromaDB initialization | Successful |
| Embedding model loading | Successful |
| Health endpoint | Verified |
| Root endpoint | Verified |
| Swagger UI | Accessible during initial deployment |
| Gemini question answering | Pending further testing |
| SSH connectivity | Currently unavailable |
| EC2 instance | Stopped |

## 17. Future Improvements

Planned improvements:

1. Restore SSH connectivity.
2. Verify the Gemini question-answering endpoint.
3. Configure Nginx as a reverse proxy.
4. Configure HTTPS using an SSL certificate.
5. Consider Amazon ECR for Docker image storage.
6. Configure GitHub Actions for CI/CD.
7. Configure application monitoring and logging.
8. Configure AWS billing and usage alerts.
9. Review EBS storage and other AWS resources to manage costs.
10. Complete application deployment and end-to-end testing.

## 18. Key DevOps Concepts Practiced

- AWS EC2 provisioning and administration
- Linux server management
- SSH key-based authentication
- Security groups and port management
- Docker Engine installation
- Docker image building
- Docker container lifecycle
- Docker port mapping
- Docker named volumes
- Environment variable management
- FastAPI deployment
- Application logging and troubleshooting
- SSH local port forwarding
- AWS billing and cost monitoring

---

**Project Milestone:**

Successfully built and started the AI Document Assistant Docker container on an AWS EC2 Ubuntu server. Verified application startup, health endpoint, and root endpoint. The instance was subsequently stopped to control AWS costs. Gemini question answering and final remote connectivity remain pending.


## 19. ECR-Based Deployment and Verification (11 December 2026)

This section records the successful deployment of the AI Document Assistant using an Amazon ECR image on the EC2 instance.

### 19.1 Deployment Details

| Component | Configuration |
|---|---|
| AWS Region | ap-southeast-2 (Sydney) |
| EC2 Instance | i-02f61a72f8e944d1a |
| Operating System | Ubuntu 24.04.5 LTS |
| Container Registry | Amazon ECR |
| ECR Repository | ai-document-assistant |
| Image Tag | v1 |
| Deployment Access | AWS Systems Manager Session Manager |
| Application Port | 8000 |
| Persistent Storage | ai-document-assistant-data |

ECR image:

`513051133769.dkr.ecr.ap-southeast-2.amazonaws.com/ai-document-assistant:v1`

Image digest:

`sha256:06fc6bfecfa1581cf711cc5bf4dc4e3cdfe0c99f151474758620154c7130489e`

### 19.2 Session Manager Access

Connected to the EC2 instance using AWS Systems Manager Session Manager instead of SSH.

The Session Manager Plugin was installed on the local Ubuntu laptop to establish the session.

### 19.3 Authenticate and Pull the ECR Image

Authenticated Docker to the ECR registry using the EC2 instance's IAM role:

```bash
aws ecr get-login-password --region ap-southeast-2 | sudo docker login --username AWS --password-stdin 513051133769.dkr.ecr.ap-southeast-2.amazonaws.com

```bash
aws ecr get-login-password --region ap-southeast-2 | sudo docker login --username AWS --password-stdin 513051133769.dkr.ecr.ap-southeast-2.amazonaws.com
```

Authentication succeeded.

Pulled the application image:

```bash
sudo docker pull 513051133769.dkr.ecr.ap-southeast-2.amazonaws.com/ai-document-assistant:v1
```

The image was downloaded successfully and its digest was verified.

### 19.4 Preserve the Existing Deployment

The previous application container was retained as a rollback copy.

Its environment configuration was saved to a root-only file:

`/root/ai-document-assistant.env`

The existing Docker named volume was preserved:

`ai-document-assistant-data`

The old container was stopped and renamed:

```bash
sudo docker stop ai-document-assistant
sudo docker rename ai-document-assistant ai-document-assistant-backup
```

### 19.5 Start the ECR-Based Container

Started the new container using the ECR image, existing environment configuration, and persistent Docker volume:

```bash
sudo docker run -d \
  --name ai-document-assistant \
  -p 127.0.0.1:8000:8000 \
  --env-file /root/ai-document-assistant.env \
  -v ai-document-assistant-data:/app/storage \
  513051133769.dkr.ecr.ap-southeast-2.amazonaws.com/ai-document-assistant:v1
```

The container started successfully. The application port is bound to localhost and is not directly exposed to the public internet.

### 19.6 Application Verification

Verified the running container:

```bash
sudo docker ps
```

Health endpoint:

```bash
curl -i http://127.0.0.1:8000/health
```

Result: HTTP 200 OK.

```json
{"status":"healthy","application":"AI Document Assistant"}
```

Root endpoint:

```bash
curl -i http://127.0.0.1:8000/
```

Result: HTTP 200 OK.

```json
{"message":"Welcome to AI Document Assistant","status":"running"}
```

Application logs confirmed successful initialization of Uvicorn, Gemini, ChromaDB, and the SentenceTransformer embedding model.

### 19.7 Verify Persistent ChromaDB Data

Checked the ChromaDB collections:

```bash
sudo docker exec ai-document-assistant python3 -c 'import chromadb; c=chromadb.PersistentClient(path="/app/storage"); print([(x.name, x.count()) for x in c.list_collections()])'
```

Five collections were found, each containing 54 chunks.

Total existing chunks: **270**.

### 19.8 Verify Document Search

Tested the document search endpoint:

```bash
curl -s -X POST http://127.0.0.1:8000/documents/search \
  -H "Content-Type: application/json" \
  -d '{"session_id":"df1799bddfd845e0af0a42b7083c27ca","query":"document content","top_k":3}'
```

Result: Three search results returned successfully, including source page information and distance values.

### 19.9 Verify Gemini Question Answering

Tested the RAG question-answering endpoint:

```bash
curl -s -X POST http://127.0.0.1:8000/documents/ask \
  -H "Content-Type: application/json" \
  -d '{"session_id":"df1799bddfd845e0af0a42b7083c27ca","question":"What information is available in this document?","top_k":3}'
```

Result:
- Gemini generated an answer.
- Three retrieved chunks were used as context.
- Source references and page information were returned.

This verified the end-to-end document retrieval and Gemini question-answering flow.

### 19.10 ECR Logout

Logged out after completing the deployment test:

```bash
sudo docker logout 513051133769.dkr.ecr.ap-southeast-2.amazonaws.com
```

### 19.11 Stop EC2 to Control Costs

After verification, exited the Session Manager session and stopped the EC2 instance from the laptop:

```bash
aws ec2 stop-instances \
  --instance-ids i-02f61a72f8e944d1a \
  --region ap-southeast-2 \
  --profile ai-document-assistant
```

Verified the instance state:

```bash
aws ec2 describe-instances \
  --instance-ids i-02f61a72f8e944d1a \
  --query 'Reservations[0].Instances[0].State.Name' \
  --region ap-southeast-2 \
  --profile ai-document-assistant
```

Result: `stopped`

EBS storage and other retained AWS resources may still incur charges while EC2 is stopped.

### 19.12 Updated Deployment Status

| Verification | Status |
|---|---|
| ECR authentication | Successful |
| ECR image pull | Successful |
| Existing environment configuration preserved | Successful |
| Existing Docker volume reused | Successful |
| New ECR container startup | Successful |
| Health endpoint | HTTP 200 |
| Root endpoint | HTTP 200 |
| Gemini initialization | Successful |
| ChromaDB initialization | Successful |
| Existing document data | Verified |
| Document search | Successful |
| Gemini RAG question answering | Successful |
| EC2 instance stopped after testing | Verified |

### 19.13 DevOps Concepts Practiced

- Amazon Elastic Container Registry (ECR)
- Docker image pull from a private registry
- IAM instance roles
- AWS Systems Manager Session Manager
- Secure environment variable handling
- Docker container backup and rollback
- Docker named-volume persistence
- Container deployment using a registry image
- Application health checks
- RAG endpoint testing
- AWS EC2 cost management

---

## 20. Automated Deployment through GitHub Actions and AWS Systems Manager (17 December 2026)

This section documents the successful automated deployment of the AI Document Assistant to AWS EC2 using GitHub Actions, Amazon ECR, and AWS Systems Manager.

Unlike the previous manual ECR deployment, this deployment was initiated through GitHub Actions without manually executing Docker deployment commands on the EC2 server.

### 20.1 Deployment Architecture

The automated deployment uses the following components:

| Component | Purpose |
|---|---|
| GitHub Actions | Automates the CI/CD workflow |
| GitHub OIDC | Provides temporary AWS credentials |
| Amazon ECR | Stores Docker images |
| AWS IAM | Controls deployment permissions |
| AWS Systems Manager | Executes deployment commands remotely |
| EC2 | Hosts the application |
| Docker | Runs the application container |

The deployment workflow is configured in:

`.github/workflows/ci.yml`

The deployment script is:

`scripts/deploy-ec2.sh`

### 20.2 Manual Deployment Trigger

The workflow supports manual execution using GitHub Actions `workflow_dispatch`.

Deployment was initiated through:

1. Opened the GitHub repository.
2. Navigated to the Actions tab.
3. Selected AI Document Assistant CI/CD.
4. Selected the `main` branch.
5. Clicked Run workflow.

Normal pushes to `main` build and push Docker images but do not trigger EC2 deployment.

### 20.3 EC2 Preparation

Before deployment, the EC2 instance was started.

| Component | Result |
|---|---|
| EC2 Instance ID | `i-02f61a72f8e944d1a` |
| AWS Region | `ap-southeast-2` |
| Instance State | Running |
| SSM Agent | `3.3.4793.0` |
| SSM Ping Status | Online |

### 20.4 Deployment Prerequisite Verification

Before triggering the deployment, AWS Systems Manager was used to verify the EC2 environment.

The following prerequisites were checked:

| Prerequisite | Result |
|---|---|
| Docker installed | Passed |
| AWS CLI installed | Passed |
| curl installed | Passed |
| Environment file available | Passed |
| Existing Docker volume available | Passed |
| Docker daemon running | Passed |
| SSM command execution | Successful |

The existing application configuration file was preserved:

`/root/ai-document-assistant.env`

The existing persistent Docker volume was:

`ai-document-assistant-data`

### 20.5 GitHub Actions Deployment Execution

Triggered the workflow manually from GitHub Actions.

Workflow run:

`AI Document Assistant CI/CD #15`

Deployment job:

`Deploy to EC2 through SSM`

Result: **Successful**

Execution time: Approximately 57 seconds.

GitHub Actions authenticated with AWS through OIDC and sent the deployment script to the EC2 instance using AWS Systems Manager.

The deployment script performed the following operations:

1. Checked deployment prerequisites.
2. Authenticated with Amazon ECR.
3. Pulled the Docker image using the commit SHA tag.
4. Preserved the previous application container as a backup.
5. Started the new application container.
6. Reused the existing environment configuration and persistent Docker volume.
7. Performed an application health check.

The automated deployment completed successfully.


### 20.6 Docker Container Verification

Verified the application container through AWS Systems Manager.

Container name: `ai-document-assistant`

Observed status: `Up 7 minutes`

Port mapping:

```text
127.0.0.1:8000 -> 8000/tcp
```

The application was running and accessible through the EC2 localhost interface.


### 20.7 Application Health Verification

Tested the health endpoint:

`GET /health`

Result: HTTP 200 OK.

```json
{"status":"healthy","application":"AI Document Assistant"}
```

Tested the root endpoint:

`GET /`

Result: HTTP 200 OK.

```json
{"message":"Welcome to AI Document Assistant","status":"running"}
```

Both endpoints responded successfully after automated deployment.


### 20.8 ChromaDB Persistent Storage Verification

Verified the existing ChromaDB collections inside the new application container.

Result:

- Five existing collections were found.
- Each collection contained 54 chunks.
- Total existing chunks: **270**.

This confirmed that the existing Docker named volume was reused successfully and previously stored document data remained available after automated deployment.


### 20.9 Document Search Verification

Tested the `POST /documents/search` endpoint through AWS Systems Manager.

Test query:

`document content`

Result:

- Three search results returned successfully.
- Source page numbers: 1, 11, and 26.
- Retrieved chunks contained document text and source information.

This confirmed that document retrieval continued working after automated deployment.



### 20.10 Gemini RAG Question Answering Verification

Tested the `POST /documents/ask` endpoint after automated deployment.

Question:

`What information is available in this document?`

Result:

- Gemini generated an answer successfully.
- Three retrieved chunks were used as context.
- Source references S1, S2, and S3 were returned.
- Source page numbers were 1, 11, and 26.

The generated answer included information from the retrieved document text and its chart or table content.

This verified the end-to-end Retrieval-Augmented Generation (RAG) functionality after automated deployment.

### 20.11 EC2 Shutdown and Cost Management

After completing application verification, the EC2 instance was stopped to control AWS costs.

EC2 Instance ID:

`i-02f61a72f8e944d1a`

Final instance state:

`stopped`

Stopping the EC2 instance prevents further instance compute charges while stopped. EBS storage and other retained AWS resources may continue to incur charges.

### 20.12 Updated Deployment Status

| Verification | Status |
|---|---|
| GitHub Actions manual trigger | Successful |
| GitHub OIDC authentication | Successful |
| Docker image build and ECR push | Successful |
| SSM deployment command | Successful |
| Deployment script execution | Successful |
| Existing application configuration | Preserved |
| Existing Docker volume | Reused |
| New application container startup | Successful |
| Health endpoint | HTTP 200 |
| Root endpoint | HTTP 200 |
| ChromaDB collections | 5 verified |
| Existing document chunks | 270 verified |
| Document search | Successful |
| Gemini RAG question answering | Successful |
| EC2 stopped after testing | Confirmed |

### 20.13 DevOps Concepts Practiced

- GitHub Actions CI/CD
- GitHub OpenID Connect authentication
- Amazon Elastic Container Registry (ECR)
- AWS IAM roles and permissions
- AWS Systems Manager SendCommand
- Automated Docker deployment
- Docker image versioning using Git commit SHA
- Container backup and recovery configuration
- Docker named-volume persistence
- Application health checks
- ChromaDB data persistence
- Document retrieval and RAG verification
- EC2 cost management

---

**Project Milestone:**

Successfully completed the first automated deployment of the AI Document Assistant to AWS EC2 using GitHub Actions, Amazon ECR, and AWS Systems Manager.

Verified application startup, health endpoints, existing ChromaDB data, document search, and Gemini RAG question answering.

The EC2 instance was stopped after successful verification to control AWS costs.
