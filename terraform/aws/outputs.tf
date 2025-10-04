# Outputs for PostgreSQL on AWS EKS

output "cluster_name" {
  description = "Name of the EKS cluster"
  value       = aws_eks_cluster.postgresql_cluster.name
}

output "cluster_arn" {
  description = "ARN of the EKS cluster"
  value       = aws_eks_cluster.postgresql_cluster.arn
}

output "cluster_endpoint" {
  description = "Endpoint for EKS cluster"
  value       = aws_eks_cluster.postgresql_cluster.endpoint
}

output "cluster_security_group_id" {
  description = "Security group ID for EKS cluster"
  value       = aws_eks_cluster.postgresql_cluster.vpc_config[0].cluster_security_group_id
}

output "cluster_certificate_authority_data" {
  description = "Certificate authority data for EKS cluster"
  value       = aws_eks_cluster.postgresql_cluster.certificate_authority[0].data
  sensitive   = true
}

output "cluster_oidc_issuer_url" {
  description = "OIDC issuer URL for EKS cluster"
  value       = aws_eks_cluster.postgresql_cluster.identity[0].oidc[0].issuer
}

output "node_group_arn" {
  description = "ARN of the EKS node group"
  value       = aws_eks_node_group.postgresql_nodes.arn
}

output "node_group_status" {
  description = "Status of the EKS node group"
  value       = aws_eks_node_group.postgresql_nodes.status
}

output "vpc_id" {
  description = "ID of the VPC"
  value       = aws_vpc.postgresql_vpc.id
}

output "vpc_cidr_block" {
  description = "CIDR block of the VPC"
  value       = aws_vpc.postgresql_vpc.cidr_block
}

output "public_subnet_ids" {
  description = "IDs of the public subnets"
  value       = aws_subnet.postgresql_public_subnets[*].id
}

output "private_subnet_ids" {
  description = "IDs of the private subnets"
  value       = aws_subnet.postgresql_private_subnets[*].id
}

output "internet_gateway_id" {
  description = "ID of the internet gateway"
  value       = aws_internet_gateway.postgresql_igw.id
}

output "nat_gateway_ids" {
  description = "IDs of the NAT gateways"
  value       = aws_nat_gateway.postgresql_nat_gw[*].id
}

output "ecr_repository_url" {
  description = "URL of the ECR repository for PostgreSQL"
  value       = aws_ecr_repository.postgresql_repo.repository_url
}

output "ecr_replica_repository_url" {
  description = "URL of the ECR repository for PostgreSQL Replica"
  value       = aws_ecr_repository.postgresql_replica_repo.repository_url
}

output "s3_bucket_name" {
  description = "Name of the S3 bucket for PostgreSQL backups"
  value       = aws_s3_bucket.postgresql_backups.bucket
}

output "s3_bucket_arn" {
  description = "ARN of the S3 bucket for PostgreSQL backups"
  value       = aws_s3_bucket.postgresql_backups.arn
}

output "rds_endpoint" {
  description = "Endpoint of the RDS PostgreSQL instance"
  value       = var.create_rds ? aws_db_instance.postgresql_rds[0].endpoint : null
}

output "rds_port" {
  description = "Port of the RDS PostgreSQL instance"
  value       = var.create_rds ? aws_db_instance.postgresql_rds[0].port : null
}

output "rds_arn" {
  description = "ARN of the RDS PostgreSQL instance"
  value       = var.create_rds ? aws_db_instance.postgresql_rds[0].arn : null
}

output "cloudwatch_log_group_name" {
  description = "Name of the CloudWatch log group"
  value       = aws_cloudwatch_log_group.postgresql_cluster_logs.name
}

output "cloudwatch_log_group_arn" {
  description = "ARN of the CloudWatch log group"
  value       = aws_cloudwatch_log_group.postgresql_cluster_logs.arn
}

# Connection information
output "kubectl_config" {
  description = "kubectl config command"
  value       = "aws eks update-kubeconfig --region ${var.aws_region} --name ${aws_eks_cluster.postgresql_cluster.name}"
}

output "helm_repository_add" {
  description = "Helm repository add command"
  value       = "helm repo add bitnami https://charts.bitnami.com/bitnami"
}

output "helm_install_postgresql" {
  description = "Helm install PostgreSQL command"
  value       = "helm install postgresql bitnami/postgresql --namespace postgresql --create-namespace"
}

# Monitoring information
output "cloudwatch_dashboard_url" {
  description = "URL for CloudWatch dashboard"
  value       = "https://${var.aws_region}.console.aws.amazon.com/cloudwatch/home?region=${var.aws_region}#dashboards:"
}

output "eks_console_url" {
  description = "URL for EKS console"
  value       = "https://${var.aws_region}.console.aws.amazon.com/eks/home?region=${var.aws_region}#/clusters/${aws_eks_cluster.postgresql_cluster.name}"
}

# Security information
output "cluster_role_arn" {
  description = "ARN of the EKS cluster role"
  value       = aws_iam_role.postgresql_cluster_role.arn
}

output "node_role_arn" {
  description = "ARN of the EKS node role"
  value       = aws_iam_role.postgresql_node_role.arn
}

# Network information
output "public_subnet_cidrs" {
  description = "CIDR blocks of the public subnets"
  value       = aws_subnet.postgresql_public_subnets[*].cidr_block
}

output "private_subnet_cidrs" {
  description = "CIDR blocks of the private subnets"
  value       = aws_subnet.postgresql_private_subnets[*].cidr_block
}

output "availability_zones" {
  description = "Availability zones used"
  value       = aws_subnet.postgresql_private_subnets[*].availability_zone
}

# Cost optimization
output "estimated_monthly_cost" {
  description = "Estimated monthly cost (USD)"
  value       = "~$100-300 (depending on usage and instance types)"
}

# Backup information
output "backup_s3_bucket" {
  description = "S3 bucket for backups"
  value       = aws_s3_bucket.postgresql_backups.bucket
}

output "backup_schedule" {
  description = "Backup schedule"
  value       = var.backup_schedule
}

# Auto scaling information
output "autoscaling_enabled" {
  description = "Whether auto scaling is enabled"
  value       = var.enable_autoscaling
}

output "min_replicas" {
  description = "Minimum number of replicas"
  value       = var.min_replicas
}

output "max_replicas" {
  description = "Maximum number of replicas"
  value       = var.max_replicas
}

# High Availability information
output "ha_enabled" {
  description = "Whether high availability is enabled"
  value       = var.enable_ha
}

output "ha_replicas" {
  description = "Number of HA replicas"
  value       = var.ha_replicas
}

# Performance information
output "postgresql_config" {
  description = "PostgreSQL configuration"
  value = {
    shared_buffers         = var.postgresql_shared_buffers
    effective_cache_size   = var.postgresql_effective_cache_size
    work_mem              = var.postgresql_work_mem
    maintenance_work_mem   = var.postgresql_maintenance_work_mem
    max_connections        = var.postgresql_max_connections
    connection_timeout     = var.postgresql_connection_timeout
  }
}

# Database connection information
output "database_connection_info" {
  description = "Database connection information"
  value = {
    host     = var.create_rds ? aws_db_instance.postgresql_rds[0].endpoint : "postgresql-cluster-master.postgresql.svc.cluster.local"
    port     = var.create_rds ? aws_db_instance.postgresql_rds[0].port : 5432
    database = var.create_rds ? aws_db_instance.postgresql_rds[0].db_name : "postgres"
    username = var.create_rds ? aws_db_instance.postgresql_rds[0].username : "postgres"
  }
  sensitive = true
}
