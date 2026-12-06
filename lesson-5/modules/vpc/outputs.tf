output "vpc_id" {
  description = "VPC identifier."
  value       = aws_vpc.main.id
}

output "public_subnet_ids" {
  description = "IDs of the three public subnets."
  value       = aws_subnet.public[*].id
}

output "private_subnet_ids" {
  description = "IDs of the three private subnets."
  value       = aws_subnet.private[*].id
}

output "internet_gateway_id" {
  description = "Internet Gateway identifier."
  value       = aws_internet_gateway.main.id
}

output "nat_gateway_id" {
  description = "NAT Gateway identifier."
  value       = aws_nat_gateway.main.id
}
