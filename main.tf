# Creation of Workstation EC2 Instance
resource "aws_instance" "workstation" {
  ami                       = local.ami_id
  instance_type             = "t3.micro"
  vpc_security_group_ids    = [aws_security_group.workstation.id]
  user_data                 = templatefile("workstation.sh", {
    aws_access_key = var.aws_access_key
    aws_secret_key = var.aws_secret_key
  })

  # Extending the storage
  root_block_device {
    volume_size = 50
    volume_type = "gp3"
    # Elastic Block Store (EBS) volume tags
    tags = merge(
      {
          Name = "${var.project}-${var.environment}-workstation"
      },
    local.common_tags
    )
  }

  # roboshop-dev-workstation
  tags = merge(
    {
        Name = "${var.project}-${var.environment}-workstation"
    },
    local.common_tags
  )
}

# Deletion of Cluster
resource "terraform_data" "cluster_destroy" {
  input = {
    host     = aws_instance.workstation.public_ip
    password = var.ssh_password
  }

  provisioner "remote-exec" {
    when = destroy
    inline = [
      "eksctl delete cluster -f /home/ec2-user/eksctl/eks.yaml --wait"
    ]
    connection {
      type     = "ssh"
      host     = self.input.host
      user     = "ec2-user"
      password = self.input.password
    }
  }
}

# Creaion of Security Group
resource "aws_security_group" "workstation" {
  name        = "allow-all-workstation"     # this is for AWS account   # "workstation" is for terraform reference
  description = "Allow TLS inbound traffic and all outbound traffic"

  egress {
    from_port        = 0      # egress=outbound
    to_port          = 0
    protocol         = "-1"
    cidr_blocks      = ["0.0.0.0/0"]
    ipv6_cidr_blocks = ["::/0"]
  }

  ingress {
    from_port        = 0      # ingress=inbound
    to_port          = 0
    protocol         = "-1"
    cidr_blocks      = ["0.0.0.0/0"]
    ipv6_cidr_blocks = ["::/0"]
  }

  tags = {
    Name = "allow-all-workstation"
  }

  # Terraform Lifecycle --> Lifecycle block is a meta-argument used inside a resource to control how Terraform manages that resource during creation, updates, and deletion.
  lifecycle {
    create_before_destroy = true
  }
}