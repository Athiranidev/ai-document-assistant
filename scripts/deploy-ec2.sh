#!/bin/bash

set -euo pipefail

# Deployment configuration
AWS_REGION="ap-southeast-2"
AWS_ACCOUNT_ID="513051133769"
ECR_REPOSITORY="ai-document-assistant"

CONTAINER_NAME="ai-document-assistant"
BACKUP_CONTAINER="${CONTAINER_NAME}-backup-$(date +%Y%m%d%H%M%S)"

ENV_FILE="/root/ai-document-assistant.env"
VOLUME_NAME="ai-document-assistant-data"

APP_PORT="8000"
IMAGE_TAG="${1:?Usage: deploy-ec2.sh <image-tag>}"

ECR_REGISTRY="${AWS_ACCOUNT_ID}.dkr.ecr.${AWS_REGION}.amazonaws.com"
IMAGE_URI="${ECR_REGISTRY}/${ECR_REPOSITORY}:${IMAGE_TAG}"

echo "Starting deployment..."
echo "Image: ${IMAGE_URI}"


echo "Checking deployment prerequisites..."

# Check required tools
command -v docker >/dev/null 2>&1 || {
    echo "ERROR: Docker is not installed."
    exit 1
}

command -v aws >/dev/null 2>&1 || {
    echo "ERROR: AWS CLI is not installed."
    exit 1
}

command -v curl >/dev/null 2>&1 || {
    echo "ERROR: curl is not installed."
    exit 1
}

# Check environment configuration
if [[ ! -f "$ENV_FILE" ]]; then
    echo "ERROR: Environment file not found: $ENV_FILE"
    exit 1
fi

# Verify existing persistent volume
if ! docker volume inspect "$VOLUME_NAME" >/dev/null 2>&1; then
    echo "ERROR: Persistent Docker volume not found: $VOLUME_NAME"
    exit 1
fi

# Verify Docker is running
docker info >/dev/null 2>&1 || {
    echo "ERROR: Docker daemon is not running."
    exit 1
}

echo "All deployment prerequisites passed."

echo "Authenticating with Amazon ECR..."

aws ecr get-login-password --region "$AWS_REGION" \
    | docker login \
        --username AWS \
        --password-stdin "$ECR_REGISTRY"

echo "Pulling Docker image..."

docker pull "$IMAGE_URI"

echo "Docker image pulled successfully."

echo "Preparing existing application container..."

if docker container inspect "$CONTAINER_NAME" >/dev/null 2>&1; then

    if [[ "$(docker inspect -f '{{.State.Running}}' "$CONTAINER_NAME")" == "true" ]]; then
        echo "Stopping existing application container..."
        docker stop "$CONTAINER_NAME"
    fi

    echo "Creating backup: $BACKUP_CONTAINER"
    docker rename "$CONTAINER_NAME" "$BACKUP_CONTAINER"

else
    echo "No existing application container found."
fi

echo "Existing container preservation completed."

NEW_CONTAINER_STARTED=false

# Rollback function
rollback_deployment() {
    echo "Starting rollback..."

    if [[ "$NEW_CONTAINER_STARTED" == "true" ]]; then
        if docker container inspect "$CONTAINER_NAME" >/dev/null 2>&1; then
            docker rm -f "$CONTAINER_NAME" || true
        fi
    fi

    if docker container inspect "$BACKUP_CONTAINER" >/dev/null 2>&1; then
        docker rename "$BACKUP_CONTAINER" "$CONTAINER_NAME"
        docker start "$CONTAINER_NAME"
        echo "Previous application container restored."
    else
        echo "WARNING: No previous container backup available."
    fi
}

echo "Starting new application container..."

if ! docker run -d \
    --name "$CONTAINER_NAME" \
    -p "127.0.0.1:${APP_PORT}:${APP_PORT}" \
    --env-file "$ENV_FILE" \
    -v "${VOLUME_NAME}:/app/storage" \
    "$IMAGE_URI"; then

    echo "ERROR: New container failed to start."
    rollback_deployment
    exit 1
fi

NEW_CONTAINER_STARTED=true

echo "New application container started."

echo "Checking application health..."

HEALTHY=false

for attempt in {1..30}; do
    if curl -fsS "http://127.0.0.1:${APP_PORT}/health"; then
        echo
        echo "Application health check passed."
        HEALTHY=true
        break
    fi

    echo "Health check attempt ${attempt}/30 failed. Retrying..."
    sleep 5
done

if [[ "$HEALTHY" == "false" ]]; then
    echo "ERROR: Application health check failed."
    rollback_deployment
    exit 1
fi

echo "Deployment completed successfully."