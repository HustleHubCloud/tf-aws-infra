#!/bin/bash
set -euo pipefail

LOGFILE="/var/log/user-data.log"
exec > >(tee -a $LOGFILE) 2>&1

echo "========================================"
echo "Starting user data script at $(date)"
echo "========================================"

TOKEN=$(curl -X PUT "http://169.254.169.254/latest/api/token" -H "X-aws-ec2-metadata-token-ttl-seconds: 21600" 2>/dev/null)
INSTANCE_ID=$(curl -H "X-aws-ec2-metadata-token: $TOKEN" http://169.254.169.254/latest/meta-data/instance-id 2>/dev/null)
AWS_REGION=$(curl -H "X-aws-ec2-metadata-token: $TOKEN" http://169.254.169.254/latest/meta-data/placement/region 2>/dev/null)

echo "Instance ID: $INSTANCE_ID"
echo "AWS Region: $AWS_REGION"

echo "[1/4] Retrieving database password from Secrets Manager..."

MAX_RETRIES=5
RETRY_COUNT=0

while [ $RETRY_COUNT -lt $MAX_RETRIES ]; do
  DB_PASSWORD=$(aws secretsmanager get-secret-value \
    --secret-id ${secret_name} \
    --region ${aws_region} \
    --query SecretString \
    --output text 2>&1) && break
  
  echo "Failed to retrieve password (attempt $((RETRY_COUNT + 1))/$MAX_RETRIES)"
  sleep 5
  RETRY_COUNT=$((RETRY_COUNT + 1))
done

if [ $RETRY_COUNT -eq $MAX_RETRIES ]; then
  echo "ERROR: Failed to retrieve database password from Secrets Manager"
  exit 1
fi

echo "✓ Database password retrieved successfully"

echo "[2/4] Creating application environment configuration..."
ENV_FILE="/opt/webapp.env"

cat > $ENV_FILE <<ENVVARS
DB_HOST=${db_host}
DB_PORT=${db_port}
DB_NAME=${db_name}
DB_USER=${db_user}
DB_PASSWORD=$DB_PASSWORD
S3_BUCKET_NAME=${s3_bucket}
AWS_REGION=${aws_region}
NODE_ENV=production
PORT=${app_port}
LOG_FILE=/var/log/webapp/app.log
STATSD_HOST=localhost
STATSD_PORT=8125
SNS_TOPIC_ARN=${sns_topic_arn}
DOMAIN_NAME=${domain_name}
ENVVARS

echo "Environment file created at $ENV_FILE"

chown ${app_user}:${app_group} $ENV_FILE
chmod 640 $ENV_FILE

echo "✓ Application environment configured"

echo "[3/4] Configuring CloudWatch Agent..."

sed -i "s/{instance_id}/$INSTANCE_ID/g" /opt/aws/amazon-cloudwatch-agent/etc/cloudwatch-config.json

/opt/aws/amazon-cloudwatch-agent/bin/amazon-cloudwatch-agent-ctl \
    -a fetch-config \
    -m ec2 \
    -s \
    -c file:/opt/aws/amazon-cloudwatch-agent/etc/cloudwatch-config.json

echo "CloudWatch Agent configuration applied"

sleep 3

if /opt/aws/amazon-cloudwatch-agent/bin/amazon-cloudwatch-agent-ctl \
    -a status \
    -m ec2 \
    -c default \
    | grep -q "running"; then
    echo "✓ CloudWatch Agent started successfully"
else
    echo "WARNING: CloudWatch Agent may not be running correctly"
    /opt/aws/amazon-cloudwatch-agent/bin/amazon-cloudwatch-agent-ctl -a status -m ec2 -c default
fi

echo "[4/4] Starting web application..."
systemctl daemon-reload
echo "systemd daemon reloaded"

systemctl enable webapp.service
echo "webapp service enabled"

systemctl restart webapp.service
echo "webapp service restarted"

sleep 5

if systemctl is-active --quiet webapp.service; then
    echo "✓ Webapp service is running successfully"
    
    systemctl status webapp.service --no-pager
else
    echo "ERROR: Webapp service failed to start"
    echo "Service status:"
    systemctl status webapp.service --no-pager
    echo ""
    echo "Recent logs:"
    journalctl -u webapp.service -n 50 --no-pager
    exit 1
fi

echo "========================================"
echo "User data script completed at $(date)"
echo "========================================"
echo ""
echo "Configuration Summary:"
echo "  - Instance ID: $INSTANCE_ID"
echo "  - AWS Region: $AWS_REGION"
echo "  - Database: ${db_host}"
echo "  - S3 Bucket: ${s3_bucket}"
echo "  - Secret Name: ${secret_name}"
echo "  - SNS Topic: ${sns_topic_arn}"
echo "  - Domain: ${domain_name}"
echo "  - CloudWatch Log Group: csye6225-webapp"
echo "  - CloudWatch Log Stream: $INSTANCE_ID/application"
echo "  - CloudWatch Metrics Namespace: CSYE6225"
echo "  - Application Port: ${app_port}"
echo "  - Application Status: Running"
echo ""
echo "Logs available at:"
echo "  - Local: /var/log/webapp/app.log"
echo "  - CloudWatch: csye6225-webapp/$INSTANCE_ID/application"
echo "  - System: journalctl -u webapp -f"