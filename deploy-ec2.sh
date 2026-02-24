#!/bin/bash

# ============================================
# AWS EC2 Deployment Script for Author Website
# Region: us-east-2
# ============================================

set -e

# Configuration
REGION="us-east-2"
INSTANCE_TYPE="t2.micro"
KEY_NAME="author-website-key"
SECURITY_GROUP_NAME="author-website-sg"
AMI_ID="ami-0ea3c35c5c3284d82"  # Amazon Linux 2023 in us-east-2 (update as needed)

echo "================================================"
echo "  VEER Author Website - AWS EC2 Deployment"
echo "  Region: $REGION"
echo "================================================"

# Step 1: Create Key Pair (if not exists)
echo ""
echo "Step 1: Creating SSH Key Pair..."
if ! aws ec2 describe-key-pairs --key-names $KEY_NAME --region $REGION 2>/dev/null; then
    aws ec2 create-key-pair \
        --key-name $KEY_NAME \
        --query 'KeyMaterial' \
        --output text \
        --region $REGION > ${KEY_NAME}.pem
    chmod 400 ${KEY_NAME}.pem
    echo "Key pair created: ${KEY_NAME}.pem"
else
    echo "Key pair '$KEY_NAME' already exists"
fi

# Step 2: Create Security Group
echo ""
echo "Step 2: Creating Security Group..."
VPC_ID=$(aws ec2 describe-vpcs --filters "Name=is-default,Values=true" --query 'Vpcs[0].VpcId' --output text --region $REGION)

if ! aws ec2 describe-security-groups --group-names $SECURITY_GROUP_NAME --region $REGION 2>/dev/null; then
    SG_ID=$(aws ec2 create-security-group \
        --group-name $SECURITY_GROUP_NAME \
        --description "Security group for VEER Author Website" \
        --vpc-id $VPC_ID \
        --query 'GroupId' \
        --output text \
        --region $REGION)

    # Allow SSH
    aws ec2 authorize-security-group-ingress \
        --group-id $SG_ID \
        --protocol tcp \
        --port 22 \
        --cidr 0.0.0.0/0 \
        --region $REGION

    # Allow HTTP
    aws ec2 authorize-security-group-ingress \
        --group-id $SG_ID \
        --protocol tcp \
        --port 80 \
        --cidr 0.0.0.0/0 \
        --region $REGION

    # Allow HTTPS
    aws ec2 authorize-security-group-ingress \
        --group-id $SG_ID \
        --protocol tcp \
        --port 443 \
        --cidr 0.0.0.0/0 \
        --region $REGION

    echo "Security group created: $SG_ID"
else
    SG_ID=$(aws ec2 describe-security-groups --group-names $SECURITY_GROUP_NAME --query 'SecurityGroups[0].GroupId' --output text --region $REGION)
    echo "Security group '$SECURITY_GROUP_NAME' already exists: $SG_ID"
fi

# Step 3: Create User Data Script
echo ""
echo "Step 3: Preparing User Data Script..."
cat > user-data.sh << 'USERDATA'
#!/bin/bash
# Update system
yum update -y

# Install Docker
yum install -y docker
systemctl start docker
systemctl enable docker
usermod -aG docker ec2-user

# Install Docker Compose
curl -L "https://github.com/docker/compose/releases/latest/download/docker-compose-$(uname -s)-$(uname -m)" -o /usr/local/bin/docker-compose
chmod +x /usr/local/bin/docker-compose

# Install git
yum install -y git

# Create app directory
mkdir -p /home/ec2-user/author-website
chown ec2-user:ec2-user /home/ec2-user/author-website

echo "Setup complete! Upload your website files to /home/ec2-user/author-website"
USERDATA

# Step 4: Launch EC2 Instance
echo ""
echo "Step 4: Launching EC2 Instance..."
INSTANCE_ID=$(aws ec2 run-instances \
    --image-id $AMI_ID \
    --instance-type $INSTANCE_TYPE \
    --key-name $KEY_NAME \
    --security-group-ids $SG_ID \
    --user-data file://user-data.sh \
    --tag-specifications "ResourceType=instance,Tags=[{Key=Name,Value=VEER-Author-Website}]" \
    --query 'Instances[0].InstanceId' \
    --output text \
    --region $REGION)

echo "Instance launched: $INSTANCE_ID"

# Step 5: Wait for instance to be running
echo ""
echo "Step 5: Waiting for instance to be running..."
aws ec2 wait instance-running --instance-ids $INSTANCE_ID --region $REGION
echo "Instance is running!"

# Step 6: Get Public IP
PUBLIC_IP=$(aws ec2 describe-instances \
    --instance-ids $INSTANCE_ID \
    --query 'Reservations[0].Instances[0].PublicIpAddress' \
    --output text \
    --region $REGION)

echo ""
echo "================================================"
echo "  DEPLOYMENT SUCCESSFUL!"
echo "================================================"
echo ""
echo "Instance ID: $INSTANCE_ID"
echo "Public IP: $PUBLIC_IP"
echo ""
echo "Next Steps:"
echo "1. Wait a few minutes for the instance to fully initialize"
echo "2. SSH into the instance:"
echo "   ssh -i ${KEY_NAME}.pem ec2-user@$PUBLIC_IP"
echo ""
echo "3. Upload website files:"
echo "   scp -i ${KEY_NAME}.pem -r ./* ec2-user@$PUBLIC_IP:/home/ec2-user/author-website/"
echo ""
echo "4. On the server, build and run Docker:"
echo "   cd /home/ec2-user/author-website"
echo "   sudo docker-compose up -d --build"
echo ""
echo "5. Access your website at: http://$PUBLIC_IP"
echo ""
echo "================================================"

# Cleanup
rm -f user-data.sh
