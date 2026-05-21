output "alb_dns_name" {
  description = "ALB DNS name."
  value       = aws_lb.this.dns_name
}

output "target_group_arn" {
  description = "WordPress target group ARN."
  value       = aws_lb_target_group.wordpress.arn
}

