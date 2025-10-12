data "terraform_remote_state" "network" {
  backend = "s3" // Or "remote", "gcs", "azurerm", etc.
  config = {
    bucket         = "tf-rag-ecs"
    key            = "dev-network.tfstate"
    region         = "us-east-1"
    use_lockfile = true
  }
}
