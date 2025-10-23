#!/bin/bash
set -euo pipefail

# Log file for debugging
LOGFILE="/var/log/user-data.log"
exec > >(tee -a $LOGFILE) 2>&1

echo "Starting user data script at $(date)"

# Create application environment file
ENV_FILE="/opt/webapp.env"

cat > $ENV_FILE <<ENVVARS
DB_HOST=${db_host}
DB_PORT=${db_port}
DB_NAME=${db_name}
DB_USER=${db_user}
DB_PASSWORD=${db_password}
S3_BUCKET_NAME=${s3_bucket}
AWS_REGION=${aws_region}
NODE_ENV=production
PORT=${app_port}
ENVVARS

echo "Environment file created at $ENV_FILE"

# Set proper ownership and permissions
chown ${app_user}:${app_group} $ENV_FILE
chmod 640 $ENV_FILE

echo "Permissions set for environment file"

# Reload systemd and enable the webapp service
systemctl daemon-reload
echo "systemd daemon reloaded"

systemctl enable webapp.service
echo "webapp service enabled"

systemctl restart webapp.service
echo "webapp service restarted"

# Check service status
sleep 5
if systemctl is-active --quiet webapp.service; then
    echo "Webapp service is running successfully"
else
    echo "ERROR: Webapp service failed to start"
    systemctl status webapp.service
    journalctl -u webapp.service -n 50
fi

echo "User data script completed at $(date)"