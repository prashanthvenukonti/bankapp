#!/bin/bash
# Installs Jenkins and every tool the NovaBank pipeline needs, on Ubuntu 24.04.
# Run as the ubuntu user (it uses sudo where needed):
#   chmod +x install-jenkins.sh
#   ./install-jenkins.sh
# Safe to run again: steps already done are skipped or simply repeated.

set -euo pipefail
export DEBIAN_FRONTEND=noninteractive
LOG="$HOME/jenkins-install.log"
exec > >(tee -a "$LOG") 2>&1

if [ "$(id -u)" -eq 0 ]; then
  echo "Run this as the ubuntu user, not root (it calls sudo itself)."; exit 1
fi
# Check sudo works without a password (normal for the ubuntu user on EC2)
if ! sudo -n true 2>/dev/null; then
  echo "sudo needs a password for $USER. On EC2 the ubuntu user normally has passwordless sudo."
  echo "Check with: sudo -n true && echo OK"; exit 1
fi

step() { echo; echo "==> $*"; }

step "Swap (2 GB) so Maven + Docker builds don't run out of memory"
if ! swapon --show | grep -q /swapfile; then
  sudo fallocate -l 2G /swapfile
  sudo chmod 600 /swapfile
  sudo mkswap /swapfile
  sudo swapon /swapfile
  grep -q '^/swapfile' /etc/fstab || echo '/swapfile none swap sw 0 0' | sudo tee -a /etc/fstab
else
  echo "already on"
fi

step "Base packages and Java 21"
sudo apt-get update -qq
sudo apt-get install -y -qq fontconfig openjdk-21-jdk-headless unzip curl git wget gnupg ca-certificates postgresql-client

step "Jenkins, Trivy and Node.js 24 repositories"
curl -fsSL https://pkg.jenkins.io/debian-stable/jenkins.io-2026.key | sudo tee /usr/share/keyrings/jenkins-keyring.asc > /dev/null
echo "deb [signed-by=/usr/share/keyrings/jenkins-keyring.asc] https://pkg.jenkins.io/debian-stable binary/" | \
  sudo tee /etc/apt/sources.list.d/jenkins.list > /dev/null

wget -qO - https://aquasecurity.github.io/trivy-repo/deb/public.key | gpg --dearmor | sudo tee /usr/share/keyrings/trivy.gpg > /dev/null
echo "deb [signed-by=/usr/share/keyrings/trivy.gpg] https://aquasecurity.github.io/trivy-repo/deb generic main" | \
  sudo tee /etc/apt/sources.list.d/trivy.list > /dev/null

curl -fsSL https://deb.nodesource.com/setup_24.x | sudo -E bash -

step "Jenkins, Docker, Node.js, Trivy"
sudo apt-get update -qq
sudo apt-get install -y -qq jenkins docker.io docker-buildx nodejs trivy

sudo usermod -aG docker jenkins
sudo usermod -aG docker "$USER"
sudo systemctl enable --now docker

step "AWS CLI v2"
TMP=$(mktemp -d)
cd "$TMP"
curl -s https://awscli.amazonaws.com/awscli-exe-linux-x86_64.zip -o awscliv2.zip
unzip -q awscliv2.zip
sudo ./aws/install --update

step "kubectl"
curl -sLO "https://dl.k8s.io/release/$(curl -Ls https://dl.k8s.io/release/stable.txt)/bin/linux/amd64/kubectl"
sudo install -m 0755 kubectl /usr/local/bin/kubectl

step "eksctl"
curl -sLO https://github.com/eksctl-io/eksctl/releases/latest/download/eksctl_Linux_amd64.tar.gz
tar -xzf eksctl_Linux_amd64.tar.gz
sudo install -m 0755 eksctl /usr/local/bin/eksctl
cd ~ && rm -rf "$TMP"

step "Start Jenkins (restart so it picks up the docker group)"
sudo systemctl enable jenkins
sudo systemctl restart jenkins
for i in $(seq 1 60); do sudo test -f /var/lib/jenkins/secrets/initialAdminPassword && break; sleep 5; done

step "Check every tool as the jenkins user"
sudo -u jenkins bash -c '
  java -version 2>&1 | head -1
  docker ps >/dev/null && echo "docker  OK" || echo "docker  FAILED"
  echo "node    $(node -v)"
  aws --version
  kubectl version --client | head -1
  echo "eksctl  $(eksctl version)"
  trivy --version | head -1
'

IP=$(curl -s https://checkip.amazonaws.com || true)
cat <<EOF

==================== JENKINS READY ====================
URL      : http://${IP:-<server-ip>}:8080
Password : $(sudo cat /var/lib/jenkins/secrets/initialAdminPassword 2>/dev/null || echo "already unlocked")
Log      : $LOG

Log out and back in so the ubuntu user can use docker without sudo.
=======================================================
EOF