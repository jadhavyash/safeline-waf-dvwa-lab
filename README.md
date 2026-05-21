# 🔥 Web Application Firewall Home Lab — SafeLine WAF

> A complete cybersecurity home lab deploying **SafeLine WAF** as a reverse-proxy Web Application Firewall. A deliberately vulnerable web application (DVWA) runs on Ubuntu Server, Kali Linux launches real SQL injection attacks against it, and SafeLine WAF sits in between — detecting, blocking, and logging every malicious request in real time.

---

## 📐 Architecture Overview

```
┌──────────────────────────────────────────────────────────────┐
│                    VirtualBox (Host Machine)                  │
│                                                               │
│  ┌─────────────────┐        ┌──────────────────────────────┐ │
│  │  Kali Linux VM  │        │      Ubuntu Server VM        │ │
│  │  192.168.1.50   │        │      192.168.1.100           │ │
│  │                 │        │                              │ │
│  │  ● Attacker     │        │  ┌─────────────────────────┐ │ │
│  │  ● SQLMap       │        │  │  SafeLine WAF           │ │ │
│  │  ● Browser      │        │  │  (Nginx Reverse Proxy)  │ │ │
│  │                 │        │  │  Port: 443 / 9443       │ │ │
│  └────────┬────────┘        │  └────────────┬────────────┘ │ │
│           │                 │               │               │ │
│           │  HTTPS Request  │               │               │ │
│           └─────────────────►  ┌────────────▼────────────┐ │ │
│                             │  │  DVWA (Apache + PHP)    │ │ │
│   ┌──────────────────┐      │  │  Port: 8080             │ │ │
│   │  /etc/hosts      │      │  │  MySQL Database         │ │ │
│   │  dvwa.local →    │      │  └─────────────────────────┘ │ │
│   │  192.168.1.100   │      └──────────────────────────────┘ │
│   └──────────────────┘                                        │
└──────────────────────────────────────────────────────────────┘
```

| Component | VM | IP | Role |
|---|---|---|---|
| SafeLine WAF | Ubuntu Server | 192.168.1.100 | Nginx-based reverse proxy WAF — inspects and filters all HTTP/S traffic |
| DVWA | Ubuntu Server | 192.168.1.100:8080 | Deliberately vulnerable web app — the attack target |
| Kali Linux | Kali VM | 192.168.1.50 | Attacker machine — launches SQL injection and other web attacks |

---

## ✨ Features Demonstrated

- **SQL Injection Blocking** — SafeLine WAF detects and blocks `' OR '1'='1` and other injection payloads in real time
- **HTTP Flood Defense** — Rate limiting and DoS protection with configurable thresholds and ban durations
- **Custom Deny Rules** — Block specific IPs (e.g., the Kali attacker IP) with one-click rules
- **Authentication Gateway** — Force a login challenge before any traffic reaches the backend app
- **SSL Termination** — SafeLine serves HTTPS using a self-signed certificate while DVWA runs on plain HTTP internally
- **WAF Attack Logs** — Full dashboard showing blocked requests, attack types, source IPs, and timestamps

---

## 🔧 Prerequisites

- Host machine with at least **8 GB RAM** and **50 GB free disk space**
- Internet connection (for downloading VMs and packages)
- Basic Linux command line knowledge

**VMs required:**

