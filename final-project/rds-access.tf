resource "aws_vpc_security_group_ingress_rule" "rds_from_eks" {
  security_group_id            = module.rds.security_group_id
  referenced_security_group_id = module.eks.cluster_security_group_id

  description = "Allow database connections from EKS worker nodes"
  ip_protocol = "tcp"
  from_port   = module.rds.port
  to_port     = module.rds.port
}
