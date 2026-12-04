# TFLint configuration file for the Capstone AWS HA Web App course
# https://github.com/terraform-linters/tflint/tree/master
## Terraform plugin configuration
plugin "terraform" {
  enabled = true
  preset  = "recommended"
}
## AWS plugin configuration
plugin "aws" {
  enabled = true
  version = "0.50.0"
  source  = "github.com/terraform-linters/tflint-ruleset-aws"
}
