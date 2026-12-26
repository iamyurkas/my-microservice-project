terraform {
  required_version = ">= 1.10.0, < 2.0.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }
}

provider "aws" {
  region  = var.aws_region
  profile = var.admin_profile
}

data "aws_caller_identity" "current" {}

data "aws_iam_policy_document" "rds" {
  statement {
    sid    = "RDSReadAccess"
    effect = "Allow"

    actions = [
      "rds:Describe*",
      "rds:ListTagsForResource"
    ]

    resources = ["*"]
  }

  statement {
    sid    = "RDSResourceManagement"
    effect = "Allow"

    actions = [
      "rds:CreateDBInstance",
      "rds:ModifyDBInstance",
      "rds:DeleteDBInstance",
      "rds:CreateDBCluster",
      "rds:ModifyDBCluster",
      "rds:DeleteDBCluster",
      "rds:CreateDBSubnetGroup",
      "rds:ModifyDBSubnetGroup",
      "rds:DeleteDBSubnetGroup",
      "rds:CreateDBParameterGroup",
      "rds:ModifyDBParameterGroup",
      "rds:ResetDBParameterGroup",
      "rds:DeleteDBParameterGroup",
      "rds:CreateDBClusterParameterGroup",
      "rds:ModifyDBClusterParameterGroup",
      "rds:ResetDBClusterParameterGroup",
      "rds:DeleteDBClusterParameterGroup",
      "rds:CreateDBSnapshot",
      "rds:DeleteDBSnapshot",
      "rds:CreateDBClusterSnapshot",
      "rds:DeleteDBClusterSnapshot",
      "rds:AddTagsToResource",
      "rds:RemoveTagsFromResource"
    ]

    resources = [
      for resource_type in [
        "db",
        "cluster",
        "subgrp",
        "pg",
        "cluster-pg",
        "snapshot",
        "cluster-snapshot"
      ] :
      "arn:aws:rds:${var.aws_region}:${data.aws_caller_identity.current.account_id}:${resource_type}:${var.resource_prefix}-*"
    ]
  }

  statement {
    sid    = "SecretsManagerIntegration"
    effect = "Allow"

    actions = [
      "secretsmanager:CreateSecret",
      "secretsmanager:TagResource",
      "secretsmanager:DescribeSecret",
      "secretsmanager:RotateSecret"
    ]

    resources = [
      "arn:aws:secretsmanager:${var.aws_region}:${data.aws_caller_identity.current.account_id}:secret:rds!*"
    ]
  }

  dynamic "statement" {
    for_each = var.database_secret_arn == null ? [] : [var.database_secret_arn]

    content {
      sid       = "ReadApplicationDatabaseSecret"
      effect    = "Allow"
      actions   = ["secretsmanager:GetSecretValue"]
      resources = [statement.value]
    }
  }

  statement {
    sid    = "KMSReadAccess"
    effect = "Allow"

    actions = [
      "kms:DescribeKey"
    ]

    resources = ["*"]
  }

  statement {
    sid    = "RDSServiceLinkedRole"
    effect = "Allow"

    actions = [
      "iam:CreateServiceLinkedRole"
    ]

    resources = [
      "arn:aws:iam::${data.aws_caller_identity.current.account_id}:role/aws-service-role/rds.amazonaws.com/*"
    ]

    condition {
      test     = "StringEquals"
      variable = "iam:AWSServiceName"
      values   = ["rds.amazonaws.com"]
    }
  }
}

resource "aws_iam_group_policy" "rds" {
  name   = "${var.resource_prefix}-terraform"
  group  = var.iam_group_name
  policy = data.aws_iam_policy_document.rds.json
}
