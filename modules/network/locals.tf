locals {
  # Local subnets assignment for the network module using offset to differentiate public and private subnets
  public_subnets = {
    for az, n in var.azs : az => cidrsubnet(var.vpc_cidr_block, 3, n + 0)
  }
  private_subnets = {
    for az, n in var.azs : az => cidrsubnet(var.vpc_cidr_block, 3, n + 4)
  }
}
