variable "admin_cidrs" {
  description = "Adresses IP /32 autorisees en SSH vers la NAT instance."
  type        = list(string)
  default     = []
}
variable "key_name" {
  description = "Paire de cles du Learner Lab."
  type        = string
  default     = "vockey"
}