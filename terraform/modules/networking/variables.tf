# TODO: Set project_name to a meaningful identifier for your deployment (e.g. "moodle-challenge").

variable "project_name" {
  description = "Prefix applied to all resource names to identify the project."
  type        = string
}

variable "vpc_cidr" {
  description = "CIDR block for the VPC."
  type        = string
  default     = "10.0.0.0/16"
}

variable "ssh_allowed_cidr" {
  description = "CIDR block allowed to reach port 22 on the EC2 instance. WARNING: defaults to 0.0.0.0/0 (open to the world). Restrict to the operator's IP address in production (e.g. \"203.0.113.5/32\")."
  type        = string
  default     = "0.0.0.0/0"
}
