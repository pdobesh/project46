# project46 — Tool gateway with policy

The triage agent's read-only evidence tools move behind two Amazon Bedrock AgentCore Gateways and are
served as MCP tools. IAM decides which identity reaches which gateway; a Cedar policy decides which tool
inputs are allowed. Both controls sit outside the model. Region `eu-north-1`, AWS Free plan account.

The plan and all decisions are in [PLAN.md](PLAN.md). Status: `bootstrap/` is applied (Phases A0 and
A1); Phase A2 adds the shared package `rl_common/` and moves the Brief 5 agent onto proposal schema 2.
The plan's status line has the details.

| Path | What |
|---|---|
| `bootstrap/` | Every IAM role of the brief, applied by the owner as the admin identity |
| `bootstrap/policies/` | One policy template per role, and why each pattern is what it is |
| `bootstrap/tests/` | Mocked-provider tests and the golden file of every role |
| `infra/` | The lab's resources, applied by the owner as `rl-apply`; so far the evidence and artifacts buckets, with golden files in `infra/tests/golden/` |
| `rl_common/` | Shared by the tool functions, the agent and the evaluation: proposal schema 2, redaction, the policy table, evidence IDs, tool error bodies |
| `agent/` | The Brief 5 triage agent on schema 2: Converse loop (`local.py`), evidence tools, answer checks, Bedrock record and replay |
| `evals/` | Evaluation runs, metrics, gates against `evals/baseline.json`, the CI replay step, baseline rules, injection check |
| `cases/`, `casegen/` | 15 synthetic cases and the generator that builds them from `casegen/specs/` |
| `recordings/v1/`, `results/agent/v1/` | The Brief 5 live run: recordings as recorded, results migrated to schema 2 |
| `tools/` | `apply.py`, `probe_ai.py` and `upload_evidence.py` (owner), `update_golden.py`, `check_golden.py`, `migrate_v2.py` |
| `docs/adr/` | Architecture decisions |
| `.github/workflows/` | `terraform.yml` and `python.yml`; neither has AWS access |

## Roles so far

| Role | Who assumes it | May do |
|---|---|---|
| `rl-plan` | the owner's read-only user | read what `bootstrap/` and `infra/` manage, read their state |
| `rl-apply` | the owner's admin user | create and change the lab's buckets, Lambda functions, gateways, policy engine, policies, log deliveries, kill switch; `iam:PassRole` on `role/rl/*` to Lambda and AgentCore only |
| `rl-triage` | the owner's read-only user | invoke Nova Lite; invoke the cases gateway, nothing else |
| `rl-tool-cases` | Lambda | read `cases/*` in the evidence bucket |
| `rl-gateway-cases` | AgentCore, for its own gateway only | invoke `rl-tool-cases`, ask the policy engine |

## Checks without AWS (CI and local)

```powershell
cd bootstrap
terraform init -backend=false
terraform test                     # golden files, wildcard rules, trust policies
cd ..\infra
terraform init -backend=false
terraform test                     # bucket golden files, TLS and key rules
cd ..
python tools/update_golden.py      # after a policy change: rewrite the golden files, then review the diff
python tools/update_golden.py --module infra
python tools/upload_evidence.py --dry-run --all   # the keys an upload would write; no AWS
python -m casegen.build --check    # the cases match their specs
python -m pytest                   # the folders in pytest.ini
python -m evals.ci                 # replay the latest recordings and gate them (archive only until Phase A7)
python tools/migrate_v2.py --check # nothing left on proposal schema 1
```

## Checks with the read-only profile (local)

```powershell
python tools/check_golden.py       # Access Analyzer validation + IAM policy simulator on the golden files
```

## Probe and apply (owner only)

```powershell
python tools/probe_ai.py --profile tf-admin   # Phase A1, before the first apply; account ID masked in the output
python tools/apply.py bootstrap    # as tf-admin; prints the ~/.aws/config blocks afterwards
python tools/apply.py infra        # as rl-apply (from Phase A3 on)
python tools/upload_evidence.py --all   # as rl-apply, after the A3 apply
```

`apply.py` applies only a clean checkout of `origin/main`, refuses a plan that destroys or replaces
anything unless `--allow-destroy` is given, and asks you to type `apply`.
