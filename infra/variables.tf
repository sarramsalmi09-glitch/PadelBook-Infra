variable "admin_cidrs" {
  description = "Adresses IP /32 des membres autorisees en SSH. Jamais 0.0.0.0/0."
  type        = list(string)
  default     = []

  validation {
    condition     = alltrue([for c in var.admin_cidrs : endswith(c, "/32")])
    error_message = "Chaque adresse doit finir par /32, par exemple 41.226.10.5/32."
  }
}

variable "region" {
  description = "Region AWS imposee par le Learner Lab."
  type        = string
  default     = "us-east-1"
}