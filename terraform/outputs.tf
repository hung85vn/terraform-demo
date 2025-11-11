output "frontend_domain" {
  value       = aws_cloudfront_distribution.frontend.domain_name
  description = "CloudFront domain for frontend"
}

output "frontend_url" {
  value       = "https://${var.domain_name}"
  description = "Primary frontend URL"
}

output "api_domain" {
  value       = aws_cloudfront_distribution.api.domain_name
  description = "CloudFront domain for API"
}

output "api_url" {
  value       = "https://api.${var.domain_name}"
  description = "Primary API URL"
}

output "alb_dns" {
  value       = aws_lb.app.dns_name
  description = "ALB DNS name"
}

output "rds_endpoint" {
  value       = aws_db_instance.mysql.address
  description = "RDS endpoint"
}

output "rds_proxy_endpoint" {
  value       = aws_db_proxy.proxy.endpoint
  description = "RDS Proxy endpoint for app to use"
}

