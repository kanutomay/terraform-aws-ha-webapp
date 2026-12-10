# Data sources for the GitHub OIDC bootstrap module

## Get the current AWS caller identity
data "aws_caller_identity" "current" {}

## Get the current AWS region
data "aws_region" "current" {}

## Create IAM trust policy document for GitHub Actions OIDC assume role
data "aws_iam_policy_document" "github_oidc_assume_role" {
  statement {
    sid     = "GitHubActionsOIDC"
    actions = ["sts:AssumeRoleWithWebIdentity"]
    effect  = "Allow"
    principals {
      type        = "Federated"
      identifiers = [aws_iam_openid_connect_provider.github.arn]
    }
    condition {
      test     = "StringEquals"
      variable = "token.actions.githubusercontent.com:aud"
      values   = ["sts.amazonaws.com"]
    }
    condition {
      test     = "StringEquals"
      variable = "token.actions.githubusercontent.com:sub"
      values   = ["${var.github_repo_sub_claim_prefix}:pull_request"]
      # Use this line for environment-specific GitHub OIDC sub claim
      # values   = ["repo:${var.github_repo}:environment:${var.github_environment}"]
    }
  }
}

### List the Terraform state bucket, read the Terraform state file, and manage the Terraform lock file
data "aws_iam_policy_document" "terraform_state_plan" {
  statement {
    sid    = "ListTerraformStateBucket"
    effect = "Allow"
    actions = [
      "s3:ListBucket"
    ]
    resources = [
      "arn:aws:s3:::${var.application_terraform_state_bucket}"
    ]
    condition {
      test     = "StringLike"
      variable = "s3:prefix"
      values   = ["${var.application_terraform_state_key}*"]
    }
  }

  statement {
    sid    = "ReadOnlyTerraformState"
    effect = "Allow"
    actions = [
      "s3:GetObject"
    ]
    resources = [
      "arn:aws:s3:::${var.application_terraform_state_bucket}/${var.application_terraform_state_key}"
    ]
  }

  statement {
    sid    = "ReadWriteDeleteTerraformLockFile"
    effect = "Allow"
    actions = [
      "s3:GetObject",
      "s3:PutObject",
      "s3:DeleteObject"
    ]
    resources = [
      "arn:aws:s3:::${var.application_terraform_state_bucket}/${var.application_terraform_state_key}.tflock"
    ]
  }

}

## Create IAM policy document for terraform plan on network module (VPC, Subnets, IGW, NAT, Route Tables)
### Base policies: 'AmazonVPCReadOnlyAccess'
# ///
# Resources
# Name	Type
# aws_internet_gateway.this	resource
# aws_nat_gateway.this	resource
# aws_route_table.private	resource
# aws_route_table.public	resource
# aws_route_table_association.private	resource
# aws_route_table_association.public	resource
# aws_subnet.private	resource
# aws_subnet.public	resource
# aws_vpc.this	resource
# aws_vpc_endpoint.s3	resource
# aws_vpc_endpoint_route_table_association.s3_private	resource
# ///
data "aws_iam_policy_document" "tfplan_network_module" {
  statement {
    sid    = "Statement1"
    effect = "Allow"
    actions = [
      "ec2:DescribeVpcs",
      "ec2:DescribeVpcAttribute",
      "ec2:DescribeVpcEndpoints",
      "ec2:DescribeSubnets",
      "ec2:DescribeInternetGateways",
      "ec2:DescribeNatGateways",
      "ec2:DescribeRouteTables",
      "ec2:DescribeSecurityGroups",
      "ec2:DescribeSecurityGroupRules",
      "ec2:DescribeTags",
      "ec2:DescribeNetworkAcls",
      "ec2:GetSecurityGroupsForVpc",
      "ec2:DescribeAvailabilityZones",
      "ec2:DescribePrefixLists"
    ]
    resources = ["*"]
  }
}

