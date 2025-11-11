resource "aws_cloudwatch_log_group" "app" {
  name              = "/aws/ec2/${var.project}"
  retention_in_days = 7
}

# High CPU alarm across ASG instances using metric math SEARCH
resource "aws_cloudwatch_metric_alarm" "high_cpu_asg" {
  alarm_name          = "${var.project}-asg-high-cpu"
  alarm_description   = "Average CPU > 80% across ASG instances"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = 2
  threshold           = 80
  treat_missing_data  = "notBreaching"

  metric_query {
    id          = "m1"
    return_data = true
    expression  = "AVG(SEARCH('{AWS/EC2,AutoScalingGroupName} MetricName=\"CPUUtilization\" AutoScalingGroupName=\"${aws_autoscaling_group.app.name}\"', 'Average', 120))"
  }

  alarm_actions = [aws_sns_topic.alerts.arn]
  ok_actions    = [aws_sns_topic.alerts.arn]
}

resource "aws_sns_topic" "alerts" {
  name = "${var.project}-alerts"
}

resource "aws_sns_topic_subscription" "email" {
  count     = var.alarm_email != "" ? 1 : 0
  topic_arn = aws_sns_topic.alerts.arn
  protocol  = "email"
  endpoint  = var.alarm_email
}
