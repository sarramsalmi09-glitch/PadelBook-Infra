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
variable "tags" {
  description = "Etiquettes a mettre sur les serveurs lances par l'Auto Scaling Group."
  type        = map(string)
  default     = {}
}
variable "secrets_bucket" {
  description = "Bucket S3 qui contient le fichier secret de la base."
  type        = string
}

variable "secrets_key" {
  description = "Chemin du fichier secret dans le bucket."
  type        = string
  default     = "secrets/db.env"
}