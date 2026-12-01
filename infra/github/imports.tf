# Adopts the repo's existing settings and rulesets into the module's state
# (the module's README, "Adopting an existing repo"). Remove this file in a
# follow-up PR once applied: a module release renaming one of these addresses
# would otherwise fail the plan.
import {
  id = "cookiecutter-py"
  to = module.repository.github_repository.this
}

import {
  id = "cookiecutter-py"
  to = module.repository.github_repository_vulnerability_alerts.this
}

import {
  id = "cookiecutter-py"
  to = module.repository.github_repository_dependabot_security_updates.this
}

import {
  id = "cookiecutter-py"
  to = module.repository.github_branch_default.this
}

# The hand-made "default" ruleset, which targets the default branch, develop
import {
  id = "cookiecutter-py:22825270"
  to = module.repository.github_repository_ruleset.trunk["develop"]
}

import {
  id = "cookiecutter-py:27496029"
  to = module.repository.github_repository_ruleset.tags_release[0]
}
