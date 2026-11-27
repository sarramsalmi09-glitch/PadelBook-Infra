output "nat_public_ip" {
  value = module.reseau.nat_public_ip
}

output "alb_dns_name" {
  value = module.reseau.alb_dns_name
}

output "asg_name" {
  value = module.reseau.asg_name
}

output "bucket_name" {
  value = module.stockage.bucket_name
}