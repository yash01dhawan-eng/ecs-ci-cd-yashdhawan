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
  default     = "394281571893.dkr.ecr.us-east-1.amazonaws.com/sample-cicd-app:80a75d8d4ec4e10392a98f2d9a024bd1e9f96ecd"
}

variable "green_image" {
  description = "ECR image URI running on green"
  type        = string
  default     = "394281571893.dkr.ecr.us-east-1.amazonaws.com/sample-cicd-app:53ae2d4f74a893ea9a5729a4ff652c5b85319ad7"
}