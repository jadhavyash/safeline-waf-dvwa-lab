#!/bin/bash
# Generate self-signed SSL cert for SafeLine WAF
# Author: Yash Jadhav
sudo mkdir -p /etc/ssl/dvwa
sudo openssl req -x509 -nodes -days 365 -newkey rsa:2048 \
  -keyout /etc/ssl/dvwa/dvwa.key \
  -out    /etc/ssl/dvwa/dvwa.crt \
  -subj "/C=US/ST=Lab/O=SecurityLab/CN=dvwa.local"

echo "[OK] Cert: /etc/ssl/dvwa/dvwa.crt | Key: /etc/ssl/dvwa/dvwa.key"
echo "     Install SafeLine: bash -c \"\$(curl -fsSLk https://waf.chaitin.com/release/latest/manager.sh)\" -- --en"