| VM | Download | RAM | Disk |
|---|---|---|---|
| VirtualBox | [virtualbox.org](https://www.virtualbox.org/wiki/Downloads) | — | — |
| Kali Linux ISO | [kali.org/get-kali](https://www.kali.org/get-kali) | 2 GB | 20 GB |
| Ubuntu Server 22.04 LTS | [ubuntu.com/download/server](https://ubuntu.com/download/server) | 2 GB | 20 GB |

> ⚠️ Set **Bridged Adapter** networking on both VMs in VirtualBox so they share the same LAN as the host.

---

## 🚀 Setup Guide

### Step 1 — Create the Virtual Machines

**Kali Linux VM settings:**
```
Name:    KaliLinux
Type:    Linux / Debian (64-bit)
RAM:     2048 MB
Disk:    20 GB (dynamically allocated)
Network: Bridged Adapter
```

**Ubuntu Server VM settings:**
```
Name:    UbuntuServer
Type:    Linux / Ubuntu (64-bit)
RAM:     2048 MB
Disk:    20 GB (dynamically allocated)
Network: Bridged Adapter
```

After installation, get each VM's IP:
```bash
ifconfig | grep inet
```

---

### Step 2 — Configure the Ubuntu Server

**Update and install required packages:**
```bash
sudo apt-get update && sudo apt-get upgrade -y
sudo apt-get install -y net-tools openssl git
```

**Install the LAMP stack (Apache, PHP, MySQL):**
```bash
sudo apt-get install -y apache2 php php-mysql mysql-server
sudo mysql_secure_installation
```

---

### Step 3 — Install and Configure DVWA

**Clone DVWA into the web root:**
```bash
cd /var/www/html
sudo git clone https://github.com/digininja/DVWA.git
sudo chown -R www-data:www-data DVWA
sudo chmod -R 755 DVWA
```

**Configure the DVWA database connection** (`DVWA/config/config.inc.php`):
```php
$DBMS = 'MySQL';
$db   = 'dvwa';
$user = 'dvwa_user';
$pass = 'p@ssw0rd';
$host = 'localhost';
```

**Create the MySQL database and user:**
```sql
sudo mysql -u root -p

CREATE DATABASE dvwa;
CREATE USER 'dvwa_user'@'localhost' IDENTIFIED BY 'p@ssw0rd';
GRANT ALL ON dvwa.* TO 'dvwa_user'@'localhost';
FLUSH PRIVILEGES;
exit;
```

**Add sample data for SQL injection testing:**
```sql
sudo mysql -u root -p
USE dvwa;

CREATE TABLE test_users (
  id       INT NOT NULL AUTO_INCREMENT,
  username VARCHAR(50) NOT NULL,
  password VARCHAR(50) NOT NULL,
  PRIMARY KEY (id)
);

INSERT INTO test_users (username, password) VALUES
  ('alice', 'alice123'),
  ('bob',   'bob123'),
  ('admin', 'admin123');
exit;
```

**Initialize DVWA** — open a browser and navigate to:
```
http://<Ubuntu-IP>/DVWA/setup.php
```
Click **Create / Reset Database**.

---

### Step 4 — Change DVWA Port to 8080

SafeLine WAF will listen on port 443. DVWA needs to move to port 8080 so the WAF can proxy it.

```bash
# Edit Apache ports config
sudo nano /etc/apache2/ports.conf
# Change:  Listen 80
# To:      Listen 8080

# Update the default virtual host
sudo nano /etc/apache2/sites-available/000-default.conf
# Change:  <VirtualHost *:80>
# To:      <VirtualHost *:8080>

# Restart Apache
sudo systemctl restart apache2
```

DVWA is now accessible at `http://<Ubuntu-IP>:8080/DVWA`

---

### Step 5 — Set Up DNS Resolution

**Quick method — edit `/etc/hosts` on both Ubuntu and Kali:**
```bash
sudo nano /etc/hosts
# Add this line (replace with your actual Ubuntu IP):
192.168.1.100    dvwa.local    www.dvwa.local
```

Now both VMs can resolve `dvwa.local` without a DNS server.

**Optional — install BIND9 for a proper local DNS server:**
```bash
sudo apt-get install -y bind9
```

Configure `/etc/bind/named.conf.local`:
```
zone "dvwa.local" {
    type master;
    file "/etc/bind/zones/db.dvwa.local";
};
```

Test DNS resolution from Kali:
```bash
dig www.dvwa.local
```

---

### Step 6 — Create a Self-Signed SSL Certificate

SafeLine WAF will serve HTTPS using this certificate:

```bash
sudo mkdir /etc/ssl/dvwa

sudo openssl req -x509 -nodes -days 365 -newkey rsa:2048 \
  -keyout /etc/ssl/dvwa/dvwa.key \
  -out    /etc/ssl/dvwa/dvwa.crt
```

| File | Path |
|---|---|
| Certificate | `/etc/ssl/dvwa/dvwa.crt` |
| Private Key | `/etc/ssl/dvwa/dvwa.key` |

---

### Step 7 — Install SafeLine WAF

**Run the one-line automatic install script on the Ubuntu VM:**
```bash
bash -c "$(curl -fsSLk https://waf.chaitin.com/release/latest/manager.sh)" -- --en
```

Follow the on-screen prompts. At the end, the installer outputs:
- Admin username and password
- Dashboard URL: `https://<Ubuntu-IP>:9443`

**Log in to the SafeLine dashboard** and complete configuration:

1. **Import SSL Certificate** — navigate to SSL Certificates → upload `dvwa.crt` and `dvwa.key`
2. **Onboard DVWA** — add a new application:
   - Domain: `www.dvwa.local`
   - Backend URL (Reverse Proxy): `http://192.168.1.100:8080`
   - Remove port 80, keep port **443** only
   - Attach the SSL certificate you imported

---

### Step 8 — Demonstrate SQL Injection from Kali Linux

**On the Kali VM:**
1. Open a browser and navigate to `http://dvwa.local/` (SafeLine redirects to HTTPS)
2. Log in with DVWA default credentials: `admin` / `password`
3. Go to **DVWA Security** tab → set security level to **Low**
4. Navigate to **SQL Injection** and try:
   ```
   admin' OR '1'='1
   ```
   ```
   ' UNION SELECT username, password FROM users--
   ```

**Without WAF:** The injection succeeds and dumps database records.

**With SafeLine WAF enabled:** The request is blocked — you see a WAF block page instead of data.

Check the **SafeLine WAF dashboard → Logs** to see the blocked attack details: payload, source IP, timestamp, and rule that triggered.

---

## 🛡️ Advanced WAF Configurations

### HTTP Flood Defense (DoS Protection)
1. In the SafeLine dashboard, go to **Protection Settings → HTTP Flood**
2. Set **Request threshold** (e.g., 100 requests per second per IP)
3. Set **Ban duration** (e.g., 10 minutes)
4. Test from Kali using Apache Bench:
```bash
ab -n 1000 -c 50 https://dvwa.local/
```

### Authentication Gateway
1. Go to **WAF Policy → Auth Sign-In** for the DVWA application
2. Enable authentication and set credentials
3. Access from Kali — SafeLine prompts for credentials before passing traffic to DVWA

### Custom Deny Rules (Block Kali IP)
1. Identify the Kali VM IP: `192.168.1.50`
2. In SafeLine: **Rules → Custom Rules → Add Rule**
   - Match: Source IP = `192.168.1.50`
   - Action: **Block**
3. Any request from that IP now receives an immediate block response

---

## ⚡ Quick Command Reference

| Task | Command |
|---|---|
| Install LAMP stack | `sudo apt-get install -y apache2 php php-mysql mysql-server` |
| Clone DVWA | `sudo git clone https://github.com/digininja/DVWA.git` |
| Create SSL cert | `sudo openssl req -x509 -nodes -days 365 -newkey rsa:2048 -keyout dvwa.key -out dvwa.crt` |
| Install SafeLine WAF | `bash -c "$(curl -fsSLk https://waf.chaitin.com/release/latest/manager.sh)" -- --en` |
| Restart Apache | `sudo systemctl restart apache2` |
| Check Apache status | `sudo systemctl status apache2` |
| Get VM IP | `ifconfig \| grep inet` |
| Edit /etc/hosts | `sudo nano /etc/hosts` |
| Edit Apache ports | `sudo nano /etc/apache2/ports.conf` |
| MySQL login | `sudo mysql -u root -p` |
| Test DNS | `dig www.dvwa.local` |
| HTTP flood test | `ab -n 1000 -c 50 https://dvwa.local/` |

---

## 📁 Key File Paths

| File | Path |
|---|---|
| DVWA web root | `/var/www/html/DVWA/` |
| DVWA config | `/var/www/html/DVWA/config/config.inc.php` |
| Apache ports config | `/etc/apache2/ports.conf` |
| Apache default vhost | `/etc/apache2/sites-available/000-default.conf` |
| SSL certificate | `/etc/ssl/dvwa/dvwa.crt` |
| SSL private key | `/etc/ssl/dvwa/dvwa.key` |
| Hosts file (DNS) | `/etc/hosts` |
| BIND zone config | `/etc/bind/named.conf.local` |

---

## 🛠️ Tech Stack

| Technology | Purpose |
|---|---|
| **SafeLine WAF** | Nginx-based reverse proxy WAF — SQL injection blocking, rate limiting, custom rules |
| **DVWA** | Damn Vulnerable Web App — intentionally vulnerable PHP/MySQL target application |
| **Ubuntu Server 22.04** | Hosts DVWA (LAMP stack) and SafeLine WAF |
| **Kali Linux** | Attacker machine — browser-based SQLi, sqlmap, Apache Bench |
| **Apache2** | Web server serving DVWA on port 8080 |
| **MySQL** | DVWA database backend — targeted by SQL injection |
| **OpenSSL** | Generates the self-signed SSL certificate for HTTPS |
| **VirtualBox** | Virtualisation platform with Bridged Adapter networking |

---

## 🧹 Cleanup

Stop services when the lab is not in use:
```bash
# Stop Apache and MySQL on Ubuntu
sudo systemctl stop apache2 mysql

# SafeLine WAF uses Docker — stop containers
cd /data/safeline
sudo docker compose down
```

Restart when needed:
```bash
sudo systemctl start apache2 mysql
cd /data/safeline && sudo docker compose up -d
```

---

## 🔬 Further Exploration

Once the base lab is complete, try these extensions:

- **XSS (Cross-Site Scripting)** — test stored and reflected XSS payloads through SafeLine
- **File Inclusion** — test LFI/RFI attack strings and observe WAF blocking
- **Command Injection** — test OS command injection via DVWA's command injection module
- **OWASP Juice Shop** — deploy alongside DVWA for a broader attack surface
- **SIEM Integration** — forward SafeLine WAF logs to Wazuh or Splunk for correlated detection
- **sqlmap** — run automated SQL injection scans from Kali: `sqlmap -u "https://dvwa.local/DVWA/vulnerabilities/sqli/?id=1&Submit=Submit" --cookie="security=low; PHPSESSID=<session>"`

---

## 📚 References

- [SafeLine WAF Official Site](https://waf.chaitin.com)
- [SafeLine Documentation](https://docs.waf.chaitin.com)
- [DVWA GitHub Repository](https://github.com/digininja/DVWA)
- [OWASP SQL Injection](https://owasp.org/www-community/attacks/SQL_Injection)
- [OWASP Top 10](https://owasp.org/www-project-top-ten/)
- Original lab guide by **Royden Rebello (The Social Dork)** — [YouTube Video](https://youtu.be/N0dEC1nuWCQ)

---

## ⚠️ Disclaimer

This project is built entirely for **educational and home lab purposes**. DVWA is intentionally vulnerable — never expose it to the public internet. Always keep your home lab isolated from production networks. Do not use the techniques demonstrated in this lab against any system you do not own or have explicit written permission to test.

---

## 📄 License

MIT License — free to fork, adapt, and build on.
