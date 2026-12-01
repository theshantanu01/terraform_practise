resource "aws_launch_template" "home-temp" {
    name = "home-temp"
    instance_type =  "t3.micro"
    image_id =  "ami-019715e0d74f695be"
    user_data = base64encode(<<-EOF
        #!/bin/bash
        apt update -y
        apt install nginx -y
        echo "<h1>WELCOME TO HOME PAGE</h1>" > /var/www/html/index.html
        systemctl start nginx
        systemctl enable nginx
        EOF
    )
    tags = {
        Name = "home-temp"
    }

}

resource "aws_launch_template" "cloth-temp" {
    name = "cloth-temp"
    instance_type =  "t3.micro"
    image_id =  "ami-019715e0d74f695be"
    user_data = base64encode(<<-EOF
        #!/bin/bash
        apt update -y
        apt install nginx -y
        mkdir -p /var/www/html/cloth
        echo "<h1>SALE SALE SALE</h1>" > /var/www/html/cloth/index.html
        systemctl start nginx
        systemctl enable nginx
        EOF
    )
    tags = {
        Name = "cloth-temp"
    }

}


resource "aws_autoscaling_group" "home-asg" {
    availability_zones = ["ap-south-1a", "ap-south-1b","ap-south-1c"]
    desired_capacity = 1
    max_size = 1
    min_size = 1
    health_check_type = "instance"

    launch_template {
        id = aws_launch_template.home-temp.id
        version = "$Latest"
    }
}

resource "aws_autoscaling_policy" "home-asg-policy" {
    name = "home-asg-policy"
    scaling_adjustment = 1
    adjustment_type = "ChangeInCapacity"
    cooldown = 300
    autoscaling_group_name = aws_autoscaling_group.home-asg.name

}

resource "aws_cloudwatch_metric_alarm" "home-alarm" {
    alarm_name = "home-alarm"
    comparison_operator = "GreaterThanThreshold"
    evaluation_periods  = 2
    metric_name         = "CPUUtilization"
    namespace           = "AWS/EC2"
    period              = 60
    statistic           = "Average"
    threshold           = 40

    dimensions = {
        AutoScalingGroupName = aws_autoscaling_group.home-asg.name
    }

    alarm_actions = [aws_autoscaling_policy.home-asg-policy.arn]
}

resource "aws_autoscaling_group" "cloth-asg" {
    availability_zones = ["ap-south-1a", "ap-south-1b","ap-south-1c"]
    desired_capacity = 1
    max_size = 1
    min_size = 1
    health_check_type = "ELB"
    launch_template {
        id = aws_launch_template.cloth-temp.id
        version = "$Latest"
    }
}

resource "aws_autoscaling_policy" "cloth-asg-policy" {
    name = "cloth-asg-policy"
    scaling_adjustment = 1
    adjustment_type = "ChangeInCapacity"
    cooldown = 300
    autoscaling_group_name = aws_autoscaling_group.cloth-asg.name

}

resource "aws_cloudwatch_metric_alarm" "cloth-alarm" {
    alarm_name = "cloth-alarm"
    comparison_operator = "GreaterThanThreshold"
    evaluation_periods  = 2
    metric_name         = "CPUUtilization"
    namespace           = "AWS/EC2"
    period              = 60
    statistic           = "Average"
    threshold           = 40

    dimensions = {
        AutoScalingGroupName = aws_autoscaling_group.cloth-asg.name
    }

    alarm_actions = [aws_autoscaling_policy.cloth-asg-policy.arn]
}

data "aws_vpc" "default" {
    default = true
}

resource "aws_lb_target_group" "home-tg" {
    name = "home-tg"
    port = 80
    protocol = "HTTP"
    target_type= "instance"
    vpc_id = data.aws_vpc.default.id
}

resource "aws_lb_target_group" "cloth-tg" {
    name = "cloth-tg"
    port = 80
    protocol = "HTTP"
    target_type = "instance"
    vpc_id = data.aws_vpc.default.id
}

resource "aws_autoscaling_attachment" "home-attach" {
    autoscaling_group_name = aws_autoscaling_group.home-asg.id
    lb_target_group_arn = aws_lb_target_group.home-tg.arn
}

resource "aws_autoscaling_attachment" "cloth-attach" {
    autoscaling_group_name = aws_autoscaling_group.cloth-asg.id
    lb_target_group_arn = aws_lb_target_group.cloth-tg.arn
}


resource "aws_lb" "my-alb" {
    name = "my-alb"
    internal = false
    load_balancer_type = "application"
    security_groups = ["sg-093e049734bea04c9", "sg-059baac33ad2c327b"]
    subnets = ["subnet-028dbb2e5fd61f96b", "subnet-0dbce9f11e5df5e87"]
}

resource "aws_lb_listener" "my-list" {
    load_balancer_arn = aws_lb.my-alb.arn
    port = "80"
    protocol = "HTTP"
    default_action {
        type = "forward"
        target_group_arn = aws_lb_target_group.home-tg.arn
    }
}

resource "aws_lb_listener_rule" "cloth-rule" {
    listener_arn = aws_lb_listener.my-list.arn
    priority = 60
    action {
        type = "forward"
        target_group_arn = aws_lb_target_group.cloth-tg.arn
    }
    condition {
        path_pattern {
            values = ["/cloth/*"]
        }
    }
}