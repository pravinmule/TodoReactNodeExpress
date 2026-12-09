
# VPC
resource "aws_vpc" "main" {
  cidr_block = var.vpc_cidr

  tags = {
    Name        = "${var.environment}-vpc"
    Environment = var.environment
  }
}

# Public Subnet
resource "aws_subnet" "public" {
  vpc_id                  = aws_vpc.main.id
  cidr_block              = var.subnet_cidr
  map_public_ip_on_launch = true
  availability_zone       = var.availability_zone

  tags = {
    Name = "${var.environment}-public-subnet"
  }
}

# Internet Gateway
resource "aws_internet_gateway" "igw" {
  vpc_id = aws_vpc.main.id

  tags = {
    Name = "${var.environment}-igw"
  }
}

# Route Table
resource "aws_route_table" "public" {
  vpc_id = aws_vpc.main.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.igw.id
  }

  tags = {
    Name = "${var.environment}-public-route-table"
  }
}

# Route Table Association
resource "aws_route_table_association" "public" {
  subnet_id      = aws_subnet.public.id
  route_table_id = aws_route_table.public.id
}

# Frontend Security Group
resource "aws_security_group" "frontend_sg" {
  name   = "${var.environment}-frontend-sg"
  vpc_id = aws_vpc.main.id

  ingress {
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }
  ingress {
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "${var.environment}-frontend-sg"
  }
}

# Backend Security Group
resource "aws_security_group" "backend_sg" {
  name   = "${var.environment}-backend-sg"
  vpc_id = aws_vpc.main.id

  ingress {
    from_port       = 5000
    to_port         = 5000
    protocol        = "tcp"
    security_groups = [aws_security_group.frontend_sg.id]
  }
 ingress {
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }
  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "${var.environment}-backend-sg"
  }
}

# Backend EC2
resource "aws_instance" "backend" {
  ami                         = var.ami_id
  instance_type               = var.instance_type
  subnet_id                   = aws_subnet.public.id
  vpc_security_group_ids      = [aws_security_group.backend_sg.id]
  associate_public_ip_address = true


user_data = <<-EOF
  #!/bin/bash
  set -e

  dnf update -y
  dnf install -y nodejs22 git

  npm install -g pm2

  cd /home/ec2-user

  git clone https://github.com/pravinmule/TodoReactNodeExpress.git

  cd /home/ec2-user/TodoReactNodeExpress/backend

  npm install

  chown -R ec2-user:ec2-user /home/ec2-user/TodoReactNodeExpress

  # Start backend using PM2
  runuser -l ec2-user -c \
    'cd /home/ec2-user/TodoReactNodeExpress/backend && pm2 start server.js --name todo-backend'

  # Configure PM2 to start automatically after reboot
  env PATH=$PATH:/usr/bin pm2 startup systemd -u ec2-user --hp /home/ec2-user

  # Save PM2 process list
  runuser -l ec2-user -c 'pm2 save'

EOF


  tags = {
    Name        = "${var.environment}-backend-instance"
    Environment = var.environment
  }
}

# Frontend EC2
resource "aws_instance" "frontend" {
  ami                         = var.ami_id
  instance_type               = var.instance_type
  subnet_id                   = aws_subnet.public.id
  vpc_security_group_ids      = [aws_security_group.frontend_sg.id]
  associate_public_ip_address = true
  user_data_replace_on_change = true

  user_data = <<-EOF
    #!/bin/bash
    set -e
  
    dnf update -y
    dnf install -y nodejs22 git nginx

    cd /home/ec2-user
    git clone https://github.com/pravinmule/TodoReactNodeExpress.git

    cd /home/ec2-user/TodoReactNodeExpress/frontend
    npm install
    npm run build

    rm -rf /usr/share/nginx/html/*
    cp -r build/* /usr/share/nginx/html/

    cat > /etc/nginx/conf.d/todo.conf <<'NGINX'
    server {
        listen 80;
        server_name _;

        root /usr/share/nginx/html;
        index index.html;

        location / {
            try_files $uri $uri/ /index.html;
        }

        location /api/ {
            proxy_pass http://${aws_instance.backend.private_ip}:5000;
            proxy_set_header Host $host;
            proxy_set_header X-Real-IP $remote_addr;
        }
    }
    NGINX

    systemctl enable nginx
    systemctl restart nginx
  EOF

  tags = {
    Name        = "${var.environment}-frontend-instance"
    Environment = var.environment
  }
}
