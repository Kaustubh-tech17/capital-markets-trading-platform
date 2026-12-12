output "vpc_id" { value = aws_vpc.main.id }
output "public_subnet_ids" { value = aws_subnet.public[*].id }
output "private_subnet_ids" { value = aws_subnet.private[*].id }
output "ecr_repository_url" { value = var.create_ecr ? aws_ecr_repository.trading_service[0].repository_url : null }
output "eks_cluster_name" { value = var.create_eks ? aws_eks_cluster.main[0].name : null }
output "eks_update_kubeconfig_command" {
  value = var.create_eks ? "aws eks update-kubeconfig --region ${var.aws_region} --name ${aws_eks_cluster.main[0].name}" : null
}
