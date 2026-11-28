#!/usr/bin/env bash

set -euo pipefail

IMAGE="ghcr.io/dakka1/cicd_lab:latest"
CONTAINER="calculator-api"
HEALTH_URL="http://127.0.0.1:8000/health"
LOCK_DIR="${TMPDIR:-/tmp}/cicd-lab-deploy-$(id -u).lock"

if ! mkdir "$LOCK_DIR" 2>/dev/null; then
    echo "Deployment already running or lock unavailable."
    exit 1
fi

trap 'rmdir "$LOCK_DIR"' EXIT

wait_for_health() {
    local attempt

    for ((attempt=1; attempt<=30; attempt++)); do
        if curl --fail --silent --max-time 2 "$HEALTH_URL" >/dev/null; then
            return 0
        fi

        sleep 1
    done

    return 1
}

start_container() {
    docker run -d \
        --platform linux/amd64 \
        --name "$CONTAINER" \
        --restart unless-stopped \
        -p 127.0.0.1:8000:8000 "$1"
}

docker info >/dev/null

OLD_IMAGE=$(docker container inspect \
    --format '{{.Image}}' "$CONTAINER" 2>/dev/null || true)

echo "Checking registry..."

docker pull --platform linux/amd64 "$IMAGE"

NEW_IMAGE=$(docker image inspect \
    --format '{{.Id}}' "$IMAGE")

if [[ "$OLD_IMAGE" == "$NEW_IMAGE" ]] && wait_for_health; then
    echo "Already running the latest healthy version."
    exit 0
fi

if [[ -n "$OLD_IMAGE" ]]; then
    docker rm -f "$CONTAINER"
fi

echo "Deploying $NEW_IMAGE"

if start_container "$NEW_IMAGE" && wait_for_health; then
    echo "Deployment successful."
    exit 0
fi

echo "Deployment failed."

docker logs "$CONTAINER" || true

if docker container inspect "$CONTAINER" >/dev/null 2>&1; then
    docker rm -f "$CONTAINER"
fi

if [[ -n "$OLD_IMAGE" ]]; then
    echo "Restoring $OLD_IMAGE"

    if start_container "$OLD_IMAGE" && wait_for_health; then
        echo "Rollback successful."
    else
        echo "Rollback failed. Manual intervention required."
    fi
else
    echo "No previous image available."
fi

exit 1
