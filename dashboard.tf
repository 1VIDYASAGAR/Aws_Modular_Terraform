resource "aws_cloudwatch_dashboard" "this" {
  dashboard_name = "${local.name}-overview"

  dashboard_body = jsonencode({
    widgets = [
      {
        type   = "metric"
        x      = 0
        y      = 0
        width  = 12
        height = 6
        properties = {
          title   = "${local.name} EC2 CPU & Status Check"
          view    = "timeSeries"
          stacked = false
          region  = "ap-south-1"
          stat    = "Average"
          period  = 60
          metrics = [
            ["AWS/EC2", "CPUUtilization", "InstanceId", module.compute.instance_id],
            ["AWS/EC2", "StatusCheckFailed", "InstanceId", module.compute.instance_id]
          ]
        }
      },
      {
        type   = "metric"
        x      = 12
        y      = 0
        width  = 12
        height = 6
        properties = {
          title   = "${local.name} EC2 Network Traffic (Bytes)"
          view    = "timeSeries"
          stacked = false
          region  = "ap-south-1"
          stat    = "Sum"
          period  = 60
          metrics = [
            ["AWS/EC2", "NetworkIn", "InstanceId", module.compute.instance_id],
            ["AWS/EC2", "NetworkOut", "InstanceId", module.compute.instance_id]
          ]
        }
      },
      {
        type   = "metric"
        x      = 0
        y      = 6
        width  = 12
        height = 6
        properties = {
          title   = "${local.name} RDS MySQL CPU & Connections"
          view    = "timeSeries"
          stacked = false
          region  = "ap-south-1"
          stat    = "Average"
          period  = 60
          metrics = [
            ["AWS/RDS", "CPUUtilization", "DBInstanceIdentifier", "${local.name}-mysql"],
            ["AWS/RDS", "DatabaseConnections", "DBInstanceIdentifier", "${local.name}-mysql"]
          ]
        }
      },
      {
        type   = "metric"
        x      = 12
        y      = 6
        width  = 12
        height = 6
        properties = {
          title   = "${local.name} RDS MySQL Memory & IOPS"
          view    = "timeSeries"
          stacked = false
          region  = "ap-south-1"
          stat    = "Average"
          period  = 60
          metrics = [
            ["AWS/RDS", "FreeableMemory", "DBInstanceIdentifier", "${local.name}-mysql"],
            ["AWS/RDS", "ReadIOPS", "DBInstanceIdentifier", "${local.name}-mysql"],
            ["AWS/RDS", "WriteIOPS", "DBInstanceIdentifier", "${local.name}-mysql"]
          ]
        }
      }
    ]
  })
}

output "cloudwatch_dashboard_url" {
  description = "Direct AWS Console URL for the CloudWatch live EC2 and RDS dashboard."
  value       = "https://ap-south-1.console.aws.amazon.com/cloudwatch/home?region=ap-south-1#dashboards:name=${aws_cloudwatch_dashboard.this.dashboard_name}"
}
