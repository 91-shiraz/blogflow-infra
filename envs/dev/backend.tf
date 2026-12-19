
terraform {
  backend "s3" {
    bucket       = "blogflow-terraform-state-shiraz-2026"
    key          = "blogflow/dev/terraform.tfstate"
    region       = "ap-southeast-1"
    encrypt      = true
    use_lockfile = true
  }
}
