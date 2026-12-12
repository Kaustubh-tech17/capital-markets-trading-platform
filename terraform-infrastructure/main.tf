data "aws_availability_zones" "available" { state = "available" }
locals {
  azs = slice(data.aws_availability_zones.available.names, 0, 2)
  tags = { Project = var.project_name, Environment = var.environment, ManagedBy = "Terraform" }
}
resource "aws_vpc" "main" {
  cidr_block = var.vpc_cidr
  enable_dns_support = true
  enable_dns_hostnames = true
  tags = merge(local.tags, { Name = "${var.project_name}-vpc" })
}
resource "aws_internet_gateway" "igw" {
  vpc_id = aws_vpc.main.id
  tags = merge(local.tags, { Name = "${var.project_name}-igw" })
}
resource "aws_subnet" "public" {
  count = 2
  vpc_id = aws_vpc.main.id
  cidr_block = ["10.0.1.0/24", "10.0.2.0/24"][count.index]
  availability_zone = local.azs[count.index]
  map_public_ip_on_launch = true
  tags = merge(local.tags, {
    Name = "${var.project_name}-public-${count.index + 1}"
    Tier = "public"
    "kubernetes.io/role/elb" = "1"
    "kubernetes.io/cluster/${var.eks_cluster_name}" = var.create_eks ? "shared" : null
  })
}
resource "aws_subnet" "private" {
  count = 2
  vpc_id = aws_vpc.main.id
  cidr_block = ["10.0.11.0/24", "10.0.12.0/24"][count.index]
  availability_zone = local.azs[count.index]
  tags = merge(local.tags, {
    Name = "${var.project_name}-private-${count.index + 1}"
    Tier = "private"
    "kubernetes.io/role/internal-elb" = "1"
    "kubernetes.io/cluster/${var.eks_cluster_name}" = var.create_eks ? "shared" : null
  })
}
resource "aws_route_table" "public" {
  vpc_id = aws_vpc.main.id
  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.igw.id
  }
  tags = merge(local.tags, { Name = "${var.project_name}-public-rt" })
}
resource "aws_route_table_association" "public" {
  count = 2
  subnet_id = aws_subnet.public[count.index].id
  route_table_id = aws_route_table.public.id
}
resource "aws_route_table" "private" {
  count = 2
  vpc_id = aws_vpc.main.id
  tags = merge(local.tags, { Name = "${var.project_name}-private-rt-${count.index + 1}" })
}
resource "aws_route_table_association" "private" {
  count = 2
  subnet_id = aws_subnet.private[count.index].id
  route_table_id = aws_route_table.private[count.index].id
}
resource "aws_ecr_repository" "trading_service" {
  count = var.create_ecr ? 1 : 0
  name = "trading-service"
  image_tag_mutability = "IMMUTABLE"
  image_scanning_configuration { scan_on_push = true }
  encryption_configuration { encryption_type = "AES256" }
  tags = local.tags
}
resource "aws_ecr_lifecycle_policy" "trading_service" {
  count = var.create_ecr ? 1 : 0
  repository = aws_ecr_repository.trading_service[0].name
  policy = jsonencode({
    rules = [{
      rulePriority = 1
      description = "Keep the latest 20 images"
      selection = { tagStatus = "any", countType = "imageCountMoreThan", countNumber = 20 }
      action = { type = "expire" }
    }]
  })
}
resource "aws_iam_role" "eks_cluster" {
  count = var.create_eks ? 1 : 0
  name = "${var.eks_cluster_name}-cluster-role"
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{ Effect = "Allow", Principal = { Service = "eks.amazonaws.com" }, Action = "sts:AssumeRole" }]
  })
  tags = local.tags
}
resource "aws_iam_role_policy_attachment" "eks_cluster" {
  count = var.create_eks ? 1 : 0
  role = aws_iam_role.eks_cluster[0].name
  policy_arn = "arn:aws:iam::aws:policy/AmazonEKSClusterPolicy"
}
resource "aws_eks_cluster" "main" {
  count = var.create_eks ? 1 : 0
  name = var.eks_cluster_name
  role_arn = aws_iam_role.eks_cluster[0].arn
  version = var.eks_kubernetes_version
  vpc_config {
    subnet_ids = aws_subnet.public[*].id
    endpoint_private_access = true
    endpoint_public_access = true
  }
  depends_on = [aws_iam_role_policy_attachment.eks_cluster]
  tags = local.tags
}
resource "aws_iam_role" "eks_nodes" {
  count = var.create_eks ? 1 : 0
  name = "${var.eks_cluster_name}-nodes-role"
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{ Effect = "Allow", Principal = { Service = "ec2.amazonaws.com" }, Action = "sts:AssumeRole" }]
  })
  tags = local.tags
}
resource "aws_iam_role_policy_attachment" "worker_node" {
  count = var.create_eks ? 1 : 0
  role = aws_iam_role.eks_nodes[0].name
  policy_arn = "arn:aws:iam::aws:policy/AmazonEKSWorkerNodePolicy"
}
resource "aws_iam_role_policy_attachment" "cni" {
  count = var.create_eks ? 1 : 0
  role = aws_iam_role.eks_nodes[0].name
  policy_arn = "arn:aws:iam::aws:policy/AmazonEKS_CNI_Policy"
}
resource "aws_iam_role_policy_attachment" "ecr_read" {
  count = var.create_eks ? 1 : 0
  role = aws_iam_role.eks_nodes[0].name
  policy_arn = "arn:aws:iam::aws:policy/AmazonEC2ContainerRegistryReadOnly"
}
resource "aws_eks_node_group" "main" {
  count = var.create_eks ? 1 : 0
  cluster_name = aws_eks_cluster.main[0].name
  node_group_name = "${var.eks_cluster_name}-workers"
  node_role_arn = aws_iam_role.eks_nodes[0].arn
  subnet_ids = aws_subnet.public[*].id
  instance_types = var.node_instance_types
  scaling_config {
    desired_size = var.desired_nodes
    min_size = var.min_nodes
    max_size = var.max_nodes
  }
  depends_on = [
    aws_iam_role_policy_attachment.worker_node,
    aws_iam_role_policy_attachment.cni,
    aws_iam_role_policy_attachment.ecr_read
  ]
  tags = local.tags
}