## Create IAM policy document for terraform plan on alb module (ALB, S3, SG, WAF)
### Base Policies: 'ElasticLoadBalancingReadOnly', 'AWSWAFReadOnlyAccess', 'AmazonS3ReadOnlyAccess', 'AmazonEC2ReadOnlyAccess'
# ///
# Resources
# Name	Type
# aws_lb.this	resource
# aws_lb_listener.this	resource
# aws_lb_target_group.this	resource
# aws_s3_bucket.logs	resource
# aws_s3_bucket_lifecycle_configuration.logs	resource
# aws_s3_bucket_policy.alb_access_logs	resource
# aws_s3_bucket_public_access_block.logs	resource
# aws_s3_bucket_server_side_encryption_configuration.logs	resource
# aws_security_group.this	resource
# aws_vpc_security_group_egress_rule.http_to_vpc	resource
# aws_vpc_security_group_ingress_rule.http_in	resource
# aws_wafv2_web_acl.this	resource
# aws_wafv2_web_acl_association.this	resource
# ///
data "aws_iam_policy_document" "tfplan_alb_module" {
  statement {
    sid    = "Statement1"
    effect = "Allow"
    actions = [
      "elasticloadbalancing:Describe*",
      "elasticloadbalancing:Get*",
      "ec2:DescribeInstances",
      "ec2:DescribeClassicLinkInstances",
      "ec2:DescribeSecurityGroups",
      "ec2:DescribeSecurityGroupRules",
      "arc-zonal-shift:ListManagedResources",
      "arc-zonal-shift:ListZonalShifts",
      "wafv2:CheckCapacity",
      "wafv2:ListWebACLs"
    ]
    resources = ["*"]
  }
  statement {
    sid    = "Statement2"
    effect = "Allow"
    actions = [
      "arc-zonal-shift:GetManagedResource"
    ]
    resources = [
      "arn:aws:elasticloadbalancing:*:*:loadbalancer/*"
    ]
  }
  statement {
    sid    = "Statement3"
    effect = "Allow"
    actions = [
      "s3:Get*",
      "s3:List*",
      "s3:Describe*",
    ]
    resources = [
      "arn:aws:s3:::${var.project}-*-alb-access-logs"
    ]
  }
  statement {
    sid    = "Statement4"
    effect = "Allow"
    actions = [
      "wafv2:GetWebACLForResource"
    ]
    resources = [
      "arn:aws:elasticloadbalancing:*:*:loadbalancer/app/*-alb/*",
      "arn:aws:wafv2:*:*:regional/webacl/*/*"
    ]
  }
  statement {
    sid    = "Statement5"
    effect = "Allow"
    actions = [
      "wafv2:GetWebACL",
      "wafv2:ListTagsForResource"
    ]
    resources = [
      "arn:aws:wafv2:*:*:regional/webacl/*-alb-waf/*"
    ]
  }

}

## Create IAM policy document for terraform plan on compute module (ASG, EC2, SG, VPC)
# ///
# Resources
# Name	Type
# aws_autoscaling_group.this	resource
# aws_autoscaling_policy.this	resource
# aws_iam_instance_profile.this	resource
# aws_iam_role.this	resource
# aws_iam_role_policy_attachment.this	resource
# aws_launch_template.this	resource
# aws_security_group.this	resource
# aws_vpc_security_group_egress_rule.all_out	resource
# aws_vpc_security_group_ingress_rule.http_from_alb	resource
# ///
data "aws_iam_policy_document" "tfplan_compute_module" {
  statement {
    sid    = "Statement1"
    effect = "Allow"
    actions = [
      "ec2:DescribeImages",
      "ec2:DescribeInstanceTypeOfferings",
      "ec2:DescribeInstanceTypes",
      "ec2:DescribeLaunchTemplates",
      "ec2:DescribeLaunchTemplateVersions",
      "ec2:DescribeSecurityGroups",
      "ec2:DescribeSecurityGroupRules",
      "autoscaling:Describe*",
      "elasticloadbalancing:Describe*",
      "iam:ListInstanceProfiles",
      "iam:GetInstanceProfile",
      "iam:ListRoles",
      "iam:GetRole",
      "iam:ListRolePolicies",
      "iam:GetRolePolicy",
      "iam:ListAttachedRolePolicies",
      "iam:ListRoleTags",
      "iam:ListInstanceProfileTags"
    ]
    resources = ["*"]
  }
}

