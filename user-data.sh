#!/bin/bash
yum update -y
yum install -y httpd
systemctl start httpd
systemctl enable httpd
mkdir -p /var/www/html/images
chown -R ec2-user:ec2-user /var/www/html
echo "Web server ready" > /var/www/html/status.txt