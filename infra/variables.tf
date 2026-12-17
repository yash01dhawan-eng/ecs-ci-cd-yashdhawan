variable "region" {
  type    = string
  default = "us-east-1"
}

variable "vpc_id" {
  type    = string
  default = "vpc-085265cf56411e569"
}

variable "subnet_ids" {
  type = list(string)
  default = [
    "subnet-0e8f19df56aa3e83b", # us-east-1a
    "subnet-02249a4e80d0e1ab3", # us-east-1b
  ]
}

variable "cluster_name" {
  type    = string
  default = "sample-cicd-cluster"
}

# Blue runs the older image, green the newer one.
# Change these when CD registers new revisions.
variable "blue_task_definition" {
  type    = string
  default = "sample-cicd-app-17dec2026:1"
}

variable "green_task_definition" {
  type    = string
  default = "sample-cicd-app-17dec2026:3"
}

variable "container_name" {
  type    = string
  default = "Main"
}

variable "container_port" {
  type    = number
  default = 3000
}

# Existing My-monitoring-sg; already allows port 3000.
# SG chaining (3000 only from the ALB SG) is a later exercise.
variable "task_security_group_id" {
  type    = string
  default = "sg-0d46e526b84724f26"
}
