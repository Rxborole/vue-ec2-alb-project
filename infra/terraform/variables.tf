variable "region" {
  description = "AWS region"
  type        = string
  default     = "ap-south-1"
}

variable "key_name" {
  description = "Existing EC2 key pair name for SSH"
  type        = string
}

variable "allowed_ssh_cidr" {
  description = "CIDR allowed to SSH to instances"
  type        = string
  default     = "0.0.0.0/0"
}

variable "repo_url" {
  description = "Git repo URL that EC2 will clone on boot"
  type        = string
  default     = "https://github.com/your-username/vue-ec2-alb-project.git"
}
