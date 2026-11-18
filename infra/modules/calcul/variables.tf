variable "subnet_id" {}
variable "sg_app_id" {}
variable "key_name" {
  description = "Paire de cles du Learner Lab."
  type        = string
  default     = "vockey"
}