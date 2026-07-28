#!/bin/bash
# ============================================================
# Script de instalación rápida para servidor GLPI + MySQL
# Ejecutar como root en Ubuntu/Debian 22.04+
# ============================================================
set -e

echo "=== 1. Instalar MySQL, PHP, Nginx ==="
apt update
apt install -y nginx mysql-server php8.2-fpm php8.2-mysql \
    php8.2-curl php8.2-gd php8.2-intl php8.2-mbstring \
    php8.2-xml php8.2-zip php8.2-opcache

echo "=== 2. Copiar configuración PHP ==="
cp scripts/php_glpi.ini /etc/php/8.2/fpm/conf.d/99-glpi.ini
systemctl restart php8.2-fpm

echo "=== 3. Crear base de datos GLPI ==="
read -sp "Contraseña root de MySQL: " MYSQL_ROOT_PASS
echo ""
mysql -u root -p"$MYSQL_ROOT_PASS" <<SQL
CREATE DATABASE IF NOT EXISTS glpi CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
CREATE USER IF NOT EXISTS 'glpi'@'localhost' IDENTIFIED BY 'glpi_password_segura';
GRANT ALL PRIVILEGES ON glpi.* TO 'glpi'@'localhost';
FLUSH PRIVILEGES;
SQL

echo "=== 4. Descargar GLPI ==="
cd /var/www
wget https://github.com/glpi-project/glpi/releases/download/10.0.x/glpi-10.0.x.tgz
tar xzf glpi-10.0.x.tgz
chown -R www-data:www-data glpi

echo "=== 5. Aplicar índices ==="
mysql -u glpi -p'glpi_password_segura' glpi < scripts/glpi_indexes.sql

echo "=== 6. Copiar configuración Nginx ==="
cp scripts/nginx_glpi.conf /etc/nginx/sites-available/glpi
ln -sf /etc/nginx/sites-available/glpi /etc/nginx/sites-enabled/
nginx -t && systemctl reload nginx

echo ""
echo "=== LISTO ==="
echo "GLPI:    https://glpi.tudominio.com"
echo "Usuario: glpi / Contraseña: glpi"
echo ""
echo "No olvides:"
echo "  1. Configurar HTTPS con certbot"
echo "  2. Cambiar contraseña por defecto de GLPI"
echo "  3. Configurar cron: echo '*/5 * * * * www-data php /var/www/glpi/front/cron.php' >> /etc/crontab"