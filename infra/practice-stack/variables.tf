variable "aws_region" {
  description = "this is a region variable for aws"
  type        = string
  default     = "us-east-1"
}

variable "public_subnet_ids" {
  description = "this is our vpc public subnets"
  type        = list(string)
  default = [
    "subnet-0e8f19df56aa3e83b",
    "subnet-02249a4e80d0e1ab3",
  ]
}

variable "vpc_id" {
  description = "used in alb and target group"
  type        = string
  default     = "vpc-085265cf56411e569"
}

variable "blue_image" {
  description = "ECR image URI running on blue"
  type        = string
}

variable "green_image" {
  description = "ECR image URI running on green"
  type        = string
}