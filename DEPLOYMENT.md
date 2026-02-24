# VEER Author Website - AWS EC2 Deployment Guide

## Prerequisites

1. **AWS CLI** installed and configured with appropriate credentials
2. **Docker** installed locally (for testing)
3. AWS account with permissions to create EC2 instances, security groups, and key pairs

## Quick Start (Automated Deployment)

### Option 1: Using the Deployment Script (Linux/Mac/Git Bash)

```bash
# Make script executable
chmod +x deploy-ec2.sh

# Run deployment
./deploy-ec2.sh
```

### Option 2: Manual Deployment

## Step-by-Step Manual Deployment

### 1. Create Key Pair

```bash
aws ec2 create-key-pair \
    --key-name author-website-key \
    --query 'KeyMaterial' \
    --output text \
    --region us-east-2 > author-website-key.pem

chmod 400 author-website-key.pem
```

### 2. Create Security Group

```bash
# Get default VPC ID
VPC_ID=$(aws ec2 describe-vpcs --filters "Name=is-default,Values=true" --query 'Vpcs[0].VpcId' --output text --region us-east-2)

# Create security group
SG_ID=$(aws ec2 create-security-group \
    --group-name author-website-sg \
    --description "Security group for VEER Author Website" \
    --vpc-id $VPC_ID \
    --query 'GroupId' \
    --output text \
    --region us-east-2)

# Allow SSH (port 22)
aws ec2 authorize-security-group-ingress \
    --group-id $SG_ID \
    --protocol tcp \
    --port 22 \
    --cidr 0.0.0.0/0 \
    --region us-east-2

# Allow HTTP (port 80)
aws ec2 authorize-security-group-ingress \
    --group-id $SG_ID \
    --protocol tcp \
    --port 80 \
    --cidr 0.0.0.0/0 \
    --region us-east-2

# Allow HTTPS (port 443)
aws ec2 authorize-security-group-ingress \
    --group-id $SG_ID \
    --protocol tcp \
    --port 443 \
    --cidr 0.0.0.0/0 \
    --region us-east-2
```

### 3. Launch EC2 Instance

```bash
# Launch instance (Amazon Linux 2023)
INSTANCE_ID=$(aws ec2 run-instances \
    --image-id ami-0ea3c35c5c3284d82 \
    --instance-type t2.micro \
    --key-name author-website-key \
    --security-group-ids $SG_ID \
    --tag-specifications 'ResourceType=instance,Tags=[{Key=Name,Value=VEER-Author-Website}]' \
    --query 'Instances[0].InstanceId' \
    --output text \
    --region us-east-2)

echo "Instance ID: $INSTANCE_ID"

# Wait for instance to be running
aws ec2 wait instance-running --instance-ids $INSTANCE_ID --region us-east-2

# Get public IP
PUBLIC_IP=$(aws ec2 describe-instances \
    --instance-ids $INSTANCE_ID \
    --query 'Reservations[0].Instances[0].PublicIpAddress' \
    --output text \
    --region us-east-2)

echo "Public IP: $PUBLIC_IP"
```

### 4. SSH Into Instance and Install Docker

```bash
# SSH into instance
ssh -i author-website-key.pem ec2-user@$PUBLIC_IP

# On the server, run:
sudo yum update -y
sudo yum install -y docker git
sudo systemctl start docker
sudo systemctl enable docker
sudo usermod -aG docker ec2-user

# Install Docker Compose
sudo curl -L "https://github.com/docker/compose/releases/latest/download/docker-compose-$(uname -s)-$(uname -m)" -o /usr/local/bin/docker-compose
sudo chmod +x /usr/local/bin/docker-compose

# Logout and login again to apply docker group
exit
```

### 5. Upload Website Files

```bash
# From your local machine
scp -i author-website-key.pem -r ./* ec2-user@$PUBLIC_IP:/home/ec2-user/author-website/
```

### 6. Build and Run Docker Container

```bash
# SSH back into instance
ssh -i author-website-key.pem ec2-user@$PUBLIC_IP

# Navigate to website directory
cd /home/ec2-user/author-website

# Build and run
docker-compose up -d --build

# Check status
docker-compose ps
```

### 7. Access Your Website

Open your browser and navigate to:
```
http://<PUBLIC_IP>
```

## Adding a Domain Name (Optional)

### Using Route 53

1. Register or transfer your domain to Route 53
2. Create a hosted zone for your domain
3. Add an A record pointing to your EC2 public IP

```bash
# Example using AWS CLI
aws route53 change-resource-record-sets \
    --hosted-zone-id YOUR_HOSTED_ZONE_ID \
    --change-batch '{
        "Changes": [{
            "Action": "CREATE",
            "ResourceRecordSet": {
                "Name": "www.yourdomain.com",
                "Type": "A",
                "TTL": 300,
                "ResourceRecords": [{"Value": "YOUR_EC2_IP"}]
            }
        }]
    }'
```

## Adding SSL/HTTPS (Recommended)

### Using Let's Encrypt with Certbot

```bash
# SSH into your instance
ssh -i author-website-key.pem ec2-user@$PUBLIC_IP

# Stop the current container
cd /home/ec2-user/author-website
docker-compose down

# Install Certbot
sudo yum install -y certbot

# Get certificate (replace yourdomain.com)
sudo certbot certonly --standalone -d yourdomain.com -d www.yourdomain.com

# Update nginx.conf to use SSL, then rebuild
docker-compose up -d --build
```

## Useful Commands

### View Container Logs
```bash
docker-compose logs -f
```

### Restart Container
```bash
docker-compose restart
```

### Update Website
```bash
# Upload new files
scp -i author-website-key.pem -r ./* ec2-user@$PUBLIC_IP:/home/ec2-user/author-website/

# SSH and rebuild
ssh -i author-website-key.pem ec2-user@$PUBLIC_IP
cd /home/ec2-user/author-website
docker-compose up -d --build
```

### Stop Website
```bash
docker-compose down
```

## Troubleshooting

### Cannot connect to website
1. Check security group allows port 80
2. Check Docker container is running: `docker-compose ps`
3. Check container logs: `docker-compose logs`

### SSH Connection Refused
1. Wait a few more minutes for instance to initialize
2. Check security group allows port 22
3. Verify key pair permissions: `chmod 400 author-website-key.pem`

### Docker Permission Denied
```bash
# Add user to docker group
sudo usermod -aG docker ec2-user
# Logout and login again
```

## Cost Estimation

- **t2.micro instance**: Free tier eligible (750 hours/month for first 12 months)
- **After free tier**: ~$8-10/month
- **Data transfer**: First 100GB/month free, then $0.09/GB

## Security Recommendations

1. **Restrict SSH access**: Update security group to allow SSH only from your IP
2. **Use HTTPS**: Set up SSL certificate
3. **Keep system updated**: Regularly run `sudo yum update -y`
4. **Monitor logs**: Check container and system logs regularly
5. **Backup**: Take regular snapshots of your EC2 instance
