variable "aws_region" { type = string, default = "ap-south-1" }
variable "project_name" { type = string, default = "capital-markets" }
variable "vpc_cidr" { type = string, default = "10.0.0.0/16" }
variable "environment" { type = string, default = "dev" }
variable "eks_cluster_name" { type = string, default = "capital-markets-eks" }
variable "eks_kubernetes_version" { type = string, default = "1.35" }
variable "create_eks" {
  description = "EKS is billable. Keep false until you intentionally start a cloud deployment."
  type = bool
  default = false
}
variable "create_ecr" { type = bool, default = true }
variable "node_instance_types" { type = list(string), default = ["t3.medium"] }
variable "desired_nodes" { type = number, default = 2 }
variable "min_nodes" { type = number, default = 1 }
variable "max_nodes" { type = number, default = 3 }

variable "eks_public_access_cidrs" {
  description = "Public CIDRs allowed to reach the EKS Kubernetes API. Set this to your trusted admin public IP /32 before enabling EKS."
  type        = list(string)
  default     = ["127.0.0.1/32"]
}
