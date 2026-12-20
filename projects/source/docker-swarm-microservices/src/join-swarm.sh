#!/bin/bash
set -e
echo "=== Joining Docker Swarm Cluster ==="

MANAGER_IP="192.168.56.10"
TOKEN_URL="http://${MANAGER_IP}:9999/swarm-worker-token"

# Получаем токен с manager через HTTP (макс. 120 секунд)
TIMEOUT=120
ELAPSED=0
WORKER_TOKEN=""

while [ -z "$WORKER_TOKEN" ]; do
    if [ $ELAPSED -ge $TIMEOUT ]; then
        echo "ERROR: Could not get worker token after ${TIMEOUT}s. Start manager01 first."
        exit 1
    fi
    echo "Fetching worker token from manager... (${ELAPSED}s)"
    WORKER_TOKEN=$(curl -sf "$TOKEN_URL" 2>/dev/null | tr -d '[:space:]') || true
    if [ -z "$WORKER_TOKEN" ]; then
        sleep 5
        ELAPSED=$((ELAPSED + 5))
    fi
done

echo "Got worker token: ${WORKER_TOKEN:0:10}..."

for i in $(seq 1 10); do
    echo "Attempt $i to join Swarm..."
    if docker swarm join --token "$WORKER_TOKEN" "$MANAGER_IP:2377"; then
        echo "Successfully joined Docker Swarm cluster"
        exit 0
    fi
    sleep 10
done

echo "ERROR: Failed to join Swarm after 10 attempts"
exit 1
