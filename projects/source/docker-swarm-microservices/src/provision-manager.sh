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

cat > /etc/docker/daemon.json << EOF
{
  "exec-opts": ["native.cgroupdriver=systemd"],
  "log-driver": "json-file",
  "log-opts": {
    "max-size": "100m"
  },
  "storage-driver": "overlay2",
  "dns": ["8.8.8.8", "8.8.4.4"]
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

# Собираем образ database-service (содержит init.sql)
docker build -t alvl92/src_database-service:latest /vagrant/services/database/

# Деплой основного стека
docker stack deploy -c /vagrant/docker-compose.yml hotel

# Деплой Portainer
docker stack deploy -c /vagrant/portainer-stack.yml portainer

# Установка Node.js 20 и Newman для тестирования
curl -fsSL https://deb.nodesource.com/setup_20.x | bash -
apt-get install -y nodejs
npm install -g newman

echo "=== Docker Swarm Manager setup completed ==="
echo "Manager IP: 192.168.56.10"
