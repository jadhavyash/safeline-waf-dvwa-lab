#!/bin/bash
# SafeLine WAF Lab — DVWA Setup on Ubuntu Server
# Author: Yash Jadhav

set -e
echo "[*] Setting up DVWA..."

sudo apt-get update && sudo apt-get upgrade -y
sudo apt-get install -y apache2 php php-mysql php-gd mysql-server git openssl curl

# Install DVWA
cd /var/www/html
sudo git clone https://github.com/digininja/DVWA.git
sudo chown -R www-data:www-data DVWA
sudo chmod -R 755 DVWA
sudo cp DVWA/config/config.inc.php.dist DVWA/config/config.inc.php

# MySQL setup
sudo mysql -u root << 'SQL'
CREATE DATABASE IF NOT EXISTS dvwa;
CREATE USER IF NOT EXISTS 'dvwa_user'@'localhost' IDENTIFIED BY 'p@ssw0rd';
GRANT ALL ON dvwa.* TO 'dvwa_user'@'localhost';
FLUSH PRIVILEGES;
SQL

# Move Apache to port 8080 (SafeLine takes 443)
sudo sed -i 's/Listen 80/Listen 8080/' /etc/apache2/ports.conf
sudo sed -i 's/<VirtualHost \*:80>/<VirtualHost *:8080>/' /etc/apache2/sites-available/000-default.conf
sudo systemctl restart apache2

# Local DNS
UBUNTU_IP=$(hostname -I | awk '{print $1}')
echo "$UBUNTU_IP    dvwa.local www.dvwa.local" | sudo tee -a /etc/hosts

echo "[OK] DVWA ready at http://$UBUNTU_IP:8080/DVWA"
echo "     Run: bash ssl-cert.sh then install SafeLine WAF"
