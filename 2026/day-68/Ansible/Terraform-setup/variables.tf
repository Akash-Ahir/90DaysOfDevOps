variable "aws_region" {
        description = "AWS region for infrastructure"
        type = string
        default = "ap-south-1"
        }

variable "instance_type" {
        description = "EC2 instance type"
        type = string
        default = "t3.micro"
  }

variable "key_name" {
        description = "SSH key pair name"
        type = string
        default = "terra-ansible-key"
        }

variable "public_key_path" {
  description = "Path to the SSH public key on Terraform machine"
  type        = string
  default     = "./terra-key-ansible.pub"
}

variable "volume_size" {
        description = "Root volume size in GB"
        type = number
        default = 10
        }

variable "ssh_key_path" {
        description = "path to SSh private key on the ansible control node"
        type = string 
        default = "~/keys/terra-key-ansible"
        }

variable "instances" {
        description = "Map of instance name to AMI IDs, SSH users, and OS family"
        type = map(object({
        ami = string
        user = string
        os_family = string
        instance_type = string
  }))

#bydefault value to be put in variables 

default = {
        "cotrol-node-ubuntu" = {
        ami                     = "ami-0cd977c8141478382"
        user            = "ubuntu"
        os_family     = "ubuntu"
        instance_type   =       "t3.micro"

  }


  "web server" = {
    ami = "ami-0cd977c8141478382"
    user  = "ubuuntu"
    os_family = "ubuntu"
    instance_type = "t3.micro"
  }

  "app server" = {
    ami = "ami-0cd977c8141478382"
    user = "ec2-user"
    os_family = "redhat"
    instance_type = "t3.micro"
  }

  "db server" = {
    ami = "ami-0cd977c8141478382"
    user = "ec2-user"
    os_family = "amazon"
    instance_type = "t3.micro"
  }

}
}

