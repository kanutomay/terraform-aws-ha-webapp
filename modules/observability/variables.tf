# Variables for observability module
variable "project" {
  description = "The project name"
  type        = string
}
variable "environment" {
  description = "The environment name (e.g., dev, staging, prod)"
  type        = string
  validation {
    condition     = contains(["dev", "staging", "prod"], var.environment)
    error_message = "The environment must be either 'dev', 'staging', or 'prod'."
  }
}
variable "notification_recipients" {
  description = "SNS subscription recipients indexed by logical name"
  type        = map(string)
  sensitive   = true
  validation {
    condition     = length(var.notification_recipients) > 0
    error_message = "The notification_recipients must contain at least one recipient."
  }
  validation {
    condition     = alltrue([for email in var.notification_recipients : can(regex(".+@.+\\..+", email))])
    error_message = "All entries in notification_recipients must be valid email addresses."
  }
  validation {
    condition = alltrue([
      for email in values(var.notification_recipients) :
      !strcontains(lower(email), "@example")
    ])
    error_message = "The notification_recipients must not use an '@example' placeholder address."
  }
}
variable "vpc_id" {
  description = "The ID of the VPC for which to create flow logs"
  type        = string
}
variable "asg_name" {
  description = "The name of the Auto Scaling Group"
  type        = string
}
variable "asg_min_size" {
  description = "Minimum number of healthy ALB targets"
  type        = number
}
variable "alb_dns_name" {
  description = "Public DNS name of the ALB to monitor externally"
  type        = string
}
variable "alb_arn_suffix" {
  description = "The ARN suffix of the ALB"
  type        = string
}
variable "alb_target_group_arn_suffix" {
  description = "The ARN suffix of the ALB target group"
  type        = string
}
