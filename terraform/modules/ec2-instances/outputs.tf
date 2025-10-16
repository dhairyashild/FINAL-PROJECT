output "jenkins_instance_id" {
  value = aws_instance.jenkins_ec2.id
}

output "worker_instance_id" {
  value = aws_instance.worker_ec2.id
}

output "jenkins_public_ip" {
  value = aws_instance.jenkins_ec2.public_ip
}

output "worker_public_ip" {
  value = aws_instance.worker_ec2.public_ip
}
