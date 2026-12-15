# Decision I4 (PLAN.md): one owner per role. rl-triage was created by project45/bootstrap
# (Brief 5) before this module was applied, so this module takes it over instead of creating it.
# Only the role is imported. Its old inline policy "invoke-one-model" is removed by
# aws_iam_role_policies_exclusive and replaced by the "rl-triage" policy, which keeps the same
# bedrock:InvokeModel grant and adds InvokeGateway on the cases gateway.
# project45/bootstrap must stop managing the role (removed blocks or terraform state rm) before
# this module is applied, or the two states fight over the role's inline policies.
# The block is a no-op once the role is in this module's state; delete it in a later pull request.
import {
  to = aws_iam_role.this["rl-triage"]
  id = "rl-triage"
}
