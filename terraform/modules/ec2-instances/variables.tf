variable "instance_type_jenkins" {
  type    = string
  default = "t3.medium"
}

variable "instance_type_worker" {
  type    = string
  default = "t3.large"
}

variable "key_name" {
  type = string
}

variable "jenkins_sg_id" {
  type = string
}

variable "worker_sg_id" {
  type = string
}

variable "public_subnet_id" {
  type = string
}
