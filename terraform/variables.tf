variable "project" {
  description = "Project name prefix for resource naming"
  type        = string
}

variable "region" {
  description = "AWS region for regional resources"
  type        = string
  default     = "ap-southeast-1"
}

variable "domain_name" {
  description = "Root domain managed in Route53 (e.g., example.com)"
  type        = string
}


variable "vpc_cidr" {
  description = "CIDR for the VPC"
  type        = string
  default     = "10.0.0.0/16"
}

variable "public_subnets" {
  description = "Public subnets CIDRs"
  type        = list(string)
  default     = ["10.0.0.0/24", "10.0.1.0/24"]
}

variable "private_subnets" {
  description = "Private subnets CIDRs"
  type        = list(string)
  default     = ["10.0.10.0/24", "10.0.11.0/24"]
}

variable "backend_instance_type" {
  description = "EC2 instance type for backend ASG"
  type        = string
  default     = "t3.micro"
}

variable "backend_ami_id" {
  description = "AMI ID for backend instances (pre-baked app or bootstrap script)"
  type        = string
  default     = ""
}

variable "custom_ami_id" {
  description = "Custom AMI ID with Docker pre-installed (recommended for production)"
  type        = string
  default     = ""
}

variable "backend_port" {
  description = "Application port on backend instances"
  type        = number
  default     = 3000
}

variable "desired_capacity" {
  description = "Desired instance count for ASG"
  type        = number
  default     = 2
}

variable "min_size" {
  description = "Min size for ASG"
  type        = number
  default     = 1
}

variable "max_size" {
  description = "Max size for ASG"
  type        = number
  default     = 4
}

variable "db_username" {
  description = "Master username for the MySQL DB"
  type        = string
  default     = "appuser"
}

variable "db_instance_class" {
  description = "RDS instance class"
  type        = string
  default     = "db.t3.micro"
}

variable "db_allocated_storage" {
  description = "RDS storage (GiB)"
  type        = number
  default     = 20
}

variable "db_multi_az" {
  description = "Enable Multi-AZ for RDS"
  type        = bool
  default     = false
}

variable "db_engine_version" {
  description = "MySQL engine version for RDS"
  type        = string
  default     = "8.0"
}

variable "db_skip_final_snapshot" {
  description = "Skip final snapshot on RDS deletion"
  type        = bool
  default     = true
}

variable "db_deletion_protection" {
  description = "Enable deletion protection for RDS"
  type        = bool
  default     = false
}

variable "enable_nat_gateway" {
  description = "Create a single NAT Gateway for private subnets"
  type        = bool
  default     = true
}

variable "multi_az_nat" {
  description = "Create NAT Gateway in each AZ"
  type        = bool
  default     = false
}

variable "frontend_bucket_name" {
  description = "S3 bucket name for frontend artifacts"
  type        = string
}

variable "backend_docker_image" {
  description = "Docker image for backend"
  type        = string
  default     = "nginx:latest"
}

variable "backend_env_vars" {
  description = "Environment variables for backend"
  type        = map(string)
  default     = {}
}

variable "alarm_email" {
  description = "Email address to subscribe to CloudWatch alarms (optional)"
  type        = string
  default     = ""
}
