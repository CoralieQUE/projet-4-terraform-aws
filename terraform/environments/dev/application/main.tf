data "terraform_remote_state" "network" {
  backend = "s3"

  config = {
    bucket = "heh-coralie-tfstate-dev"
    key    = "network/terraform.tfstate"
    region = "us-east-1"
  }
}

module "application" {
  source = "../../../modules/application"

  project       = "heh"
  env           = "dev"
  instance_type = "t3.micro"
  vpc_id        = data.terraform_remote_state.network.outputs.vpc_id
  subnet_id     = data.terraform_remote_state.network.outputs.public_subnet_ids[0]
}