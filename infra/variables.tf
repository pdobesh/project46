variable "region" {
  description = "The one region of the lab. Bucket names and the role patterns in bootstrap/ use it."
  type        = string
  default     = "eu-north-1"

  validation {
    condition     = can(regex("^[a-z]{2}(-[a-z]+)+-[0-9]$", var.region))
    error_message = "Region must look like eu-north-1."
  }
}

variable "project_tag" {
  description = "Value of the Project tag on every resource."
  type        = string
  default     = "aws-reliability-lab"
}
