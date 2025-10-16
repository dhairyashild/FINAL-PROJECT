variable "aws_region" {
  description = "AWS region where resources will be created"
  type        = string
  default     = "ap-south-1"
}

variable "environment" {
  description = "Environment name"
  type        = string
  default     = "dev"
}

variable "cluster_name" {
  description = "Name of the EKS cluster"
  type        = string
  default     = "spring-boot-cluster"
}

variable "vpc_name" {
  description = "Name of the VPC"
  type        = string
  default     = "spring-boot-vpc"
}
