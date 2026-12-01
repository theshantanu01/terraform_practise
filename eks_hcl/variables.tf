variable "region" {
  type    = string
  default = "ap-south-1"
}

variable "cluster_name" {
  type    = string
  default = "my-eks-cluster"
}

variable "cluster_version" {
  type    = string
  default = "1.31"
}

# At least 2 subnets in 2 different AZs of your existing VPC
variable "subnet_ids" {
  type        = list(string)
  description = "Existing subnet IDs for the EKS cluster and nodes"
}

variable "node_instance_type" {
  type    = string
  default = "c7i-flex.large"
}