# This repo's own GitHub settings, provisioned by the todofixthis module. The
# template's infra/github/ is for generated projects; this root is hand-written
# because the template repo isn't generated from itself (ADR 027).
terraform {
  required_version = ">= 1.9"

  required_providers {
    github = {
      source  = "integrations/github"
      version = "~> 6.0"
    }
  }
}

provider "github" {
  owner = "todofixthis"
}

# The module requires only gate on main. Never import the hand-made "main"
# ruleset here, or delete it as a leftover as the module README's last
# adoption step says: it alone requires release-check on main (ADRs 018 and
# 027)
module "repository" {
  source = "github.com/todofixthis/terraform-github-repository?ref=v1.2.0"

  description = "Copier template for todofixthis Python projects"
  name        = "cookiecutter-py"
}