## Create IAM policy document for terraform plan on observability module (CloudWatch dashboard, CloudWatch metric alarms, Flow Logs, Route 53 health checks, S3, SNS)
# ///
# Resources
# Name	Type
# aws_cloudwatch_dashboard.this	resource
# aws_cloudwatch_metric_alarm.alb_5xx_errors	resource
# aws_cloudwatch_metric_alarm.alb_targets	resource
# aws_cloudwatch_metric_alarm.external_availability	resource
# aws_cloudwatch_metric_alarm.high_cpu	resource
# aws_cloudwatch_metric_alarm.low_healthy_targets	resource
# aws_cloudwatch_metric_alarm.target_5xx_errors	resource
# aws_flow_log.vpc	resource
# aws_route53_health_check.alb	resource
# aws_s3_bucket.logs	resource
# aws_s3_bucket_lifecycle_configuration.logs	resource
# aws_s3_bucket_policy.vpc_flow_logs	resource
# aws_s3_bucket_public_access_block.logs	resource
# aws_s3_bucket_server_side_encryption_configuration.logs	resource
# aws_sns_topic.route53	resource
# aws_sns_topic.this	resource
# aws_sns_topic_subscription.route53	resource
# aws_sns_topic_subscription.this	resource
# ///
data "aws_iam_policy_document" "tfplan_observability_module" {
  statement {
    sid    = "ReadProjectCloudWatchAlarms"
    effect = "Allow"

    actions = [
      "cloudwatch:DescribeAlarms",
      "cloudwatch:ListTagsForResource"
    ]

    resources = [
      "arn:aws:cloudwatch:*:${data.aws_caller_identity.current.account_id}:alarm:${var.project}-*-alarm"
    ]
  }

  statement {
    sid    = "ReadProjectCloudWatchDashboard"
    effect = "Allow"

    actions = [
      "cloudwatch:GetDashboard",
      "cloudwatch:ListTagsForResource"
    ]

    resources = [
      "arn:aws:cloudwatch::${data.aws_caller_identity.current.account_id}:dashboard/${var.project}-*-observability-dashboard"
    ]
  }
  statement {
    sid    = "Statement1"
    effect = "Allow"
    actions = [
      "ec2:DescribeFlowLogs",
      "sns:ListSubscriptions",
      "sns:ListSubscriptionsByTopic",
      "sns:GetTopicAttributes",
      "sns:GetSubscriptionAttributes"
    ]
    resources = ["*"]
  }
  statement {
    sid    = "Statement2"
    effect = "Allow"
    actions = [
      "s3:ListBucket",
      "s3:GetBucketLocation",
      "s3:GetBucketPolicy",
      "s3:GetBucketAcl",
      "s3:GetBucketCORS",
      "s3:GetBucketWebsite",
      "s3:GetBucketVersioning",
      "s3:GetAccelerateConfiguration",
      "s3:GetBucketRequestPayment",
      "s3:GetBucketLogging",
      "s3:GetLifecycleConfiguration",
      "s3:GetReplicationConfiguration",
      "s3:GetEncryptionConfiguration",
      "s3:GetBucketObjectLockConfiguration",
      "s3:GetBucketPublicAccessBlock",
      "s3:GetBucketTagging",
      "s3:ListTagsForResource"
    ]
    resources = [
      "arn:aws:s3:::${var.project}-*-flowlogs"
    ]
  }
  statement {
    sid    = "Statement3"
    effect = "Allow"
    actions = [
      "route53:ListHealthChecks",
      "route53:GetHealthCheck",
      "route53:GetHealthCheckStatus"
    ]
    resources = ["*"]
  }
  statement {
    sid    = "Statement4"
    effect = "Allow"
    actions = [
      "sns:ListTagsForResource"
    ]
    resources = [
      "arn:aws:sns:*:*:*-observability-topic"
    ]
  }
  statement {
    sid    = "Statement5"
    effect = "Allow"
    actions = [
      "route53:ListTagsForResource"
    ]
    resources = [
      "arn:aws:route53:::healthcheck/*"
    ]
  }
}
