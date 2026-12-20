#!/bin/bash
set -e
echo "=== Setting up Docker Swarm Manager ==="

# Настройка DNS
echo "nameserver 8.8.8.8" > /etc/resolv.conf
mkdir -p /etc/systemd/resolved.conf.d
cat > /etc/systemd/resolved.conf.d/dns.conf << EOF
[Resolve]
DNS=8.8.8.8 8.8.4.4
FallbackDNS=1.1.1.1
EOF
systemctl restart systemd-resolved || true

# Установка Docker CE
apt-get update
apt-get install -y apt-transport-https ca-certificates curl software-properties-common gnupg lsb-release

curl -fsSL https://download.docker.com/linux/ubuntu/gpg | gpg --dearmor -o /usr/share/keyrings/docker-archive-keyring.gpg
echo "deb [arch=$(dpkg --print-architecture) signed-by=/usr/share/keyrings/docker-archive-keyring.gpg] https://download.docker.com/linux/ubuntu $(lsb_release -cs) stable" | tee /etc/apt/sources.list.d/docker.list > /dev/null

apt-get update
apt-get install -y docker-ce docker-ce-cli containerd.io docker-compose-plugin

usermod -aG docker vagrant

# Настройка Docker daemon с поддержкой insecure registry
cat > /etc/docker/daemon.json << EOF
{
  "exec-opts": ["native.cgroupdriver=systemd"],
  "log-driver": "json-file",
  "log-opts": {
    "max-size": "100m"
  },
  "storage-driver": "overlay2",
  "dns": ["8.8.8.8", "8.8.4.4"],
  "insecure-registries": ["192.168.56.10:5000"]
}
EOF

systemctl restart docker
systemctl enable docker

# Инициализация Docker Swarm
docker swarm init --advertise-addr 192.168.56.10

# Сохраняем worker token и раздаём через HTTP (для worker нод)
WORKER_TOKEN=$(docker swarm join-token worker -q)
echo "$WORKER_TOKEN" > /opt/swarm-worker-token
echo "Worker token: $WORKER_TOKEN"

# Мини HTTP-сервер для раздачи токена worker'ам (порт 9999)
cd /opt && nohup python3 -m http.server 9999 --bind 192.168.56.10 > /dev/null 2>&1 &

# --- Локальный Docker Registry ---
#echo "=== Starting local Docker Registry ==="
#docker run -d --restart=always -p 5000:5000 --name registry registry:2

# Ждём пока registry поднимется
#for i in $(seq 1 30); do
#    if curl -sf http://192.168.56.10:5000/v2/ > /dev/null 2>&1; then
#        echo "Registry is ready"
#        break
#    fi
#    echo "Waiting for registry... ($i)"
#    sleep 2
#done

# --- Сборка и push образов ---
#REGISTRY="192.168.56.10:5000"
#echo "=== Building and pushing images to $REGISTRY ==="

# Database
#echo "Building database-service..."
#docker build -t $REGISTRY/database-service:latest /vagrant/services/database/
#docker push $REGISTRY/database-service:latest

# Java-сервисы
#for svc in session-service hotel-service booking-service payment-service loyalty-service report-service gateway-service; do
#    echo "Building $svc..."
#    docker build -t $REGISTRY/$svc:latest /vagrant/services/$svc/
#    docker push $REGISTRY/$svc:latest
#done

#echo "=== All images built and pushed ==="
#docker images | grep "$REGISTRY"

# --- Создание общей сети и деплой стеков ---
echo "=== Creating shared overlay network ==="
docker network create --driver overlay --attachable app-overlay-network

echo "=== Deploying application stack ==="
docker stack deploy -c /vagrant/docker-compose.yml hotel

echo "=== Deploying monitoring stack ==="
docker stack deploy -c /vagrant/monitoring-stack.yml monitoring

# Установка Node.js 20 и Newman для тестирования
# curl -fsSL https://deb.nodesource.com/setup_20.x | bash -
# apt-get install -y nodejsтn
# npm install -g newman

echo "=== Docker Swarm Manager setup completed ==="
echo "Manager IP: 192.168.56.10"
echo "Grafana:      http://192.168.56.10:3000  (admin/admin)"
echo "Prometheus:   http://192.168.56.10:9090"
echo "AlertManager: http://192.168.56.10:9093"
echo "Loki:         http://192.168.56.10:3100"
