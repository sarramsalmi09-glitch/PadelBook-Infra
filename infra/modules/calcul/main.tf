module "calcul" {
  source    = "./modules/calcul"
  subnet_id = module.reseau.private_app_subnet_a_id
  sg_app_id = module.reseau.sg_app_id
  key_name  = "vockey" # <-- Ajoute cette ligne aussi

  # Le serveur a besoin de la NAT (et de sa route) pour installer nginx
  depends_on = [module.reseau]
}