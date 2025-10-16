# Get latest Ubuntu AMI
data "aws_ami" "ubuntu" {
  most_recent = true
  owners      = ["099720109477"] # Canonical

  filter {
    name   = "name"
    values = ["ubuntu/images/hvm-ssd/ubuntu-jammy-22.04-amd64-server-*"]
  }

  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }
}

# Jenkins EC2 Instance
resource "aws_instance" "jenkins_ec2" {
  ami           = data.aws_ami.ubuntu.id
  instance_type = var.instance_type_jenkins
  key_name      = var.key_name

  vpc_security_group_ids = [var.jenkins_sg_id]
  subnet_id              = var.public_subnet_id

  tags = {
    Name = "jenkins-server"
  }

  user_data = <<-EOD
#!/bin/bash
sudo apt update -y
sudo apt install fontconfig openjdk-17-jre -y
java -version

sudo wget -O /usr/share/keyrings/jenkins-keyring.asc \
  https://pkg.jenkins.io/debian-stable/jenkins.io-2023.key

echo "deb [signed-by=/usr/share/keyrings/jenkins-keyring.asc]" \
  https://pkg.jenkins.io/debian-stable binary/ | sudo tee \
  /etc/apt/sources.list.d/jenkins.list > /dev/null

sudo apt-get update -y
sudo apt-get install jenkins -y

# Start Jenkins
sudo systemctl start jenkins
sudo systemctl enable jenkins

# Install Docker for Jenkins builds
sudo apt-get install docker.io -y
sudo usermod -aG docker jenkins
sudo systemctl restart jenkins
EOD
}

# Worker EC2 Instance
resource "aws_instance" "worker_ec2" {
  ami           = data.aws_ami.ubuntu.id
  instance_type = var.instance_type_worker
  key_name      = var.key_name

  vpc_security_group_ids = [var.worker_sg_id]
  subnet_id              = var.public_subnet_id

  tags = {
    Name = "worker-server"
  }

  user_data = <<-EOD
#!/bin/bash
sudo apt-get update -y

# Install Java
sudo apt-get install openjdk-17-jdk -y

# Install Docker
sudo apt-get install docker.io -y
sudo usermod -aG docker ubuntu
sudo chmod 777 /var/run/docker.sock

# Install AWS CLI
sudo apt-get install awscli -y

# Install kubectl
curl -LO "https://dl.k8s.io/release/$(curl -L -s https://dl.k8s.io/release/stable.txt)/bin/linux/amd64/kubectl"
sudo install -o root -g root -m 0755 kubectl /usr/local/bin/kubectl

# Install eksctl
curl --silent --location "https://github.com/weaveworks/eksctl/releases/latest/download/eksctl_$(uname -s)_amd64.tar.gz" | tar xz -C /tmp
sudo mv /tmp/eksctl /usr/local/bin

# Install Terraform
sudo apt-get update && sudo apt-get install -y gnupg software-properties-common
wget -O- https://apt.releases.hashicorp.com/gpg | sudo gpg --dearmor -o /usr/share/keyrings/hashicorp-archive-keyring.gpg
echo "deb [signed-by=/usr/share/keyrings/hashicorp-archive-keyring.gpg] https://apt.releases.hashicorp.com $(lsb_release -cs) main" | sudo tee /etc/apt/sources.list.d/hashicorp.list
sudo apt update && sudo apt-get install terraform -y

# Install Maven (for building Java apps)
sudo apt-get install maven -y

# Install Git
sudo apt-get install git -y
EOD
}
