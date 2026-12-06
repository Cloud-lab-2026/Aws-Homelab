provider "aws" {
  region              = local.context.region
  allowed_account_ids = [local.context.account_id]
  default_tags { tags = local.context.tags }
}
