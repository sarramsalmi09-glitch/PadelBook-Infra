output "nat_public_ip" {
  value = module.reseau.nat_public_ip
}

output "app_instance_id" {
  value = module.calcul.instance_id
}

output "app_private_ip" {
  value = module.calcul.private_ip
}