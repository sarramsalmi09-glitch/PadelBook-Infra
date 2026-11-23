variable "subnet_ids" {
  description = "Les 2 sous-reseaux prives de donnees."
  type        = list(string)
}

variable "sg_db_id" {
  description = "Groupe de securite de la base (3306 depuis sg-app seulement)."
  type        = string
}