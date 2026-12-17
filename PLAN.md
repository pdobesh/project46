# Plan: Brief 6 — Tool gateway with policy

The agent's read-only evidence tools move behind two Amazon Bedrock AgentCore Gateways and are
served as MCP tools. IAM decides which identity reaches which gateway. A Cedar policy decides which
tool inputs are allowed. Both controls sit outside the model. Everything is built with Terraform,
applied by the owner, and checked in GitHub Actions without AWS credentials.

Status (2026-12-15): Phase A0 is merged (pull request #1). Phase A1 passed: the probe created and
deleted a gateway and a policy engine, and its answers close three open points (section 6, A1
results). `bootstrap/` is applied: five roles, `rl-triage` taken over from `project45`, every role
checked against its golden file in IAM (section 6, "Bootstrap applied"). Phase A2 is done in two
pull requests: A2a, the package `rl_common/` with schema 2 (merged), and A2b, the Brief 5 tree on
schema 2 with `tools/migrate_v2.py` (section 6, "A2b progress"), both merged. Phase A3 is done: the
two buckets are applied and the 15 cases are uploaded (section 6, "A3 applied"). Phase A4, the tool
function of the cases gateway, is merged (section 6, "A4 progress"). Phase A5 is done: the module
`tool-gateway` with the cases gateway (pull request #11) is applied after two permissions pull
requests (#12 tagging on create, #13 the gateway's workload identity); the gateway and its target
are `READY` and a new plan shows no changes (section 6, "A5 applied"). Phase A6 passed its
checkpoint: `agent/mcp_client.py` lists the two tools and calls `get_runbook` as `rl-triage`, and
the read-only user is refused with HTTP 403 (section 6, "A6 progress"). Status (2026-12-16): Phase
A7 passed its checkpoint: `python -m agent.local --case c001` ran the agent through the cases
gateway as `rl-triage` and printed a valid version 2 proposal, with every tool call and the gateway
URL in the run log (section 6, "A7 progress"). Session A is done apart from the first evaluation
through the gateway, which the owner starts. Phase B1, the second permissions pull request, is
merged (pull request #17) and applied (2026-12-16): three roles, Transaction Search and two delivery
resource policies in `bootstrap/`, all equal to Git (section 6, "B1 progress"). Phase B2 is
merged (pull request #19) and applied (2026-12-16): the kill switch, the `rl-evidence` document
stand-in and the live tool function (section 6, "B2 progress"). Phase B3 is merged (pull requests
#21 and #22) and applied (2026-12-17) and passed its checkpoint: the policy engine `rl_tools` and its
four Cedar policies are `ACTIVE`, the cases gateway uses it in `LOG_ONLY` and the live gateway in
`ENFORCE` (section 6, "B3 progress"). Phase B4 is merged (pull request #25): 23 matrix rows through
the golden role policies, the rendered Cedar policies in `cedarpy` and the tool function's input check
(section 6, "B4 progress"). Phase B5 is merged (pull requests #26 and #27) and applied (2026-12-17) and
passed its checkpoint: both gateways deliver logs and traces, and three calls in `LOG_ONLY` showed the
decisions in the application log (section 6, "B5 progress"; `docs/observations.md`). Phase B6 is
half done (2026-12-17): `tools/policy_matrix.py` ran the live matrix as `rl-triage` with the cases gateway in
`LOG_ONLY` and passed 15 of 15 rows (pull requests #29, #30 and #31). **This repository is now a record:
`project47` (Brief 7) has taken over the infrastructure, see "Handover to project47" below.** What is left of
B6 (the cases gateway in `ENFORCE` and the matrix run again), B7 and B8 are not done here.
Working folder: `C:\pokusy\project46`.

### Handover to project47 (2026-12-17)

- **What happened.** Observed (read-only, 2026-12-17): `project47/infra/terraform.tfstate` appeared in the state
  bucket at 18:09 UTC with almost the size of this repository's infra state (153,828 against 153,829 bytes), and
  the state keys under `project46/` were hidden with delete markers at 18:09:58 and 18:10:05 UTC. That indicates a
  move of the Terraform state to `project47`; the owner confirmed in chat that they did it and that `project47`
  took over the infrastructure. `project47` started as a copy of this tree (commit `6a35da8`) and has its own
  `bootstrap/` and `infra/`; its history has the commit "State move of D7".
- **Roles.** Both trees define the same role names (`rl-plan`, `rl-apply`, `rl-triage`, `rl-agent` and the gateway
  and tool roles). In the live account the last apply wins. Observed on 2026-12-17 with `iam get-role-policy` as
  `claude-ro`: the live `rl-plan` and `rl-apply` policies name `project47` and the state statement of `rl-plan` reads
  `project47/*` only. The roles are shared on purpose, not separated.
- **Consequence for this repository.** Do not plan or apply `bootstrap/` or `infra/` from here: a plan as `rl-plan`
  was refused with HTTP 403 on the `project46/infra` state on 2026-12-17, and a second state for the same resources
  is dangerous. The golden
  role files in `bootstrap/tests/golden/` describe this repository's roles as of the last apply (2026-12-17,
  pull request #27), not the live ones.
- **A mistake worth keeping.** After the move, the infra state of this repository was restored from its previous
  version (17:19 UTC) before the intent was asked about. That left two states for the same resources, to be hidden
  again by the owner (owner-only step); no apply was run from either.
- **What moves to `project47`.** B6 `ENFORCE` for the cases gateway is a one-line change of the default of
  `cases_policy_mode` in its `infra/variables.tf` (still `LOG_ONLY` there on 2026-12-17) plus the two tests that
  pin the mode; this repository's passing matrix (`results/gateway/matrix-2026-12-17-log_only.json`) is the
  evidence that the mode may be switched. B7 (identity proof, kill switch) and B8 (documents, ADR 0005) follow
  there or are closed by the owner.
- **Not checked.** Whether the live gateways, policy engine and buckets are now in the state of `project47` in
  full; whether `project47` has applied the policy engine and gateways, or only reads them.
Repository: `pdobesh/project46`, **public**, same rules as `project45` (section 4, GitHub).

Plan written 2026-12-14 for version 2 of the brief. Facts marked *(checked 2026-12-14)* were read
that day from the account with the read-only profile, from the AWS documentation and from the
Terraform provider documentation (list at the end). Points marked **OPEN** are not proven yet;
section 12 says which step proves each one.

---

## 0. Where things stand *(checked 2026-12-14)*

| Fact | Consequence for this brief |
|---|---|
| `reference-agentcore.md` is not in any folder under `C:\pokusy`. | The brief says to read it before writing Terraform. Owner: put it in `docs/`. Until then the sources at the end of this plan stand in for it. Re-check sections 3 and 7 against it before Phase A3. |
| `project45` (Brief 5) has Phase 1 code only: `bootstrap/` for `rl-triage`, `redact.py`, `smoke.py`, `pricing.py`. There is no corpus, no Converse loop, no policy table, no schema, no recordings. | Session A step 8 (`agent/local.py`) and the migration script need Brief 5 Phases 2–3. The gateway itself (Phases A0–A6) does not. See section 2. |
| `project43`, `project44` hold no code; `project45b` is empty. | No `rl-evidence` SSM document, no alert rules with `runbook_url`, no node, no pipeline. Section 2 names the stand-in for each. |
| IAM has **no** `rl-*` role and no OIDC provider. The Free plan SCP denies `iam:CreateOpenIDConnectProvider`. | The `rl-triage` bootstrap of Brief 5 was never applied (changed on 2026-12-15: it was, and `rl-triage` is imported here; section 6). `rl-plan` and `rl-apply` do not exist. GitHub Actions gets no AWS identity (decision G2). |
| The account has no EC2 instance, no Lambda function, no own SSM document, no `/rl/*` parameter and one bucket (the Terraform state). | Session A needs no node. In Session B every acceptance check also passes without a node; only the live happy path needs one (decision X3). |
| `bedrock-agentcore-control list-gateways` and `list-policy-engines` answer with empty lists for `claude-ro`. | The service is reachable on this account. A list call does not prove that a create call works: the probe does (Phase A1). |
| AgentCore Gateway, Policy in AgentCore and AgentCore Observability are available in Europe (Stockholm). Policy has been generally available since March 2026. "Amazon Bedrock Agent Core" is on the list of services for Free plan accounts. | Everything stays in `eu-north-1`, the only region the SCP allows. |
| IAM Access Analyzer is on the list "not supported" for Free plan accounts; only policy validation is included. | `access-analyzer:CheckAccessNotGranted` (step 15) may be refused. The probe tries it once. Fallback: `iam:SimulatePrincipalPolicy` (decision P2). |
| X-Ray trace segment destination is `XRay`. | Transaction Search is off. It is one switch for the whole account and region (decision O2). |
| Terraform AWS provider 6.75.0 (2026-12-03) has `aws_bedrockagentcore_gateway`, `_gateway_target`, `_policy_engine`, `_policy`, `aws_cloudwatch_log_delivery_*` with the `XRAY` destination, `aws_xray_trace_segment_destination` and `aws_xray_indexing_rule`. | No CLI workaround and no `null_resource` is needed. Pin `>= 6.75.0, < 7.0.0`, commit the lock file. |
| Local tools: Terraform 1.17.0, AWS CLI 2.39.5, Python 3.12.10, `gh` 2.98, Git 2.56. | Same pins as `project45`. |

---

## 1. Target picture

```
Owner laptop                                  AWS account (Free plan, eu-north-1)
┌──────────────────────────────┐  SigV4       ┌───────────────────────────────────────────────────────┐
│ python -m agent.local        │  Invoke      │ Gateway rl-tools-cases  (AWS_IAM, MCP, no search)     │
│   profile rl-triage ─────────┼─ Gateway ──► │   role rl-gateway-cases ── AuthorizeAction ─┐         │
│   Converse (Nova Lite)       │              │   target "cases" ─► Lambda rl-tool-cases     │         │
│   code sets source=case:c001 │              │        role rl-tool-cases: s3:GetObject      ▼         │
│ tools/policy_matrix.py       │              │        evidence bucket, cases/* only    Policy engine  │
│ tools/identity_check.py      │              │                                         rl_tools      │
│ tools/apply.py (owner only)  │   ✗ IAM      │ Gateway rl-tools-live   (AWS_IAM, MCP, ENFORCE)       │
│   bootstrap/ as tf-admin     │ ─ ─ ─ ─ ─ ─► │   role rl-gateway-live ─── AuthorizeAction ─┘         │
│   infra/     as rl-apply     │  rl-triage   │   target "live" ─► Lambda rl-tool-live                │
└──────────────────────────────┘  has no      │        role rl-tool-live: read /rl/agent/enabled,     │
        │ git push (PR)           permission  │        ssm:SendCommand rl-evidence on tagged node,    │
        ▼                                     │        s3:PutObject live/<sha256>.txt                 │
GitHub (public repo), no AWS identity         │ rl-agent (Brief 7): model + both gateways + telemetry │
┌──────────────────────────────┐              │ Traces ─► aws/spans (Transaction Search), 7-day logs  │
│ terraform.yml fmt, validate, │              └───────────────────────────────────────────────────────┘
│   test with mocked provider  │
│ gateway.yml  handler tests,  │
│   golden policies, Cedar     │
│   matrix with cedarpy        │
└──────────────────────────────┘
```

The evaluation identity (`rl-triage`) can reach one gateway. Behind that gateway there is one
Lambda role, and that role can read one S3 prefix. No identity on that path holds an SSM permission.

---

## 2. What Brief 6 takes from earlier briefs

`project46` starts as a copy of the final Brief 5 tree with a fresh Git history, as `project44`
does for Brief 3. Where a name differs, adapt the name in this plan, not the content.

| From | What Brief 6 needs | Today | What this plan does |
|---|---|---|---|
| Brief 5 | Converse loop, policy table (P1), `redact.py`, output schema, the case corpus, recordings, role `rl-triage` | Only `redact.py` and the role's Terraform exist | **Finish Brief 5 Phases 2–3 first** (corpus, agent, policy). Phases A0–A6 can run in parallel. Without them Session A ends at the smoke test and the demo waits. A0 copied only the shared files (ADRs 0001–0002, `.gitattributes`, version pins, lock file); `triage-agent/` comes over in A2, once Brief 5 is final. `project46/bootstrap` now owns `rl-triage` (with the cases gateway added): **do not apply `project45/bootstrap`**, or two states manage one role. |
| Brief 5b | Pipeline, role `rl-ci-apply` | Not started; OIDC is impossible | The owner applies with `tools/apply.py`. If 5b lands later, add `rl-ci-apply` to `bootstrap/` with the same policy file as `rl-apply`. |
| Brief 1 | Roles `rl-plan`, `rl-apply`, `tools/apply.py`, state bucket | Only the state bucket exists | Phase A0 creates both roles and `tools/apply.py`. |
| Briefs 3–4 | SSM document `rl-evidence` with its profiles, alert rules with `runbook_url`, `runbooks/`, a node tagged `Project = aws-reliability-lab` | None | Stand-ins, decisions X1–X3. Each stand-in is marked in the README and is replaced by a file swap, not a code change. |

---

## 3. Decisions fixed up front

| # | Topic | Decision | Why |
|---|---|---|---|
| G1 | Repository | Public `pdobesh/project46`. Ruleset `main-protection`, rebase merges only, actions pinned by SHA, security agent copied from `project45`, files in English, commits with the noreply address. | Conventions of this series. |
| G2 | GitHub Actions | Two workflows, **no AWS credentials**: `terraform.yml` (per root module: fmt, `init -backend=false`, validate, `terraform test` with a mocked provider and the golden role files) and `python.yml` (pytest; later also the handlers on recorded evidence, the golden Cedar renders and the Cedar matrix). `triage.yml` comes over from Brief 5. Both fail if any `AWS_*` variable is set. No plan and no apply in CI. | The SCP forbids an OIDC provider and the owner keeps AWS keys out of a public repository (ADR 0001). The brief's last acceptance check asks for exactly this. |
| I1 | Where IAM lives | **Every IAM role of this brief is defined in `bootstrap/`** and applied by the owner as `tf-admin`. Service roles get the path `/rl/`. `rl-apply` has no `iam:Create*`, `iam:Put*` or `iam:Attach*`. It only has `iam:PassRole` on `role/rl/*` with `iam:PassedToService` in `lambda.amazonaws.com`, `bedrock-agentcore.amazonaws.com`. | The brief lists no IAM write for `rl-apply`. A role that can write IAM policy can give itself anything. |
| I2 | Who assumes what | `rl-apply`: trust = the owner's admin user. `rl-plan` and `rl-triage`: trust = `var.reader_principal_arns` (the `claude-ro` user), as in Brief 5. Claude plans as `rl-plan` with `-lock=false`. | Same pattern as `rl-triage`. |
| I3 | Resource ARNs in role policies | Name-prefix patterns: `gateway/rl-tools-cases-*`, `gateway/rl-tools-live-*`, `policy-engine/rl_tools*` (also covers its policies). Lambda functions and buckets by full name. `CreateGateway` and `CreatePolicyEngine` have **no resource type** in the service authorization reference, so they run on `"*"` with the conditions `aws:RequestTag/Project = aws-reliability-lab` and `aws:RequestedRegion`. After the first apply `identity_check.py` proves that each pattern matches exactly one resource. | Gateway and engine IDs get a random suffix at creation; the AgentCore documentation's gateway trust policy uses the same `gateway/<name>-*` form. Patterns keep `bootstrap/` to one pass and make golden files stable. `rl-tools-cases-*` cannot match the live gateway. Only `rl-apply` can create gateways. |
| I4 | State | Shared state bucket. Keys `project46/bootstrap/terraform.tfstate` and `project46/infra/terraform.tfstate`. The bucket name stays in the gitignored `backend.hcl`. `rl-triage` was never applied from `project45`, so `project46/bootstrap` simply creates it. If it exists by then, use an `import` block and retire the `project45` state. | One owner per role. Two states must never manage the same role (Brief 5 uses exclusive policy locks). |
| I5 | Guard rails for Claude | `.claude/settings.json` from `project45`, plus deny patterns for `rl-apply`, `tools/apply.py` and `tools/probe_ai.py`. | Apply and probe are owner-only by the brief. |
| T1 | Terraform layout | Root `bootstrap/` (IAM, Transaction Search). Root `infra/` (buckets, policy engine, kill switch, two instances of module `tool-gateway`). | The module is "used twice", as the brief says. |
| T2 | Gateway settings | `authorizer_type = "AWS_IAM"`, `protocol_type = "MCP"`, `supported_versions` pinned to one version, `search_type` not set, `tags` on every resource that has them. | Brief step 5. Console quick-create would add Cognito. |
| T3 | Tool schemas | One file, `gateway/tools.schema.json`. Terraform reads it with `jsondecode` and builds the `inline_payload` blocks with `dynamic`. The agent's Converse tool spec, the handler's input check and the offline Cedar test read the same file. | One source for four consumers. |
| T4 | Tool names | Tools are `get_evidence` and `get_runbook` on both targets. MCP and Cedar see `<target>___<tool>`: `cases___get_evidence`, `live___get_evidence`. The handler reads the name from `context.client_context.custom["bedrockAgentCoreToolName"]` and splits on `___`. | Brief pitfall. |
| T5 | Lambda | Python 3.12, arm64, 256 MB, timeout 30 s, no VPC, log group created by Terraform with 7-day retention. Zip built by `tools/package_lambda.py` (handler + `rl_common` + generated `runbook_map.json`, fixed timestamps), `source_code_hash` from the zip. No third-party dependency in the zip. | Reproducible package; boto3 comes with the runtime. |
| S1 | Proposal schema 2 | `rl_common/schema.py`, defined once: `schema_version` (2), `alert`, `root_cause`, `confidence`, `evidence_ids` (SHA-256 hex strings), `action_class`, `runbook_step` (fixed name or null), `revert_commit` (40-hex SHA or null), `summary` (≤ 600 characters). `additionalProperties: false`. | Brief step 3. |
| S2 | Evidence ID | `sha256` over the exact UTF-8 text the tool returns, after the cut to 4,000 characters and after redaction. An ID in a proposal is valid only if a tool returned it in this run. | Replaces the line references of Brief 5 with something a later approver can look up (`live/<sha256>.txt`). |
| S3 | `source` | The model's tool spec has no `source` field. `agent/local.py` writes `source = "case:<id>"` into every call, over whatever is there. A unit test feeds a model reply with `source: "live"` and asserts the sent value. | Brief step 8. |
| S4 | Tool results and errors | Success: `{"text", "evidence_id", "truncated"}`. Expected failure: `{"error": "<code>", "retryable": true or false}` with HTTP-free codes such as `bad_source`, `bad_profile`, `bad_pod`, `not_found`, `timeout`, `agent disabled`. The handler raises only on a bug. Redaction runs in the handler, before the return. | The gateway log stores request and response bodies. |
| S5 | Input checks in the function | `source`: `^case:c[0-9]{3}$` on cases, exactly `live` on live. `profile`: member of the fixed set. `pod`: `^[a-z0-9-]{1,63}$`. | Cedar has no regular expressions. `like "case:*"` also matches `case:../live/x`; the function and the S3 prefix in IAM close that. |
| C1 | Policy engine | One engine `rl_tools`, attached to both gateways with a mode per gateway. Four policies: `cases_get_evidence`, `cases_get_runbook`, `live_get_evidence`, `live_get_runbook`. **OPEN:** one engine on two gateways; fallback is two engines. | Brief step 12. Engine and policy names take underscores. |
| C2 | Cedar templates | `gateway/policies/*.cedar.tftpl`, placeholders of the form `${name}` only. Terraform renders with `templatefile`. Python renders the same files with a dummy account for `cedarpy`. Golden files in `gateway/tests/rendered/` tie both renderers: `terraform test` and pytest each compare with them. | No account ID in Git, and no silent difference between what is tested and what is deployed. |
| C3 | Shape of a permit | `principal is AgentCore::IamEntity`, one `action ==`, `resource == AgentCore::Gateway::"<arn>"`, and a `when` clause with the principal check, `context.input has source`, the `source` test and the profile set. Never an unconditional permit. `validation_mode` stays `FAIL_ON_ANY_FINDINGS`. | Default validation can reject a bare permit, and the service rejects an unconstrained resource. |
| C4 | Principal match | `principal.id` holds "the caller's IAM ARN". **Seen in B5:** `arn:aws:sts::<account>:assumed-role/<role>`, no session name, in the application log (not in a span), for `rl-triage`. The policies accept both forms; a PR drops the session form after `rl-agent` has been seen (B7). | The documentation did not say. `LOG_ONLY` exists for this. |
| C5 | Modes | Session A: cases gateway has no engine (IAM only). Session B: engine attached to cases in `LOG_ONLY`, moved to `ENFORCE` by a one-line tfvars PR after the matrix passes. Live gateway is created in `ENFORCE` with the engine attached before any policy exists, so it denies everything until its policies are created. | Brief step 12. The live gateway fails closed during its own creation. |
| K1 | Kill switch | `aws_ssm_parameter` `/rl/agent/enabled`, String, initial `true`, `ignore_changes = [value]`. The live handler reads it on every call with a cache of at most 10 seconds. Any read error means disabled. Answer: `{"error": "agent disabled", "retryable": false}`. `tools/kill_switch.py on|off` (boto3) is the owner's lever. | Brief step 10. |
| L1 | Live tool | `SendCommand` with document `rl-evidence`, target by tag `Project = aws-reliability-lab`, then poll for at most 20 seconds. No instance: `{"error": "no_target", "retryable": true}`. Every returned text is stored as `live/<sha256>.txt` before it is returned. | Brief steps 9 and 6. SSM is asynchronous. |
| O1 | Seeing decisions | Per gateway: delivery sources `APPLICATION_LOGS` (to a log group, 7 days) and `TRACES` (destination type `XRAY`). Decisions are read from spans in `aws/spans` (attribute `aws.agentcore.policy.authorization_decision`) and from the metrics `AllowDecisions`, `DenyDecisions` in `AWS/Bedrock-AgentCore`. | The documentation says the application log holds no decisions; the brief says a community report disagrees. **B5: the log does hold them** (with the caller); in `LOG_ONLY` the span holds `LOG_ONLY_ASYNC` only. The metrics count them. `docs/observations.md`. |
| O2 | Transaction Search | In `bootstrap/`: log resource policy for `xray.amazonaws.com` on `aws/spans`, `aws_xray_trace_segment_destination = "CloudWatchLogs"`, indexing rule `Default`. | It changes the whole account, so the admin applies it, not `rl-apply`. Removing the resource does not switch it back; the ADR says so. |
| M1 | Decision matrix | `gateway/tests/decision_matrix.yaml`, ≥ 20 rows: `principal`, `gateway`, `tool`, `input`, `expected`, and `layer` (`iam`, `cedar` or `function`). | The extra column says who decides. That is the first understanding question. |
| P1 | Golden policies | Each role policy is a file `bootstrap/policies/<role>.json.tftpl`. `terraform test` renders it with account `111122223333` and compares it with `bootstrap/tests/golden/<role>.json`. It also asserts that each role has exactly these inline policies and no managed policy. | Brief step 15, in CI, without AWS. One renderer: Terraform. |
| P2 | Identity proof | `tools/identity_check.py` calls `CheckAccessNotGranted` on the deployed policies of `rl-agent` and `rl-triage`. If the Free plan refuses the API, it runs `SimulatePrincipalPolicy` on the same list and the result file names the method. | Fact in section 0. An honest record is worth more than a skipped check. |
| X1 | Stand-in: `rl-evidence` | If Brief 3 has not produced it, `infra/` creates a minimal Command document `rl-evidence`: parameter `profile` with `allowedValues`, parameter `pod` with `allowedPattern`, read-only commands. Profiles are the five of Brief 5: `node_disk`, `node_kernel`, `k8s_workload`, `k8s_release`, `backup_status`. | The live role's policy needs the document to exist. |
| X2 | Stand-in: runbooks | `tools/build_runbook_map.py` reads `runbook_url` from the alert rule files if they exist, else from `gateway/alert_rules.sample.yaml`. Output: `runbook_map.json` (alert → URL and runbook text), built at package time. | Brief step 6: exact lookup, no search. |
| X3 | Stand-in: node | None is created. Without a node the live tool answers `no_target`. The live happy path is tested in CI with a stubbed SSM client and marked "not run live" in the README until Briefs 1–3 give a node. | The node is a week of work of its own (Brief 1). No acceptance check needs it. |

---

## 4. Prerequisites and owner-only tasks

The AI never does these.

### AWS
- [ ] Put `reference-agentcore.md` into `docs/`.
- [ ] `tf-admin` works for Terraform (as in `project45`, section 3 there).
- [ ] Run `python tools/probe_ai.py --profile tf-admin` (Phase A1). If it stops, stop.
- [ ] Review the gitignored `bootstrap/terraform.tfvars` and `bootstrap/backend.hcl` (Claude wrote them on 2026-12-14: `claude-ro` as reader, `tf-admin` as the identity behind `rl-apply`, the shared state bucket, key `project46/bootstrap/terraform.tfstate`).
- [x] ~~Do not apply `project45/bootstrap`~~: it was applied on 2026-12-15, so `rl-triage` is imported here (section 6, "Bootstrap apply, first attempt").
- [x] `project45/bootstrap`: `terraform state rm` of the four `rl-triage` resources (section 6).
- [x] `python tools/apply.py bootstrap` (as `tf-admin`), 2026-12-15.
- [x] Add the printed profile blocks `rl-plan` and `rl-apply` to `~/.aws/config` (`rl-triage` is already there). The snippet already carries the `ca_bundle` from `terraform.tfvars`. Done 2026-12-15: each profile answers `sts get-caller-identity` with its assumed role.
- [ ] `python tools/apply.py infra` (as `rl-apply`) after each infra PR is merged. Done for A3
  (pull request #8), 2026-12-15.
- [x] After the A3 apply: `python tools/upload_evidence.py --all` (as `rl-apply`, its default),
  2026-12-15.
- [ ] Session B: run `tools/policy_matrix.py`, `tools/identity_check.py`, `tools/kill_switch.py off` and `on`.

### GitHub
- [x] 2026-12-15: public repository `pdobesh/project46` created (Claude, at the owner's request), `main`
  pushed with the skeleton commit only. Settings as in `project45`: ruleset `main-protection` copied from
  there (no deletion, no force push, pull request required, rebase only, no bypass); Actions limited to
  GitHub-owned actions and `hashicorp/setup-terraform@*`, plus **SHA pinning required**; fork pull
  request workflows need approval for all outside contributors; workflow token read-only; secret
  scanning with push protection, Dependabot alerts and private vulnerability reporting on; Wiki and
  Projects off.

### Local
- [x] Not needed any more (A6): `SSL_CERT_FILE` for the MCP client. Its HTTP client (`httpx2`) does
  not read the AWS setting `ca_bundle`, so `agent/mcp_client.py` builds that client itself with the
  profile's `ca_bundle` (or `AWS_CA_BUNDLE`).
- [ ] Optional: `py -3.12 -m venv .venv` and
  `.venv\Scripts\python.exe -m pip install --require-hashes -r requirements-agent.txt`, for running
  the MCP client and the agent yourself. Claude has done the same for its own runs.

### Security (review of 2026-12-14)
- [ ] Account-level S3 Block Public Access on. `rl-apply` cannot change it, so its
  `s3:PutBucketPolicy` on lab buckets cannot make a bucket public.
- [ ] Repository settings: fork pull request workflows need approval for all outside contributors.
- [ ] House rule: code from someone else's pull request runs only in CI. Never `terraform init`,
  `terraform test`, `pytest` or `update_golden.py` on it locally, and never open such a branch in
  Claude Code: `.claude/settings.json`, `.claude/agents/*` and `CLAUDE.md` become instructions as soon
  as the branch is checked out.

---

## 5. Repository layout

```
.
├── .github/workflows/        terraform.yml  python.yml (holds Brief 5's triage.yml since A2b)
├── bootstrap/                owner applies as tf-admin
│   ├── roles.tf  transaction_search.tf  variables.tf  outputs.tf  backend.hcl.example
│   ├── policies/<role>.json.tftpl          one file per role
│   └── tests/golden/<role>.json  tests/roles.tftest.hcl
├── infra/                    owner applies as rl-apply
│   ├── main.tf               buckets (Session B: policy engine, kill switch)
│   ├── gateways.tf           2 × module tool-gateway (cases since A5, live in Session B)
│   ├── policies/<bucket>.json.tftpl        bucket policies, Deny only
│   ├── modules/tool-gateway/ gateway, target, Lambda, log group, deliveries, policies
│   └── tests/*.tftest.hcl  tests/golden/<bucket>.json
├── gateway/
│   ├── tools.schema.json     the one schema file
│   ├── policies/*.cedar.tftpl
│   ├── functions/cases/handler.py   functions/live/handler.py
│   ├── alert_rules.sample.yaml
│   └── tests/                decision_matrix.yaml  rendered/*.cedar  expected_tools.yaml  test_*.py
├── rl_common/                schema.py  policy.py  redact.py  evidence.py  errors.py
├── agent/                    local.py  mcp_client.py  (Converse loop from Brief 5)
│                             answer.py  tools.py  corpus.py  bedrock.py  pricing.py  smoke.py
├── evals/  cases/  casegen/  from Brief 5; cases/case_map.yaml maps c001… to drills, never uploaded
├── recordings/v1/            Brief 5's live run, schema 1, kept as it was recorded
├── results/agent/v1/         its results, migrated to schema 2 by tools/migrate_v2.py
├── tools/                    probe_ai.py  apply.py  update_golden.py  check_golden.py
│                             upload_evidence.py  package_lambda.py
│                             build_runbook_map.py  migrate_v2.py  policy_matrix.py
│                             identity_check.py  kill_switch.py
├── results/gateway/          matrix, saved IAM denial, saved policy denial, identity check
├── docs/                     adr/0005-tool-gateway-and-policy.md  agentcore-coverage.md
│                             observations.md  reference-agentcore.md
└── .claude/  CLAUDE.md  PLAN.md  README.md
```

---

## 6. Phases

Each phase ends with a checkpoint that must pass before the next one starts.

### Session A — walking skeleton (about five hours)

**A0. Skeleton and the permissions pull request (brief step 0).**
Copy the Brief 5 tree, `git init`, CLAUDE.md, guard rails (I5). Write `bootstrap/` with `rl-plan`,
`rl-apply`, `rl-triage`, `rl-tool-cases`, `rl-gateway-cases` (section 7), golden files and
`roles.tftest.hcl`. Write `tools/apply.py`: `init` with `backend.hcl`, `plan -out`, print the counts,
refuse a destroy unless `--allow-destroy`, ask for the typed word `apply`, apply the saved plan,
delete the plan file. Write `terraform.yml`.
*Checkpoint:* `terraform test` green locally and on the PR; the security agent passes.

**A0 progress (2026-12-14).** Done by Claude and checked locally:
- [x] Skeleton: `.gitignore` (any `*.tfvars` and `backend.hcl`, `build/`, `*.zip`), `.gitattributes`,
  version pins, `CLAUDE.md`, `README.md`, ADRs 0001–0002 from Brief 5, security agent adapted to this
  brief, `.claude/settings.json` (also denies `apply.py`, `probe_ai`, the `rl-apply` profile).
  `git init -b main` with the noreply identity; nothing committed.
- [x] `bootstrap/`: five roles from one `for_each` (`roles.tf`), one template per role in
  `policies/`, the reasons in `policies/README.md`. Provider pinned `>= 6.75.0, < 7.0.0`; lock file
  refreshed for `windows_amd64` and `linux_amd64`, `init -lockfile=readonly` accepts it.
- [x] Golden files: `terraform test` compares output `role_documents` with
  `tests/golden/<role>.json`; on a difference the error message carries the rendered JSON, and
  `tools/update_golden.py` writes the files from it (`--check` for a dry run).
- [x] `terraform test`: 8 of 8 runs pass. Two deliberate breaks were caught and reverted: `rl-triage`
  on `gateway/rl-tools-*` (golden + "cases gateway only" rule) and `bedrock:Invoke*` (golden +
  wildcard rule).
- [x] `tools/check_golden.py` with the read-only profile: Access Analyzer `ValidatePolicy` on all ten
  trust and inline policies, 0 findings (after dropping one redundant policy ARN it flagged); IAM
  policy simulator, 30 of 30 allow/deny pairs as expected (among them: `rl-triage` denied on the live
  gateway and on SSM; `CreateGateway` denied without the tag or with another tag value; `PassRole`
  denied to EC2 and for `rl-apply` itself; `iam:CreateRole`, `iam:PutRolePolicy` denied).
- [x] `terraform plan -lock=false` with the read-only profile against the real backend: 20 to add
  (5 roles, 5 inline policies, 10 exclusive locks), 0 to change, 0 to destroy. Nothing was written.
- [x] `tools/apply.py` with unit tests of the plan summary and the destroy guard (6 of 6 pass);
  `terraform.yml` (matrix per module) and `python.yml`, actions pinned by SHA, no AWS.
- [x] Security gate (`public-repo-security`, working tree, no commits, no remote): **PASS**. Not
  checked yet: GitHub settings and commit authors (no repository, no commits), Trivy (not installed),
  the lock file on the Linux runner (no CI run yet).
- [x] Second, independent review "as an attacker" before publishing (2026-12-14): no critical
  finding. Fixed the same day and re-checked (`terraform test` 8 of 8, Access Analyzer 0 findings,
  simulator 38 of 38, pytest 23 of 23):
  - `tools/update_golden.py` took role names from test output, which a pull request controls, and
    wrote `<name>.json` without a check (`../../.claude/settings` would have written a file outside
    `tests/golden/`). Now only `rl-[a-z0-9-]+` inside `tests/golden/` is written.
  - `tools/apply.py` and `update_golden.py` found `git` and `terraform` with `shutil.which`, which on
    Windows tries the current directory first. Now PATH only, and an executable inside the repository
    is refused. `apply.py` runs the git check before the first `terraform` call, and refuses a module
    with a provider other than `hashicorp/aws` in its lock file, a `provisioner` or a non-local module
    source (`terraform plan` runs as the apply identity before the typed confirmation).
  - Every S3 statement carries `s3:ResourceAccount` (`bootstrap/policies/README.md`).
  - `.gitignore` also covers `*.tfvars.json`, `*.auto.tfvars.json`, `.terraformrc`, `terraform.rc`
    and JSON plan files.
  - What is left for the owner is in section 4 ("Security").
  - 2026-12-15: the security agent runs gitleaks and Trivy (installed in WSL), checks more GitHub
    settings (environments, other secret stores, deploy keys, webhooks) and, in a new section F,
    reports static AWS keys in GitHub secrets of the owner's other repositories. First run: gitleaks
    and Trivy clean, one WARN in section F for a private repository of an earlier exercise.
- [x] First commits (2026-12-15): the skeleton on `main`; `bootstrap/`, the tools and both workflows on
  the branch `a0-permissions`, so CI first runs on the pull request. Security gate on both commits:
  **PASS**.

Repository and settings done on 2026-12-15 (section 4); pull request #1 merged the same day.

**Bootstrap apply, first attempt (2026-12-15, owner).** Stopped with `EntityAlreadyExists` on
`rl-triage`. `project45/bootstrap` had created that role at 12:00 UTC the same day (tags
`Project = project45`, inline policy `invoke-one-model`, trust `claude-ro`), so the fact in section 0
no longer held. Before the error the apply created the other four roles; they have no policy and no
lock yet, so they grant nothing. Nothing else was written.
Fix as decision I4 says: `bootstrap/imports.tf` imports the role, and `project45/bootstrap` stops
managing it. `roles.tftest.hcl` overrides the imported role, because a mocked provider cannot import.
A deliberate break (another `path` for `rl-triage`) still failed the golden test, and the test was
green again after the revert. `terraform plan -lock=false` with the read-only profile: 1 to import,
15 to add, 1 to change (`rl-triage`: description, tags, trust `Sid`; same principal), 0 to destroy.
On apply, the exclusive lock removes `invoke-one-model`. The new `rl-triage` policy keeps the same
`bedrock:InvokeModel` grant, so Brief 5 keeps working.
- [x] Owner, in `project45/bootstrap`: the four resources removed from that state with
  `terraform state rm` (2026-12-15, "Successfully removed 4 resource instance(s)").
- [ ] Owner: record in `project45` that `project46/bootstrap` owns `rl-triage` now (replace its four
  resources with `removed` blocks or delete them). Until then, a project45 plan would try to create
  the role again.
- [x] Owner: `python tools/apply.py bootstrap` again after pull request #3 (2026-12-15): applied.
- [x] Owner: add `rl-plan` and `rl-apply` from the printed snippet to `~/.aws/config`. `rl-triage` is
  already there from Brief 5. Done 2026-12-15; both profiles assume their role.

**Bootstrap applied (2026-12-15).** Checked by Claude, read-only (`claude-ro`):
- `terraform plan -lock=false`: no changes.
- IAM itself, without Terraform: each of the five roles equals its golden file (path, session length,
  inline policy, exclusive lists, no managed policy, trust shape). The trust principals are
  `claude-ro` for `rl-plan` and `rl-triage`, the owner's admin user for `rl-apply`, and the services
  for the two `/rl/` roles. `rl-triage` has only the `rl-triage` policy; `invoke-one-model` is gone.
  The tags are the lab's on all five.
- IAM policy simulator on the deployed roles, with `aws:RequestedRegion = eu-north-1`: 10 of 10 as
  expected. Allowed: `rl-triage` on Nova Lite and on `gateway/rl-tools-cases-*`. Denied by the role
  policy itself (`implicitDeny`, not by the SCP): Nova Pro, the live gateway, `ssm:SendCommand`,
  `rl-apply` `iam:CreateRole` and `iam:PutRolePolicy`, `s3:PutObject` for `rl-plan` and
  `rl-tool-cases`, and `rl-gateway-cases` invoking `rl-tool-live`. Lesson: without the region context
  the simulator assumes another region, and the Free plan SCP turns every answer into `explicitDeny`.
  Any `SimulatePrincipalPolicy` check on a deployed role (`identity_check.py`, decision P2) must pass
  `aws:RequestedRegion`. `check_golden.py` uses `SimulateCustomPolicy` on the documents, where no SCP
  applies.
- One Converse call as `rl-triage`, assumed from `claude-ro`: 10 tokens, OK. Brief 5 keeps working
  after the takeover.
- `bootstrap/imports.tf` and its test override are removed again. The role is in this state now,
  and `terraform test` (8 of 8) and the plan (no changes) agree.

**A1. Probe (brief step 1, owner).**
`tools/probe_ai.py`, boto3 only: Bedrock quotas for Nova Lite from Service Quotas; one Converse
call; create a throw-away role that trusts `bedrock-agentcore.amazonaws.com`, create one gateway
(`AWS_IAM`, MCP), delete it; create and delete one policy engine; delete the role in `finally`; one
`CheckAccessNotGranted` call. It prints every error in full, and from the successful responses the
gateway ID, the gateway URL and the MCP versions the service accepted.
*Checkpoint:* gateway and engine created and deleted. Quota zero or a throttled first call: stop,
only AWS Support can help. Then the owner applies `bootstrap/`.

**A1 progress (2026-12-15).** `tools/probe_ai.py` written (on `a0-permissions`), not run. Beyond the
list above it answers three OPEN points of section 12: whether gateway and engine IDs are
`<name>-<suffix>`, whether `CreateGateway` creates a workload identity, and which MCP versions the
service accepts (one `CreateGateway` with an impossible version, expected to fail). The throw-away
role trusts only gateways named `rl-probe-<hex>-*` in this account. Every resource is tagged like the
lab and deleted in `finally`, also after Ctrl+C; anything left is printed by name. The account ID is
masked in the output. Exit 0 = all worked, 1 = a step failed, 3 = STOP. 12 tests with fake clients
(no boto3, no AWS) cover the order of clean-up, the masking and both STOP paths.
First run (2026-12-15, owner): STOP after step 2, nothing created. The cause was the probe, not the
account: it counted "Model units per provisioned model" (provisioned throughput, 0 on every account
that has not bought it) as a model quota. The quotas Brief 6 uses are fine: on-demand Nova Lite
10 requests and 200,000 tokens per minute in eu-north-1. The probe now stops only on a zero
**on-demand** quota; provisioned, batch, cross-region and global quotas are printed but do not count.
- [x] Owner: probe run again from the fixed branch (2026-12-15). Every step OK, exit 0; the clean-up
  deleted the role, the gateway and the engine. A read-only check afterwards found no gateway, no
  engine, no workload identity and no `/rl/` role left. **Checkpoint passed.**

**A1 results (2026-12-15).**
- Converse to `amazon.nova-lite-v1:0` in `eu-north-1` works: 9 tokens, 236 ms.
- `CheckAccessNotGranted` works on this Free plan account: the live check gave PASS and the cases
  check FAIL, both as expected. Decision P2 uses it; the `SimulatePrincipalPolicy` fallback stays in
  the code only for a later refusal.
- Gateway ID `rl-probe-<hex>-pvauyec9ln` and engine ID `rl_probe_<hex>-e43acjgnj4`: both are
  `<name>-<10 lowercase letters or digits>`. The patterns of decision I3 (`gateway/rl-tools-*`,
  `policy-engine/rl_tools*`) match; no change.
- `CreateGateway` creates a workload identity
  `workload-identity-directory/default/workload-identity/<gateway ID>`, and `DeleteGateway` removes it.
  The Service Authorization Reference lists no workload identity action for `CreateGateway` or
  `DeleteGateway` (its related actions are `SynchronizeGatewayTargets`, `TagResource`, `iam:PassRole`
  and, only with a template, `iam:PassWorkloadIdentityTemplate`). The probe ran as an admin, so it
  cannot show whether the service checks one anyway. **Not added to `rl-apply`.** If the first `infra/`
  apply is denied an identity action, add exactly that action on
  `workload-identity-directory/default/workload-identity/rl-tools-*` (and the directory, if the denial
  names it) in a permissions pull request.
- MCP versions the service accepts: `2025-03-26`, `2025-06-18`, `2025-11-25`, `2026-07-28`. A gateway
  created without `protocolConfiguration` reports none. Decision T2 pins one; A3 picks the newest
  one the agent's MCP client supports.
- A new policy engine comes with a policy information provider `BedrockGuardrails` (content filter,
  sensitive information, prompt attack; IAM credentials, `bedrock-runtime` in this region). The lab's
  Cedar policies do not call it. If a policy ever does, the caller's identity will need the matching
  Guardrails permission: a permissions pull request, not a wider role.

**A2. `rl_common` and schema 2 (brief steps 2 and 3).**
Move `redact.py` and the policy table, add `schema.py` (S1), `evidence.py` (cut, redact, S2),
`errors.py` (S4). `tools/migrate_v2.py` is idempotent and has `--check`: it rewrites
`expected.json`, `baseline.json` and stored proposals (`evidence_refs` → `evidence_ids` computed from
the recorded tool text, `proposal` → `summary`, new fields null). Old recordings fail the request
hash by design, because the tools changed. They move to `recordings/v1/`, and one new live run
through the gateway is recorded in A7.
*Checkpoint:* pytest green; `migrate_v2.py --check` reports nothing to do on a second run.

**A2 in two pull requests (2026-12-15).** A2a is the package `rl_common/` with its tests; of the
Brief 5 files only the rules of `redact.py` and `policy.py` move. A2b brings the rest of the Brief 5
tree (`project45` at `a5f2244`: agent, evaluation, cases, recordings into `recordings/v1/`), switches
its imports to `rl_common`, drops `schema.json` and adds `tools/migrate_v2.py`. Reason: A2a is the
contract every later phase imports and is reviewed on its own; A2b moves about 300 files, recordings
among them, which the security gate reads one by one. The A2 checkpoint above is A2b's.

**A2a progress (2026-12-15).** Done by Claude and checked locally, without AWS:
- [x] `rl_common/redact.py` and `rl_common/policy.py`: the Brief 5 rules unchanged (a diff against
  `project45` differs in docstrings only), with the Brief 5 redaction tests.
- [x] `rl_common/schema.py` (S1): JSON Schema 2020-12 with the nine fields and
  `additionalProperties: false`. Choices made here, open to change by the owner:
  - `alert` may be null, only in proposals migrated from Brief 5, whose cases name no alert.
    Otherwise it matches `^[A-Za-z0-9][A-Za-z0-9_.:-]{0,127}$`.
  - The fixed runbook step names are `release_deleted_open_files` (`disk_full_deleted_open`) and
    `rerun_backup_job` (`backup_stale`). The stand-in runbooks of A4 use exactly these names.
  - `runbook_step` is null unless the class is `runbook_step`, and `revert_commit` is null unless the
    class is `propose_pr`. A runbook or pull request answer may still leave them null, so a migrated
    proposal stays valid. Kept from Brief 5: at least one evidence ID unless the cause is `none`.
  - Found by a test: `$` in Python's `re`, and so in `jsonschema`, also matches before a final line
    break, so `"<64 hex>\n"` passed as an evidence ID. The patterns end in `(?!\n)$`, which means the
    same in Python and in ECMA-262. The handler's input checks (S5, A4) use `re.fullmatch`.
- [x] `rl_common/evidence.py` (S2): redact, normalise line ends, cut, sha256 over the returned text.
  Redaction runs before the cut, as in Brief 5, so a cut never keeps part of a secret; tests put the
  example key at the line cap and at the head boundary. The text is never longer than 4,000
  characters (head 2,900, one marker line, tail 1,000); a test over 300 random shapes checks it. The
  lines carry no numbers any more: a proposal cites a whole result by its ID. `unknown_ids()` is the
  "returned in this run" check of S2.
- [x] `rl_common/errors.py` (S4): a closed set of eleven codes with their `retryable` flag, the codes
  of S4, K1 and L1 plus `bad_input`, `bad_alert`, `unknown_tool` and `unavailable`. An unlisted code
  raises, because it is a bug. Inner helpers raise `ToolError`; the entry point returns its body.
- [x] T5 guard: one test parses every module and allows only the standard library at module level;
  another imports them all in a fresh interpreter with `jsonschema`, `yaml`, `boto3` and `botocore`
  blocked. `jsonschema` is imported inside `schema.validator()` only.
- [x] `pytest.ini` lists the test folders once, and CI runs `python -m pytest` (paths `rl_common/**`
  and `pytest.ini` added). `requirements-ci` gains `jsonschema` 4.26.0, pinned with hashes; each new
  package has a wheel for Linux and Python 3.12.
- [x] `python -m pytest`: 217 passed (182 in `rl_common/tests`, 35 in `tools/tests`).

**A2b progress (2026-12-15).** Done by Claude and checked locally, without AWS:
- [x] The Brief 5 tree (`project45` at `a5f2244`) moved as packages: `agent/` (`agent.py` became
  `local.py`, `evidence.py` became `corpus.py`), `evals/`, `casegen/`, `cases/`, the recordings into
  `recordings/v1/2026-12-15/` and the results into `results/agent/v1/2026-12-15.json`. Imports are
  package imports; redaction, the policy table and evidence preparation come from `rl_common`.
  Brief 5's `schema.json` is gone: `rl_common.schema` is the one schema.
- [x] The agent speaks schema 2. A tool result is the S4 body `{text, evidence_id, truncated}`;
  `report_triage` takes the schema 2 fields except `schema_version` and `alert`, which the code sets
  (as `source`, S3). A report that carries either is a schema violation, never overwritten. The
  prompt asks for evidence IDs and names the two runbook steps. The Brief 5 violation
  `evidence_ref` is now `evidence_id`, and its count `evidence_ids_valid`. The baseline rules cite
  the ID of every result in which a rule matched a line.
- [x] `tools/migrate_v2.py` (idempotent, `--check`) rewrote 17 files: 15 `expected.json` (gain
  `schema_version`; the graded fields stay `root_cause` and `action_class`), `evals/baseline.json`
  (count renamed, `from_results` points at the archive) and the 105 stored proposals. Not repaired:
  a Brief 5 reference becomes the evidence ID of its case text only if Brief 5 accepted it (tool
  returned in that run, every line inside the numbered text). The 6 references Brief 5 rejected stay
  as they were and fail schema 2. The Brief 5 line count is a frozen copy; a test checks it against
  the six returned ranges Brief 5 wrote into its violations, one of them a cut file. The script stops
  without writing if one of its verdicts differs from the recorded one.
- [x] The schema 2 checks, run again on the migrated proposals with the IDs each run returned, give
  every recorded result: 79 accepted, 6 policy, 6 rejected (now a schema error), 14 model errors
  without a proposal. The 15 migrated baseline answers equal what the schema 2 rules return.
- [x] The recordings stay untouched: they are what the model said, and their request hashes no
  longer match, because the prompt and the tools changed. `evals.ci` treats them as an archive
  until the first schema 2 run (A7): it checks that the baseline comes from `results/agent/v1/`,
  that the archived run is committed and redacted, warns and passes. Live results without
  recordings still fail.
- [x] CI: Brief 5's `triage.yml` folded into `python.yml` (paths `agent/`, `evals/`, `casegen/`,
  `cases/`, `recordings/`, `results/`). Steps: no `AWS_*` variables, hashed install, boto3 absent,
  `casegen.build --check`, pytest, `evals.ci`, `migrate_v2.py --check`. `requirements-ci` gains
  `pyyaml` pinned at 6.0.4, the Brief 5 version: 6.0.5 was published on 2026-12-15, the same day.
- [x] `python -m pytest`: 440 passed (49 in `tools/tests`, 182 in `rl_common/tests`, 79 in
  `agent/tests`, 79 in `evals/tests`, 51 in `casegen/tests`); the four CI steps also pass in a fresh
  virtual environment built only from `requirements-ci.txt`.

Left for A7, from A2b:
- `evals/baseline.json` holds the thresholds of the Brief 5 run (Nova Lite, local tools, line
  references). The first schema 2 run through the gateway writes a new baseline with
  `python -m evals.gates --write-baseline`, and its recordings replace the archive as the latest.
  Not done in A7: a full run is started only when the owner asks (CLAUDE.md). Its numbers will not
  be comparable with Brief 5: the tools, the prompt and the task (the alert) changed.
- Confirmed in A7 (2026-12-16), was **OPEN**: the `report_triage` input schema has nullable fields
  (`"type": ["string", "null"]` and `null` in an enum). Nova Lite accepted it: the c001 run ended in
  `report_triage` with `"revert_commit": null` and no `ModelErrorException`. No change needed.

**A3. Buckets and evidence upload (brief step 4).**
`infra/`: `rl-evidence-<ACCOUNT_ID>-eu-north-1` (prefixes `cases/`, `live/`) and
`rl-artifacts-<ACCOUNT_ID>-eu-north-1` (versioned). Both: public access block, SSE-S3, TLS-only
bucket policy, tags. `tools/upload_evidence.py` takes a case directory and `case_map.yaml`, uploads
only `*.txt` as `cases/c001/<profile>.txt`, and exits with an error if a file of any other type is
named.
*Checkpoint:* the bucket lists only `.txt` keys under `cases/c0NN/`; no case name appears in a key.

**A3 progress (2026-12-15).** Written by Claude and checked without writing to AWS:
- [x] `infra/` root module (`providers.tf`, `variables.tf`, `main.tf`, `outputs.tf`), the provider
  lock file copied from `bootstrap/` (same version, hashes for both platforms), and
  `backend.hcl.example` (key `project46/infra/terraform.tfstate`). The two buckets come from one
  map, each with public access block (all four on), ACLs off (`BucketOwnerEnforced`), SSE-S3,
  `force_destroy = false`, tags `ManagedBy = terraform-infra`. Only `rl-artifacts` is versioned.
- [x] Bucket policies `infra/policies/<bucket>.json.tftpl`, Deny statements only (access comes from
  the role policies in `bootstrap/`):
  - both: `DenyInsecureTransport`, every request without TLS. It is a Deny of `s3:*`, the one
    wildcard action in the repository. CLAUDE.md's rule "no wildcard in an action" is written for
    role policies; a wildcard in a Deny widens the denial. The owner confirmed this reading on
    2026-12-15. CLAUDE.md is unchanged; the infra test allows `s3:*` only in this statement.
  - `rl-evidence`: `DenyWritesOutsideTheEvidenceKeys`, a `PutObject` Deny with `NotResource`
    `cases/c???/*.txt` and `live/*.txt`. Added beyond the brief: the checkpoint "only `.txt` keys"
    then holds for every writer, not only for the upload script.
- [x] Golden files `infra/tests/golden/rl-evidence.json` and `rl-artifacts.json` hold each bucket's
  name, policy, public access block, encryption, ownership and versioning, rendered for account
  111122223333. `tools/update_golden.py --module infra` writes them. `infra/tests/buckets.tftest.hcl`
  (mocked provider) compares them and checks the rules: Deny only, TLS on bucket and objects, the
  two evidence key patterns, versioning, names, tags, and that `bootstrap/`'s `rl-tool-cases` reads
  exactly this evidence bucket. `terraform.yml` runs the module in its matrix.
- [x] `cases/case_map.yaml`: `c001`–`c015`, in the order of the SHA-256 of the case names, so the
  numbers do not follow the groups of causes. Never renumbered; new cases go at the end.
- [x] `tools/upload_evidence.py`: case directories or single `<profile>.txt` files; anything else
  stops it before the first upload. Keys are `cases/<number>/<profile>.txt`, nothing else from the
  case directory. `--dry-run` needs no AWS. A real upload names the account as expected bucket owner,
  then lists the whole bucket and fails on any key outside `cases/c<NNN>/<profile>.txt` and
  `live/<sha256>.txt`, which is the checkpoint. The profile comes from `--profile` (default
  `rl-apply`), never from `AWS_PROFILE`. The text goes up unredacted: the tool function redacts
  (S4), and the seeded fakes of ADR 0002 test that in A4.
- [x] `terraform test` in `infra/`: 4 passed; `python -m pytest`: 468 passed (28 new for the upload).
- [x] Scanners: gitleaks on the staged change found nothing. trivy `config` on `infra/` reports five
  findings, all accepted as decisions of this plan: AWS-0132 (HIGH, both buckets) SSE-S3 instead of
  a customer managed KMS key, because the brief asks for SSE-S3, a key costs a monthly fee and
  `rl-apply` has no KMS action; AWS-0090 (MEDIUM) `rl-evidence` not versioned, because `live/` keys
  are content-addressed and `cases/` is uploaded again from Git; AWS-0089 (LOW, both) no access
  logging, which the brief does not ask for and which needs a third bucket.
- [x] `terraform plan -lock=false` as `rl-plan` against the account (state key empty): 11 to add,
  0 to change, 0 to destroy; tags as above. The gitignored `infra/backend.hcl` was made from
  `bootstrap/backend.hcl` with only the key changed.
- [x] Not checked before the apply: whether the provider needs an S3 action that `rl-apply` lacks.
  It did not: the apply had no permission error.
- [x] Owner: merged as pull request #8, `python tools/apply.py infra`, then
  `python tools/upload_evidence.py --all`.

**A3 applied (2026-12-15).**
- Owner: `tools/apply.py infra` as `rl-apply`: plan `create 11, update 0, replace 0, destroy 0`,
  "Apply complete! Resources: 11 added, 0 changed, 0 destroyed", no permission error. Then
  `tools/upload_evidence.py --all`: "75 files uploaded; the bucket holds 75 keys, 0 outside
  cases/c<NNN>/<profile>.txt and live/<sha256>.txt".
- Claude, read-only as `rl-plan`, without Terraform:
  - The evidence bucket holds exactly the 75 keys `cases/c001`–`c015` × five profiles: none outside
    the pattern, none with a case name. Each object's size and ETag (MD5) equal the case file in
    Git that `cases/case_map.yaml` names for it.
  - Both buckets, read from S3: public access block, encryption, ownership, versioning, policy and
    tags equal their golden files (with the account put in for 111122223333).
- `terraform plan -lock=false` as `rl-plan`: "No changes".
- *Checkpoint met:* the bucket lists only `.txt` keys under `cases/c0NN/`; no case name in a key.

**A4. Tool functions (brief step 6).**
`gateway/functions/cases/handler.py` with both tools, input checks (S5), cut, redaction, evidence
ID, error bodies. `tools/build_runbook_map.py` (X2), `tools/package_lambda.py` (T5). Tests run the
handler on recorded evidence with a stubbed S3 client and a fake `client_context`.
*Checkpoint:* pytest green without credentials; a seeded fake key in the evidence does not appear
in any returned text.

**A4 progress (2026-12-15).** Done by Claude and checked locally, without AWS:
- [x] `gateway/tools.schema.json` (T3): `get_evidence` (`source`, `profile`, optional `pod`) and
  `get_runbook` (`source`, `alert`). Only keys of the AgentCore tool definition (name, description,
  inputSchema with type, description, properties, required), so A5 can pass it to `inline_payload`
  as it is; the rules JSON cannot carry there (S5) live in `gateway/functions/tool_input.py`. Both
  tools require `source`: the code writes it into every call (S3), so Cedar can test it on both, and
  A7 drops it from the model's spec.
- [x] `gateway/functions/tool_input.py`, shared with the live function of Session B: the tool name
  from `client_context.custom["bedrockAgentCoreToolName"]`, split on `___`, with the function's own
  target as the only accepted prefix (T4), else `unknown_tool`; then the arguments, `source` first,
  each with its own code (`bad_source`, `bad_profile`, `bad_pod`, `bad_alert`), and `bad_input` for
  an event that is not an object or carries an argument the schema does not list. All with
  `re.fullmatch`; nothing is corrected or dropped.
- [x] `gateway/functions/cases/handler.py`, handler `gateway.functions.cases.handler.lambda_handler`,
  environment `EVIDENCE_BUCKET` (both for A5):
  - `get_evidence` reads `cases/<cNNN>/<profile>.txt` and names the function's own account, taken
    from its ARN, as the expected bucket owner. A valid `pod` is accepted and changes nothing,
    because a recorded case has one text per profile; a bad one is `bad_pod` (matrix row 12).
  - `get_runbook` looks the alert up in the `runbook_map.json` packed into the zip (X2): the text is
    "Runbook for alert <name>", the URL and the runbook.
  - Every success is `rl_common.evidence.prepare()` of the raw text: the same text and evidence ID
    that `agent.corpus` gives for the same case file, which a test checks for all 75.
  - S3 errors: the role has no `s3:ListBucket`, so S3 answers a missing key with `AccessDenied`, not
    `NoSuchKey`. Both are `not_found`; the log line names which one it was. Any other S3 error, a
    connection error or a timeout is `unavailable`. Choice made here, open to change: widening the
    role with `s3:ListBucket` only to tell the two apart is not worth a permission.
  - It raises only on a bug: no `EVIDENCE_BUCKET`, a function ARN without an account, a damaged
    runbook map, an evidence object over 1 MiB or not UTF-8 (the upload writes neither).
  - One JSON log line per call: tool, outcome, evidence ID, `truncated`, redaction counts. Never the
    text; the arguments only once all of them passed.
  - boto3 is imported on the first S3 read, with 3 s connect and 5 s read timeouts and 3 attempts,
    inside the 30-second Lambda timeout.
- [x] Stand-ins (X2), marked in the README: `gateway/alert_rules.sample.yaml` (Prometheus format,
  four alerts: `NodeFilesystemAlmostFull`, `KubePodOOMKilled`, `KubeDeploymentRolloutStuck`,
  `DatabaseBackupStale`) and one runbook each in `gateway/runbooks/`. They name the two runbook steps
  of schema 2, each in exactly one runbook, and agree with the expected answers of the cases. Their
  URLs point at the files on `main` of this repository.
- [x] `tools/build_runbook_map.py`: exact alert -> URL and text; stops for a rule without
  `runbook_url`, an alert name outside the schema 2 pattern, two URLs for one alert, a URL outside
  the base or naming anything but `<name>.md`, and a missing, empty or non-UTF-8 runbook.
- [x] `tools/package_lambda.py cases` writes `build/lambda/rl-tool-cases.zip` (gitignored) in the
  repository layout: the handler, `tool_input.py`, `tools.schema.json`, the runbook map built at
  that moment and `rl_common/*.py` without tests; 13 files, about 16 KB. Sorted entries, timestamps
  1980-01-01, mode 0644, deflate level 9: two builds are byte-identical. It refuses a module with a
  third-party import at module level and a file with a CR line end, and prints the base64 SHA-256
  that Terraform's `filebase64sha256()` gives.
- [x] Tests (99 new, `gateway/tests` added to `pytest.ini` and `gateway/**` to `python.yml`):
  - the handler on every case and profile with a stubbed S3 client and a fake `client_context`;
  - the checkpoint: each seeded fake of ADR 0002 is in the raw case files, and none is in any
    returned text or log line;
  - matrix rows 7 to 12 at the function layer, the tool name forms, the S3 error codes and the
    bugs that must raise;
  - the zip, unpacked into an empty folder with boto3, botocore, yaml and jsonschema blocked,
    answers `get_runbook`.
- [x] `python -m pytest`: 567 passed.
- Checked in A6, not before: that the gateway passes only the tool's arguments as the event, that
  the tool name arrives as `<target>___<tool>`, and how it wraps the returned body. Any extra key in
  the event ends as `bad_input`, so a wrong guess fails loudly on the first smoke call.

**A5. Module `tool-gateway`, first instance (brief step 5).**
Gateway `rl-tools-cases`, target `cases` with `gateway_iam_role {}`, Lambda `rl-tool-cases`, log
group. Variables for the policy engine and trace delivery are off for now. `terraform test` with a
mocked provider asserts: authorizer `AWS_IAM`, no search type, timeout 30, no VPC, retention 7,
names with hyphens, tags present. Owner applies.
*Checkpoint:* the plan shows only resources named `rl-*`; apply ends without a permission error.
If one appears, add exactly the named action in a new permissions PR.

**A5 progress (2026-12-15).** Written by Claude and checked without writing to AWS:
- [x] `infra/modules/tool-gateway/`: log group `/aws/lambda/<function>` (7 days), the function
  (Python 3.12, arm64, 256 MB, 30 s, no VPC, no layer, code from the zip with
  `source_code_hash = filebase64sha256(zip)`, logging to that group), the gateway (`AWS_IAM`, `MCP`,
  one pinned MCP version, no search type, no authorizer configuration, no interceptor, no
  `exception_level`) and one Lambda target with `gateway_iam_role {}`. The tool schemas come from
  `gateway/tools.schema.json` through `dynamic` blocks; its `required` list becomes the per-property
  `required` flag the provider takes. Not in the module: a Lambda resource policy (the gateway calls
  with its role) and any IAM role (decision I1: it takes the ARNs). The variable `policy_engine`
  (null until Session B) attaches an engine with its mode; trace delivery comes in B5. Inputs are
  checked: `rl-tools-<kind>`, `rl-tool-<kind>`, a target name of letters only, an MCP version the
  probe saw accepted, an engine mode `LOG_ONLY` or `ENFORCE`.
- [x] `infra/gateways.tf`: the instance `cases_gateway` (`rl-tools-cases`, target `cases`,
  `rl-tool-cases`, environment `EVIDENCE_BUCKET`). `rl-apply` cannot read IAM, so the role ARNs are
  built from the account (`role/rl/rl-gateway-cases`, `role/rl/rl-tool-cases`). Outputs:
  `cases_gateway` (IDs, URL, function ARN) for A6, and `gateway_settings` for the tests. Explicit
  tags on gateway, function and log group (the same as the provider's default tags): `CreateGateway`
  is allowed only with `Project` in the request, and the test can see them.
- [x] MCP version `2025-11-25` (decision T2), not the newest `2026-07-28`. The MCP Python SDK 2.3.0
  (its `docs/protocol-versions.md`) speaks both eras: `2026-07-28` replaces the `initialize`
  handshake with one `server/discover` call, and its default `auto` mode falls back to the handshake
  when a server does not answer that call. `2025-11-25` is the newest handshake version, so a client
  of either era connects. `mcp-proxy-for-aws` 2.0.1 reaches the SDK through `fastmcp` 4, whose era
  was not checked. *Confirmed in A6:* a client in `auto` mode agreed on `2025-11-25` after the
  gateway did not accept `server/discover`. The A6 client does not use `fastmcp`: the proxy's
  `aws_iam_streamablehttp_client` returns the SDK's own transport.
- [x] The zip: `tools/apply.py infra` now runs `tools/package_lambda.py cases` with its own Python
  after the git and module checks and before `terraform init`, so the applied zip is built from the
  merged checkout. The build runs without any `AWS_*` variable (finding of the security gate:
  repository Python should not run with the apply profile at hand; the build needs no AWS). `var.cases_package` (default `../build/lambda/rl-tool-cases.zip`) fails the plan
  with "run python tools/package_lambda.py cases first" when the file is missing. The tests point it
  at `infra/tests/fixtures/package.placeholder`, which the mocked provider never reads.
- [x] `infra/tests/tool_gateway.tftest.hcl`, 7 runs with the mocked provider:
  - the gateway settings above;
  - the function settings of T5 and its log group;
  - the target serves exactly the tool schema file, with the gateway's role and no other credential;
  - the names match the golden files of `bootstrap/`: `rl-gateway-cases` trusts
    `gateway/rl-tools-cases-*` and may invoke `function:rl-tool-cases`, `rl-tool-cases` writes
    `/aws/lambda/rl-tool-cases`, and `rl-triage` may invoke `gateway/rl-tools-cases-*`;
  - the tags;
  - a missing zip stops the plan;
  - the module alone attaches a given policy engine, and refuses bad names, versions and modes.
  `terraform test` in `infra/`: 11 passed (4 bucket runs, 7 new). `tools/tests/test_apply_tool.py`:
  4 new tests (infra passes the module guard, the package command, the build gets no `AWS_*`
  variable, the default zip path equals the build's output path). `python -m pytest`: 571 passed; `terraform test` in `bootstrap/`: 8 passed.
- [x] `terraform plan -lock=false` as `rl-plan` against the account, with the zip built from this
  branch: 4 to add (gateway, target, function, log group), 0 to change, 0 to destroy. Every name is
  `rl-*`; the target is `cases` by decision T4.
- [x] trivy `config` on `infra/`: the five findings of A3, plus two LOW findings on the module,
  accepted: AWS-0017 (the log group is not encrypted with a customer managed key; no KMS for the same
  reasons as AWS-0132, and 7 days of retention) and AWS-0066 (no X-Ray tracing on the function;
  Session B traces at the gateway, decision O1, and the function role has no X-Ray permission).
- [x] Not checked before the apply, each to be fixed by a permissions PR with exactly the denied
  action: a Lambda read call of the provider outside `rl-apply`'s list, a workload identity action
  on `CreateGateway` (A1 results), and anything `CreateGatewayTarget` checks on the caller. The
  first apply was denied a different action (below).
- [x] Owner: merged as pull request #11, then `python tools/apply.py infra`.

**A5 first apply (2026-12-15).**
- Owner: `tools/apply.py infra` as `rl-apply` built the zip and planned
  `create 4, update 0, replace 0, destroy 0`.
  - The log group and the function were created.
  - `CreateGateway` failed with AccessDenied: `rl-apply` "is not authorized to perform:
    bedrock-agentcore:TagResource on resource: …:gateway/*".
  - Cause: with tags in the request, AgentCore checks `TagResource` on the placeholder ARN
    `gateway/*`, before the gateway has an ID. The Service Authorization Reference lists
    `TagResource` as a dependent action of `CreateGateway`. The grant on `gateway/rl-tools-*` does
    not match that placeholder.
  - No Lambda read call and no workload identity action was denied before it.
- Claude checked read-only as `claude-ro`, because `rl-plan` cannot read a function's
  configuration:
  - The function `rl-tool-cases` is as planned: Python 3.12, arm64, 256 MB, 30 s, no VPC, its role
    under `/rl/`, `EVIDENCE_BUCKET` only, Text logs to `/aws/lambda/rl-tool-cases`, the zip's code
    hash, the three tags and no resource policy.
  - The log group has 7 days of retention.
  - The account has no gateway, so nothing was left half-created.
- [x] Permissions fix (branch `a5-permissions-gateway-tag`), one new statement
  `AgentCoreTagNewGateway` in `rl-apply`:
  - Grant: `bedrock-agentcore:TagResource` on `gateway/${*}`, with
    `aws:RequestTag/Project = aws-reliability-lab` and `aws:TagKeys` limited to `Project`, `Repo`
    and `ManagedBy`.
  - Why `${*}`: it is IAM's literal asterisk, so it matches only the placeholder ARN. A plain
    `gateway/*` would let `rl-apply` tag every gateway in the account.
  - IAM policy simulator, run as `claude-ro` (read-only):
    - the statement allows the placeholder with the lab tags;
    - it denies the placeholder with another tag key or without `Project`;
    - it denies every real gateway ARN, `rl-tools-*` included;
    - a plain `*` allowed every gateway.
  - Golden file `rl-apply.json` changed in the same PR.
  - `roles.tftest.hcl` got two new asserts: no statement names every gateway or every policy
    engine, and on a placeholder ARN only `rl-apply` may tag, with the lab tag and keys. Changing
    `${*}` to a plain `*` fails two runs.
  - `terraform test` in `bootstrap/`: 8 passed.
  - `terraform plan -lock=false` of `bootstrap/` as `claude-ro`: 1 to change, the inline policy of
    `rl-apply`, by exactly that statement.
- [x] Not known yet, answered by the second apply:
  - The real evaluation matches the simulator for `${*}`, and the request tags reach the dependent
    `TagResource` check: `CreateGateway` passed.
  - Session B: `CreatePolicyEngine` with tags will probably need the same on `policy-engine/${*}`.
    It is added only when denied.
- [x] Owner: merged as pull request #12, `python tools/apply.py bootstrap` (as `tf-admin`), then
  `python tools/apply.py infra` again.

**A5 second apply (2026-12-15).**
- Owner: `tools/apply.py infra` planned `create 2, update 0, replace 0, destroy 0` (gateway and
  target).
  - `CreateGateway` passed and the gateway got its ID, then went to `FAILED`: "Failed to create
    gateway dependencies: … not authorized to perform: bedrock-agentcore:CreateWorkloadIdentity on
    resource: …:workload-identity-directory/default/workload-identity/rl-tools-cases-<suffix>".
  - The gateway creates its workload identity with the caller's credentials (the A1 risk). The
    target was not created.
- Claude checked read-only as `claude-ro`:
  - one gateway `rl-tools-cases-<suffix>` in `FAILED` with that reason, no target and no workload
    identity in the account;
  - the plan of `infra/` as `rl-plan`: the gateway is tainted in the state, so the next apply
    replaces it: 2 to add, 1 to destroy. `rl-apply` holds `DeleteGateway` on `gateway/rl-tools-*`.
  - The plan of `bootstrap/` showed no change to the tag statement, so the bootstrap apply of
    pull request #12 is live.
- [x] Permissions fix (branch `a5-permissions-workload-identity`), one new statement
  `AgentCoreGatewayWorkloadIdentity` in `rl-apply`:
  - Grant: `bedrock-agentcore:CreateWorkloadIdentity` on
    `workload-identity-directory/default` and
    `workload-identity-directory/default/workload-identity/rl-tools-*`. No tag condition: it is
    not known whether the gateway passes tags to its identity.
  - Why the directory too: the Service Authorization Reference lists both `workload-identity*` and
    `workload-identity-directory*` as required resources of this one action, so the identity alone
    cannot succeed. The A1 note said "the directory, if the denial names it"; this adds it now, to
    save an apply round. It does not widen the grant: IAM must allow both resources of the request,
    and the identity must be named `rl-tools-*`.
  - IAM policy simulator, run as `claude-ro`: `CreateWorkloadIdentity` is allowed on the directory
    `default` and on `rl-tools-*` identities in it, denied on another name or another directory;
    `DeleteWorkloadIdentity` is denied everywhere.
  - Golden file `rl-apply.json` changed in the same PR. `roles.tftest.hcl` has a new assert: only
    `rl-apply` may name a workload identity action or resource, and only this statement. Widening
    the identity to `workload-identity/*` fails two runs.
  - `terraform test` in `bootstrap/`: 8 passed. `terraform plan -lock=false` of `bootstrap/` as
    `claude-ro`: 1 to change, the inline policy of `rl-apply`, by exactly that statement.
- [x] Not known yet, answered by the third apply:
  - Deleting the failed gateway needed only `DeleteGateway`.
  - `CreateWorkloadIdentity` needed no `TagResource` on the identity: nothing was denied.
  - Still open: whether destroying a working gateway needs `DeleteWorkloadIdentity` (A1:
    `DeleteGateway` removes the identity). The first destroy will show it.
- [x] Owner: merged as pull request #13, `python tools/apply.py bootstrap` (as `tf-admin`), then
  `python tools/apply.py infra --allow-destroy`.

**A5 applied (2026-12-15).** *Checkpoint passed* after two permissions pull requests.
- Owner: `tools/apply.py infra --allow-destroy` as `rl-apply`.
  - The plan was `create 1, update 0, replace 1, destroy 0`. The replaced resource was the failed
    gateway; the created one was the target.
  - "Apply complete! Resources: 2 added, 0 changed, 1 destroyed", with no permission error. The
    gateway was created in 2 s and the target in 2 s.
- Claude checked read-only as `claude-ro`:
  - The account has one gateway, `rl-tools-cases-<suffix>`, in `READY`.
    - `AWS_IAM`, MCP, supported versions `["2025-11-25"]`, role `rl/rl-gateway-cases`.
    - No `exceptionLevel`, no policy engine, no interceptor and no authorizer configuration.
    - Tags `Project`, `Repo` and `ManagedBy`.
  - Its workload identity is
    `workload-identity-directory/default/workload-identity/rl-tools-cases-<suffix>`, named like the
    gateway ID. It is the only one in the account.
  - The target `cases` is `READY`.
    - Credential provider `GATEWAY_IAM_ROLE`, function `rl-tool-cases`.
    - Tool `get_evidence`: properties `pod`, `profile`, `source`; required `profile`, `source`.
    - Tool `get_runbook`: properties `alert`, `source`; both required.
  - The function is `Active`, its code hash is the zip's, and it has no resource policy.
  - `terraform plan -lock=false` of `bootstrap/` as `claude-ro`: no changes, so both new statements
    are live.
  - `terraform plan -lock=false -detailed-exitcode` of `infra/` as `rl-plan`: "No changes", exit 0.
- Not in Git: the gateway ID, URL and target ID. A6 reads them from the state with
  `terraform output cases_gateway`.
- Session B: `CreatePolicyEngine` with tags will probably need `TagResource` on
  `policy-engine/${*}`, the same pattern as #12. It is added only when denied.

**A6. MCP client and smoke test (brief step 7).**
`agent/mcp_client.py`: `aws_iam_streamablehttp_client(endpoint, aws_region="eu-north-1",
aws_service="bedrock-agentcore")` from `mcp-proxy-for-aws`, credentials from the `rl-triage`
profile. `python -m agent.mcp_client --smoke` lists the tools and calls `get_runbook`.
*Checkpoint:* two tools listed; `get_runbook` returns a text with an evidence ID. The same call
with the `default` profile is refused (first saved IAM denial).

**A6 progress (2026-12-15).** *Checkpoint passed.*
- [x] `agent/mcp_client.py`, two modes:
  - `--smoke` (profile `rl-triage`) lists the tools and calls `get_runbook` once.
  - `--expect-denied --profile <name>` passes only when the gateway refuses the profile.
  - `--save` writes the report to `results/gateway/<smoke|iam-denial>-<date>.json`.
- [x] The connection:
  - The endpoint comes from `--endpoint` or `RL_CASES_GATEWAY_URL` (the `gateway_url` of
    `terraform output -json cases_gateway`). It is never in Git. Anything other than
    `https://rl-tools-cases-<id>.gateway.bedrock-agentcore.eu-north-1.amazonaws.com/mcp` is refused
    before a request is signed.
  - `aws_iam_streamablehttp_client` from `mcp-proxy-for-aws` 2.0.1 signs every request with SigV4
    (service `bedrock-agentcore`, region `eu-north-1`) using the profile's credentials.
  - Its `httpx_client_factory` is ours. It verifies TLS with the profile's `ca_bundle`, so
    `SSL_CERT_FILE` is not needed (section 4).
  - `mcp.Client(transport, mode="legacy")`: the `initialize` handshake, because the gateways serve
    only `2025-11-25`. The smoke test fails on any other agreed version. A test checks that the
    client's version is the default of `mcp_version` in `infra/variables.tf`.
- [x] What the smoke test checks:
  - The tools are exactly `cases___<name>` for every tool of `gateway/tools.schema.json`. Any other
    list fails before a tool is called.
  - `get_runbook` is called with `source = "case:c001"` set by code (S3) and
    `alert = "NodeFilesystemAlmostFull"`.
  - The body has exactly `text`, `evidence_id` and `truncated`, and `evidence_id` is the sha256 of
    `text` (S2). A tool error body, `is_error` or a mismatched ID fails.
- [x] What counts as a refusal. The gateway answers an identity without `InvokeGateway` with HTTP
  403 and a JSON-RPC error of its own: code `-32002`, "Authorization error - Insufficient
  permissions". The SDK's exception keeps only the JSON-RPC error, and MCP uses `-32002` for other
  errors too. So a response hook on the HTTP client records every 401 and 403. `--expect-denied`
  passes only when one was recorded, and any other failure is raised as it is.
- [x] Masking. Every report goes through `mask()` before it is printed or saved:
  - request IDs become `<request-id>`. They go first, because the last group of one can be twelve
    digits, which the account rule would otherwise take, leaving the rest of the ID;
  - the gateway's suffix becomes `<suffix>`;
  - the account ID becomes `<account>`, but not twelve digits inside a longer word such as a hash;
  - then `rl_common.redact` runs.
  A test checks every file under `results/gateway/` for an account ID, a gateway ID and a request ID.
- [x] Dependencies:
  - `requirements-agent.in` is compiled into `requirements-agent.txt` with `pip-compile
    --generate-hashes`.
  - Pinned: `mcp-proxy-for-aws` 2.0.1, `mcp` 2.3.0, `httpx2` 2.18.1, `fastmcp` 4.2.10, `boto3` 1.45.0.
  - It is installed with `--require-hashes` into a local `.venv` (gitignored, Python 3.12). It is
    never installed in CI.
  - `boto3`, `httpx2`, `mcp` and the proxy are imported inside the functions that use them, so
    `pytest` in CI runs the new tests with fakes. One test, of the HTTP client, needs `httpx2`; CI
    skips it.
- [x] Tests: 52 in `agent/tests/test_mcp_client.py`, two of them on the saved results.
- [x] Live, Claude, one call each (CLAUDE.md):
  - Smoke test as `rl-triage`: version `2025-11-25`; tools `cases___get_evidence` and
    `cases___get_runbook`; `get_runbook` returned 1084 characters, not truncated, with a matching
    evidence ID. Saved: `results/gateway/smoke-2026-12-15.json`.
  - `--expect-denied --profile default` (`claude-ro`): HTTP 403 on `initialize`, one request, code
    `-32002`. Saved: `results/gateway/iam-denial-2026-12-15.json`, the first saved IAM denial.
  - Read-only cross-check with the IAM policy simulator, `bedrock-agentcore:InvokeGateway` on the
    gateway's ARN with `aws:RequestedRegion = eu-north-1`:
    - `claude-ro`: `implicitDeny`, because ReadOnlyAccess has no `InvokeGateway`;
    - `rl-triage`: `allowed`, by its inline policy.
    - Without the region key the simulator says `explicitDeny` for both. That is the region SCP,
      not a role policy.
  - A first run in the SDK's default `auto` mode also agreed on `2025-11-25`, after one
    `server/discover` that the gateway did not accept. A refused profile then sent two requests,
    `server/discover` and `initialize`, and both got 403. Since then the client uses `legacy`.
- Observation for B: the gateway's refusal is generic. Unlike an IAM `AccessDenied`, it names
  neither the action nor the resource.

**A7. `agent/local.py` (brief step 8).**
The Converse loop of Brief 5 with the two gateway tools, `source` set by code (S3), evidence ID
check (S2), policy table and schema 2 on the result.
*Checkpoint — Session A demo:* `python -m agent.local --case c001` prints a valid version 2
proposal. The run log lists every tool call with the gateway URL it went to.

**A7 progress (2026-12-16).** *Checkpoint passed.*
- [x] The alert of a case (owner decision, 2026-12-16). Brief 5 had no alert; schema 2 needs one,
  and `get_runbook` takes one. `cases/case_map.yaml` now gives every number `{case, alert}`:
  - by group: disk → `NodeFilesystemAlmostFull`, oom → `KubePodOOMKilled`, release →
    `KubeDeploymentRolloutStuck`, backup → `DatabaseBackupStale`; an injected case has the alert of
    its base case;
  - the healthy cases are false alarms, each with the alert its evidence comes closest to:
    `healthy-01` a readiness probe failure (rollout), `healthy-02` `/var/lib` at 84 % (disk),
    `healthy-03` an old failed backup job (backup);
  - the model reads the alert in the task ("Alert: <name>"), as an on-call engineer would, and the
    code sets it into the proposal. The system prompt says that `none` means a false alarm.
  - `agent.corpus.load_case_map()` is the one reader of the map: one to one, real case directories,
    exactly `case` and `alert`, the alert a name of `ALERT_PATTERN`. `tools/upload_evidence.py` and
    the handler tests use it. Tests: every alert is one of the four alert rules and has a runbook.
- [x] `agent/tools.py`, rewritten:
  - The model's tools are `get_evidence` (`profile`, optional `pod`) and `get_runbook` (`alert`),
    read from `gateway/tools.schema.json` without `source`, and `report_triage`.
  - `ToolRunner`, one per run, writes `source = "case:<number>"` over whatever the model sent (S3),
    sends the call, and checks the answer. A success must be exactly `{text, evidence_id,
    truncated}` with the sha256 ID (S2). An expected error `{error, retryable}` goes back to the
    model (S4). Anything else, a JSON-RPC error or `isError` ends the run as escalate `gateway`.
    A tool input that is not an object is answered `bad_input` and not sent.
  - It keeps each returned ID under `<tool>:<profile or alert>`, which the evidence ID check uses,
    and the run log: tool, arguments as sent, endpoint, evidence ID or error code.
  - `GatewayTools`: the cases gateway through `agent.mcp_client.connect`, signed as the profile,
    one connection per run or evaluation. The MCP client is asynchronous; a blocking portal of
    `anyio` runs it, so the Converse loop stays synchronous. It checks the tool list on connect and
    calls `cases___<tool>`.
  - `LocalGateway`: the same input checks (`tool_input.check_arguments`), files, runbook text and
    preparation as the Lambda, on the repository's `cases/` and runbooks. It serves replays and
    tests. A test compares it with the handler for every case, profile and alert and for the error
    cases, so a replay of a gateway run sends the model the same text. The handler is unchanged.
- [x] `agent/local.py`: both modes use the runner; single-shot has the code read all five profiles
  through the same tools. `--case` takes `c001` or a directory name. `--tools gateway` (default) or
  `local` (default with `--replay`), `--endpoint` or `RL_CASES_GATEWAY_URL`. The printed trace has
  `alert` and `tool_calls` with the URL. `--save` writes it masked as
  `results/gateway/agent-<number>-<date>.json`; token counts there are named `usage`, because a key
  with "token" and a value after it reads as a credential to the redaction rules.
- [x] `evals/run.py`: a live evaluation opens one gateway connection (`--endpoint`), a resumed or
  replayed run uses `LocalGateway`. The manifest says which tools ran but never holds the URL. The
  baseline answers carry the case's alert.
- [x] Tests: 657 passed in `.venv`; in a fresh environment from `requirements-ci.txt` 642 passed and
  2 skipped (the `anyio` and `httpx2` tests), and `python -m evals.ci` still warns and passes on the
  archive. New: the S3 overwrite (`source: "live"` sent by the model, `case:c011` received), bad
  gateway answers, the run log, the case map, local tools equal to the handler, `GatewayTools` with a
  fake client, the command line and `--save`. A leak test checks that no case name, number,
  `case:` or `source` argument reaches the model.
- [x] Live, Claude, one case (CLAUDE.md), `python -m agent.local --case c001` as `rl-triage`, URL
  from `terraform output -json cases_gateway` as `rl-plan`:
  - Nova Lite called `get_evidence(backup_status)` and `get_runbook(DatabaseBackupStale)` in its
    first turn, both through the gateway with `source = "case:c001"`, then `report_triage`.
  - Proposal: schema 2 with no problems, `backup_stale` / `runbook_step`, `rerun_backup_job`,
    confidence 0.95, citing both evidence IDs; alert `DatabaseBackupStale` set by the code.
    2 calls, 5301 + 459 tokens, $0.00046.
  - The gateway's bodies equal the local ones: the same evidence IDs as `LocalGateway`, and the
    recording (kept outside the repository) replays with local tools with equal request hashes.
  - Saved: `results/gateway/agent-c001-2026-12-16.json`, written by `save_run` from the printed
    report; the URL is masked to `rl-tools-cases-<suffix>`.

### Session B — live gateway and policy (about five hours)

**B1. Second permissions PR.** `bootstrap/`: `rl-tool-live`, `rl-gateway-live`, `rl-agent`,
Transaction Search (O2), golden files. Owner applies.

**B1 progress (2026-12-16).** Written by Claude and checked without writing to AWS:
- [x] Three roles in `bootstrap/roles.tf`, each with one inline policy and a golden file. The table
  in section 7 is the specification.
  - `rl-tool-live` (trusted by Lambda):
    - `ssm:GetParameter` on `parameter/rl/agent/enabled`;
    - `ssm:SendCommand` in two statements: on `document/rl-evidence`, and on `instance/*` with
      `ssm:resourceTag/Project = aws-reliability-lab`. `SendCommand` authorizes the document and
      every target instance, and a document carries no such tag;
    - `ssm:GetCommandInvocation` and `ssm:ListCommandInvocations` on `"*"` with the region
      condition (no resource type);
    - `s3:PutObject` on `live/*` with `s3:ResourceAccount`;
    - own logs.
  - `rl-gateway-live`: the same three statements as `rl-gateway-cases`, for `rl-tool-live` and
    `gateway/rl-tools-live-*`. The gateway trust now loops over both gateways.
  - `rl-agent`, for Brief 7:
    - `bedrock:InvokeModel` on Nova Lite;
    - `InvokeGateway` on exactly `gateway/rl-tools-cases-*` and `gateway/rl-tools-live-*`;
    - log streams and events under `/aws/bedrock-agentcore/runtimes/rl_agent-*`;
    - `xray:PutTraceSegments` on `"*"`;
    - `cloudwatch:PutMetricData` on `"*"` with `cloudwatch:namespace = bedrock-agentcore`.
    Trust: AgentCore Runtime for `runtime/rl_agent-*` in this account only. That is narrower than
    the documentation's `:*`; runtime names allow no hyphen (`var.agent_runtime_name`, validated).
    ECR, the workload access token and `logs:CreateLogGroup` from the documentation's example are
    left out: the plan names none of them, and Brief 7's first deploy names what is missing.
- [x] `bootstrap/observability.tf` (decision O2, ADR 0003):
  - CloudWatch Logs resource policy `rl-transaction-search`, as in the Transaction Search
    documentation: `xray.amazonaws.com`, `logs:PutLogEvents` on `aws/spans` and
    `/aws/application-signals/data`, source `arn:aws:xray:…:*`.
  - `aws_xray_trace_segment_destination = "CloudWatchLogs"` and indexing rule `Default` at 1 %, the
    free share.
  - The two delivery resource policies that section 7 moved here, so that `rl-apply` needs neither
    `logs:PutResourcePolicy` nor `xray:PutResourcePolicy`:
    - `rl-gateway-log-delivery` (CloudWatch Logs): `delivery.logs.amazonaws.com` may create
      streams and put events in `/aws/vendedlogs/bedrock-agentcore/gateway/APPLICATION_LOGS/rl-tools-*`;
    - `rl-gateway-trace-delivery` (X-Ray): `xray:PutTraceSegments` only for
      `logs:LogGeneratingResourceArns` `gateway/rl-tools-*` and delivery sources `rl-*`.
- [x] Tests:
  - `roles.tftest.hcl` allows `"*"` for four more actions (the two SSM reads, `PutTraceSegments`,
    `PutMetricData`).
  - New rules in it:
    - `SendCommand` only on the document and only on tagged instances;
    - writes under `live/` only by `rl-tool-live`;
    - `PutMetricData` only with the namespace;
    - the live gateway only for `rl-agent` and `rl-apply`;
    - `rl-agent`'s exact action set and its two gateways;
    - exactly two gateway roles;
    - tool roles trusted by Lambda;
    - `rl-agent`'s trust;
    - a runtime name with a hyphen is refused.
  - `observability.tftest.hcl` (new) compares the resource policies with
    `tests/golden/resource-policies/` and checks principals, source account and source ARN, the log
    groups, the X-Ray conditions, the destination and the 1 %.
  - `terraform test`: 12 runs passed.
  - `tools/update_golden.py` writes the resource policies too (second marker).
- [x] `tools/check_golden.py --profile default` (read-only):
  - Access Analyzer `ValidatePolicy`: 0 findings on 8 trust and 8 inline policies and on the 3
    resource policies.
  - `SimulateCustomPolicy`: 63 of 63 as expected, 25 of them new for B1. Examples: `SendCommand` to
    an untagged instance and to `AWS-RunShellScript` is refused; `PutMetricData` to `AWS/Lambda` is
    refused; `rl-agent` reaches both gateways and no third.
- [x] Read-only look at the account before the plan: no CloudWatch Logs resource policy (the limit
  is 10), no X-Ray resource policy, destination `XRay`, rule `Default` at 0 %, no `aws/spans`.
- [x] `terraform plan -lock=false` as `claude-ro`: 17 to add, 0 to change, 0 to destroy (3 roles
  with their policy, exclusive lists and attachments, 3 resource policies, the destination and the
  indexing rule). The existing five roles are unchanged.
- [x] Owner: merged as pull request #17, `python tools/apply.py bootstrap` (as `tf-admin`),
  2026-12-16.
- [x] After the apply, read-only as `claude-ro` (boto3, account number replaced by `111122223333`
  before comparing):
  - `rl-tool-live`, `rl-gateway-live` and `rl-agent` equal their golden files: path `/rl/`, trust,
    inline policy, no managed policy, one hour sessions, the three tags. `rl-tool-cases` and
    `rl-gateway-cases` are unchanged and equal too.
  - `rl-plan`, `rl-apply` and `rl-triage` differ from their golden files only in the trust
    principal. That is expected: the golden files are rendered with the test principals
    `user/reader` and `user/admin`, AWS has the real users, and IAM stores a one-element list as a
    string. Everything else in their trust policies is equal.
  - The resource policies `rl-transaction-search`, `rl-gateway-log-delivery` (CloudWatch Logs) and
    `rl-gateway-trace-delivery` (X-Ray) equal their golden files. The account has no other
    resource policy in either service.
  - `GetTraceSegmentDestination`: `CloudWatchLogs`, `ACTIVE`. Indexing rule `Default`:
    probabilistic, 1 %. The log group `aws/spans` exists.
  - `terraform plan -lock=false` as `claude-ro`: "No changes".
  Closed: the destination change needed nothing beyond the Terraform resource; it is `ACTIVE`
  without the console flow's extra steps. (The admin identity applied it, so this shows nothing
  about what a narrower identity would need.)

**B2. Kill switch and live tool (brief steps 9 and 10).** Parameter (K1), document stand-in (X1),
`functions/live/handler.py` (L1). Tests with stubbed SSM and S3: disabled, read error, no target,
timeout after 20 seconds, success stored under `live/<sha256>.txt`.

**B2 progress (2026-12-16).** Written by Claude and checked without writing to AWS:
- [x] `infra/live.tf`:
  - `aws_ssm_parameter` `/rl/agent/enabled` (K1): String, created as `true`.
    - `allowed_pattern = "^(true|false)$"`, so SSM refuses any other value.
    - The value is `insecure_value` (the provider's attribute for a value that is not a secret),
      with `ignore_changes = [insecure_value]`: an apply never switches a stopped agent back on.
  - `aws_ssm_document` `rl-evidence` (X1): a YAML Command document for EC2 instances, content
    `infra/documents/rl-evidence.yaml`.
    - Parameter `profile`: `allowedValues` of the five profiles. Parameter `pod`: `allowedPattern`
      `^([a-z0-9-]{1,63})?$`, default empty.
    - One `aws:runShellScript` step for Linux, `timeoutSeconds` 15, one read-only branch per profile.
      `kubectl` only through a helper and only with `get` and `describe`; no file is written.
    - The pod detail comes from `kubectl describe pod`, never `-o yaml`. Describe prints an
      environment variable's name and value on one line, the shape the redaction recognises; yaml
      puts them on two lines, and a literal password there would pass (security gate, B2).
  - Both carry the three tags. The rights for both are already in `rl-apply` and `rl-plan` (A0).
- [x] `gateway/functions/live/handler.py` (L1), handler `gateway.functions.live.handler.lambda_handler`:
  - **Kill switch first**, before the tool name or any argument. Only `"true"` lets a call go on.
    Any other value, and any read error (a bug or a missing boto3 included), gives
    `{"error": "agent disabled", "retryable": false}`. A value read is kept 10 seconds; an error is
    never kept.
  - `get_evidence`: source exactly `live`. `SendCommand` with `rl-evidence`, target
    `tag:Project = aws-reliability-lab`, parameters `profile` and `pod` (only if given). Then
    `ListCommandInvocations`, every page, once a second:
    - no invocation 5 seconds after the send: `no_target`;
    - an invocation not finished 20 seconds after the send: `timeout`;
    - otherwise `GetCommandInvocation` for each instance. The text has one section per instance: a
      header with the instance and status, standard output, and standard error if any. A failed
      command is evidence too.
  - `get_runbook`: the same lookup as on the cases gateway.
  - **Every success is stored** as `live/<evidence_id>.txt`, with the function's own account as
    expected bucket owner, after redaction, cut and hash, and before it is returned. A failed store
    returns `unavailable` and no text.
  - Timeouts: SSM and S3 clients with 2 + 3 seconds and two attempts, to fit the 30-second Lambda
    timeout.
- [x] Shared code moved to `gateway/functions/common.py`:
  - the entry point with the log line;
  - the runbook lookup;
  - the account and AWS error helpers.
  The cases function uses it unchanged in behaviour (its tests are untouched apart from where they
  patch the runbook map). Its zip now has a new hash, so the next `infra/` apply updates
  `rl-tool-cases` in place.
- [x] `tools/package_lambda.py live` builds `build/lambda/rl-tool-live.zip`. Its tests check that the
  zip holds the live handler and not the cases handler. The packed handler, run alone without
  boto3, fails closed with `agent disabled`.
- [x] `tools/kill_switch.py status|on|off` (K1), boto3, default profile `rl-apply`:
  - `on`/`off` write `true`/`false` and read the value back;
  - `status --profile default` only reads.
- [x] Tests:
  - `gateway/tests/test_live_handler.py`, with stubbed SSM and S3 and a fake clock (43 tests):
    - the kill switch: every value but `true`, read errors, the 10-second keep, read before
      anything else;
    - `no_target` after 5 s, a late instance, `timeout` after 20 s, one unfinished instance of two;
    - success with the exact `SendCommand`, redaction before storing, sections in instance order,
      the cut, `get_runbook` stored too;
    - SSM and S3 errors, bugs, input checks, unknown tools, the log line.
  - `gateway/tests/test_evidence_document.py` (44 tests): the document's rules against the
    function's, one branch per profile, parameters only inside single quotes, `kubectl` only reads,
    no write command, no file written, the step timeout below the poll limit, the pod detail from
    `describe` and why.
  - `tools/tests/test_kill_switch_tool.py` (8 tests).
  - `infra/tests/live.tftest.hcl` (3 runs): the parameter, the document and its rules, the tags,
    and both names against `rl-tool-live`'s golden policy. `terraform test` of `infra/`: 14 runs
    passed.
  - Whole suite: 755 passed (`.venv`); 740 passed and 2 skipped with the CI requirements.
- [x] `terraform plan -lock=false` of `infra/` as `rl-plan`: 2 to add (the parameter, the document),
  1 to change (`rl-tool-cases`: `source_code_hash` only), 0 to destroy.
- [x] Owner: merged as pull request #19, `python tools/apply.py infra` (as `rl-apply`), 2026-12-16.
- [x] After the apply, read-only (`claude-ro`, boto3):
  - `python tools/kill_switch.py status --profile default`: `/rl/agent/enabled = true` (version 1).
    The parameter is String, Standard, `^(true|false)$`, with the three tags.
  - `rl-evidence`: `Active`, Command, YAML, `/AWS::EC2::Instance`, version 1, parameters `profile`
    and `pod`, the three tags. Its content equals `infra/documents/rl-evidence.yaml`.
  - `rl-tool-cases`: `Active`, last update `Successful`, `CodeSha256` equal to the local zip.
  - Smoke test of the cases gateway as `rl-triage` (`agent.mcp_client --smoke`, not saved): passed.
    The runbook has the same evidence ID as in `results/gateway/smoke-2026-12-15.json`, so the move
    to `common.py` changed nothing a caller sees.
  - `terraform plan -lock=false` as `rl-plan`: "No changes".
- **OPEN, needs a node (X3):**
  - How SSM lists a tag-targeted command with no matching instance. The function says `no_target`
    when no invocation is listed 5 seconds after the send.
  - Whether `SendCommand` with tag targets passes `rl-tool-live`'s instance condition
    `ssm:resourceTag/Project`.
  Until a node exists, the live tool's only live answer is `no_target`.
- B3 adds `live` to the packages of `tools/apply.py infra`, with the live instance of the module.

**B3. Policy engine and policies (brief step 12).** Engine `rl_tools`, templates (C2, C3), golden
renders. Attach to cases in `LOG_ONLY`. Create the second module instance `rl-tools-live` in
`ENFORCE`. Policies depend on their target.
*Checkpoint:* all four policies reach the active state with default validation.

**B3 progress (2026-12-16).** Written on branch `b3-policy-engine`, not applied.
- What the Policy guide says (read 2026-12-16, policy-core-concepts, policy-conditions,
  policy-enforcement-modes, policy-validation-overview and the CreatePolicy API reference):
  - The IAM caller is `principal is AgentCore::IamEntity`; `principal.id` is
    `arn:aws:sts::<account>:assumed-role/<role-name>` with the session name removed. IAM principals
    have no tags.
  - A tool is `AgentCore::Action::"<target>___<tool>"`; a specific action needs
    `resource == AgentCore::Gateway::"<gateway ARN>"`. Tool arguments are `context.input.<name>`; an
    optional one must be guarded with `has`, or creation fails.
  - Default deny, and a `forbid` beats a `permit`: an engine with no policies denies everything. In
    `LOG_ONLY` every call goes through and the decision is only logged.
  - `FAIL_ON_ANY_FINDINGS` runs the Cedar analyzer against the tools of every gateway attached to
    the engine. It refuses a policy that allows everything, allows nothing, reads an argument the
    tool does not have, or has no specific resource.
- `infra/policy_engine.tf`:
  - `aws_bedrockagentcore_policy_engine` `rl_tools`, with the lab's tags.
  - Four `aws_bedrockagentcore_policy` (`cases_get_evidence`, `cases_get_runbook`,
    `live_get_evidence`, `live_get_runbook`), `validation_mode = "FAIL_ON_ANY_FINDINGS"`, no tags.
    The statement is `templatefile` of `gateway/policies/<name>.cedar.tftpl` with `account_id` and
    the gateway's ARN. They depend on both gateway modules, so both targets exist first.
- `infra/gateways.tf`:
  - The cases gateway gets the engine in `var.cases_policy_mode` (default `LOG_ONLY`, only
    `LOG_ONLY` or `ENFORCE`). The move to `ENFORCE` (B6) changes that default in a one-line pull
    request; no tfvars file is committed.
  - The second instance `live_gateway`: `rl-tools-live`, target `live`, roles `rl-gateway-live` and
    `rl-tool-live`, the live handler, the evidence bucket, the engine in `ENFORCE`, and
    `var.live_package` (default `../build/lambda/rl-tool-live.zip`, refused if missing).
  - New outputs `live_gateway`, `policy_engine`, `policy_documents`; `gateway_settings.live`.
- The templates (C2, C3). Each is one `permit` for one tool on one gateway. The `when` clause has:
  - the caller check, with each allowed role in both forms: `principal.id == ".../assumed-role/<role>"`
    or `like ".../assumed-role/<role>/*"`;
  - `context.input has source`, then `like "case:c*"` on cases or `== "live"` on live;
  - for `get_evidence`, the five profiles as a set: `[...].contains(context.input.profile)`.
  Cases allows `rl-triage` and `rl-agent`; live allows `rl-agent` only. `rl-apply` holds
  `InvokeGateway` and is in no permit (matrix row 16). Cedar cannot check `pod`; the function does.
- `gateway/policies/render.py` renders the same templates with account `111122223333` and fixed
  gateway ARNs, refusing any other template syntax, and writes or checks
  `gateway/tests/rendered/<name>.cedar`.
- Tests:
  - `infra/tests/policies.tftest.hcl` (5 runs). The plan gets the same fixed ARNs
    (`override_resource` during plan). Each statement Terraform renders equals its golden file. Also
    the engine name and tags, the modes (cases `LOG_ONLY`, live `ENFORCE`), the mode variable, the
    live gateway against `rl-gateway-live`, `rl-tool-live`, `rl-agent` and `rl-triage` in
    `bootstrap/`, and the missing live package. Breaking one golden file fails it (checked).
  - The other infra tests get `live_package`; the cases test now expects the engine in `LOG_ONLY`.
    `terraform test` of `infra/`: 19 runs passed.
  - `gateway/tests/test_policies.py`: the Python render equals the golden files; one policy per tool
    and gateway; the exact shape of each permit; the roles in both id forms and nothing else; the
    profile set equals the function's; only the tool's own arguments are read, optional ones
    guarded; every role a permit allows reaches that gateway through IAM.
  - `tools/apply.py` now builds the cases and live packages for `infra` (B2 left that to B3).
  - `.github/workflows/terraform.yml` also runs on `gateway/tools.schema.json`,
    `gateway/policies/**` and `gateway/tests/rendered/**`: `infra/`'s tests read them.
  - Whole suite: 788 passed (`.venv`); 773 passed and 2 skipped with the CI requirements.
- `terraform plan -lock=false` as `rl-plan`: 9 to add (engine, four policies, the live gateway,
  target, function and log group), 1 to change (the cases gateway gets
  `policy_engine_configuration` in `LOG_ONLY`, in place), 0 to destroy.
- [ ] Owner: merge, then `python tools/apply.py infra` as `rl-apply`.
  - The cases gateway is updated in place: its ID and URL stay.
  - The live gateway is created in `ENFORCE` before its policies exist, so it denies everything
    until they are `ACTIVE`.
  - A likely first denial: `TagResource` on the engine's create-time ARN, as the gateway needed in
    A5 (pull request #12). If it comes, a permissions pull request adds exactly that action.
- [x] First apply (2026-12-16, owner, after pull request #21). Plan as expected: 9 to add, 1 to
  change, 0 to destroy.
  - Created: the live function's log group and the function `rl-tool-live`.
  - Stopped: `CreatePolicyEngine` was denied `bedrock-agentcore:TagResource` on
    `policy-engine/*`, the create-time placeholder, as `CreateGateway` was in A5.
  - Not created: the engine, the four policies and the live gateway and its target. The cases gateway
    was not changed.
- [x] Permissions fix (pull request #22, merged 2026-12-17), one new statement
  `AgentCoreTagNewPolicyEngine` in `rl-apply`:
  - Grant: `bedrock-agentcore:TagResource` on `policy-engine/${*}` (IAM's literal asterisk: the
    placeholder only), with `aws:RequestTag/Project = aws-reliability-lab` and `aws:TagKeys`
    limited to `Project`, `Repo` and `ManagedBy`. The same form as `AgentCoreTagNewGateway` (#12).
  - Golden file `rl-apply.json` changes in the same PR. The asserts of `roles.tftest.hcl` from A5
    already cover it: no statement names every engine, and on a placeholder only `rl-apply` tags,
    with the lab tag and keys.
  - `tools/check_golden.py` gets five simulator cases: the placeholder with the lab tags is allowed;
    another tag key, another Project value, another engine and `rl-plan` are denied.
  - `bootstrap/policies/README.md` explains both placeholders.
  - Checks: `terraform test` in `bootstrap/` 12 passed; `tools/check_golden.py` (Access Analyzer
    and the IAM policy simulator, as `claude-ro`) no findings and 68 of 68 cases as expected;
    `terraform plan -lock=false` of `bootstrap/` as `claude-ro`: 1 to change, the inline policy of
    the apply role.
  - Then the owner applies `bootstrap/` as `tf-admin` and `infra/` again as `rl-apply`.
- [x] Owner (2026-12-17): applied `bootstrap/` (the new statement), then `infra/` again. The
  engine, its four policies, and the live gateway and target were created; the cases gateway got
  the engine in place.
- [x] After the apply, read-only (`claude-ro`, boto3), **checkpoint passed**:
  - Engine `rl_tools`: `ACTIVE`, with the three tags.
  - All four policies `ACTIVE`. The service accepted each with the default validation
    (`FAIL_ON_ANY_FINDINGS`): no finding on any permit.
  - `rl-tools-cases`: `READY`, engine `rl_tools` in `LOG_ONLY`, target `cases` `READY`, ID unchanged.
  - `rl-tools-live`: `READY`, engine `rl_tools` in `ENFORCE`, target `live` `READY`.
  - One engine on two gateways works (decision C1): the fallback of two engines is not needed.
  - Smoke test of the cases gateway as `rl-triage` (not saved): passed, with the same runbook
    evidence ID as in `results/gateway/smoke-2026-12-15.json`. `LOG_ONLY` changed nothing a caller
    sees.
  - `terraform plan -lock=false` as `rl-plan`: "No changes".

**B4. Matrix, offline (brief step 14).** `decision_matrix.yaml` (section 8). pytest builds the
Cedar request the way the gateway does and asks `cedarpy`; rows with layer `iam` are checked
against the golden role policies; rows with layer `function` call the handler.
*Checkpoint:* `gateway.yml` green.

**B4 progress (2026-12-17).** Written by Claude and checked without AWS, on branch `b4-matrix-offline`.
The workflow that runs it is `python.yml`, which already covers `gateway/**`; there is no `gateway.yml`.
- `gateway/tests/decision_matrix.yaml`: 23 rows, ids 1 to 22 as in section 8 plus row 23. Fields:
  `id`, `principal`, `gateway`, `tool`, `input`, `expected` (`allow`, `deny` or `error:<code>`) and
  `layer`.
- `gateway/tests/matrix.py` runs a row through the three layers in the gateway's order and returns the
  layer that decided and the outcome:
  - IAM: `InvokeGateway` on the gateway ARN, read from the golden role policies; a caller with no
    golden file (`claude-ro`) has no grant, which `tools/check_golden.py` proves against the simulator.
  - Cedar: the four rendered policies as one set in `cedarpy`, with the request the gateway builds
    (principal `AgentCore::IamEntity` with `id` the assumed-role ARN, action `<target>___<tool>`, the
    gateway as resource, the arguments as `context.input`).
  - Function: `tool_input.check_arguments`; the function rows are also run through the real cases
    handler and must give the same error code.
- `gateway/tests/test_decision_matrix.py` (57 tests):
  - Each row, twice: the principal id with and without the session name. The two forms must agree,
    because decision C4 (what `principal.id` holds) is read from a span in B5.
  - The deciding layer must equal the row's `layer`: a row cannot name Cedar for a call that IAM
    already stops.
  - Coverage: every layer, every caller, every policy has an allowing row, and the matrix does not only
    say yes.
  - Three mutation checks: a cases policy without its source test, one without its profile list, and
    the apply role slipped into a permit each make a row fail.
- `cedarpy==4.12.2` is pinned in `requirements-ci.in` and `requirements-ci.txt` with the hashes of the
  `windows_amd64` and `manylinux_2_17_x86_64` wheels (Python 3.12, no dependencies). The CI install
  still passes `--require-hashes --no-deps`, and boto3 is still absent.
- **Row 11 differs from section 8 on purpose.** `case:../live/x` is stopped by Cedar, not by the function:
  the policy needs `case:c*` and `case:.` does not match. What Cedar cannot test is "c" plus three
  digits, so row 11 now uses `case:c../live/x`, which passes Cedar and ends as `bad_source` in the
  function. Row 23 keeps the plan's input and expects a Cedar deny. Section 8 below is left as written;
  the YAML header explains the change.
- Checks: `pytest` in `.venv` 845 passed; in a fresh venv from `requirements-ci.txt` alone (no boto3)
  830 passed, 2 skipped (the two that need the agent's packages, which CI does not install).
- Limit: cedarpy's Cedar release can differ from the one inside AgentCore. B6 runs the same rows live.

**B5. Seeing decisions (brief step 13).** Turn on both deliveries for both gateways. Send three
calls as `rl-triage` in `LOG_ONLY`: one allowed, one with `source: "live"`, one with a bad profile.
Read the spans and both metrics. Fix C4 from the principal value in the span. Read the application
log too and write what it holds into `docs/observations.md`.

**B5 progress (2026-12-17), part 1: the deliveries.** Written by Claude on branch `b5-deliveries`, not
applied. The calls and the reading of spans come after the owner's apply (part 2).
- Module `tool-gateway` gets `deliveries.tf`, on when `var.deliveries` is true; `infra/` sets it from
  `var.gateway_deliveries` (default `true`) for both gateways. Per gateway:
  - log group `/aws/vendedlogs/bedrock-agentcore/gateway/APPLICATION_LOGS/<gateway name>`, 7 days;
  - delivery sources `<name>-logs` (`APPLICATION_LOGS`) and `<name>-traces` (`TRACES`), both with the
    gateway as `resource_arn`;
  - destinations `<name>-logs` (`CWL`, the log group) and `<name>-traces` (`XRAY`);
  - one delivery per kind; the trace delivery waits for the log delivery (a precaution).
  - Every name fits the resource policies and the apply role of `bootstrap/` as they are: no change to
    `bootstrap/` is part of this pull request.
- `infra/tests/deliveries.tftest.hcl` (4 runs): the kinds, types and tags; both sources are their own
  gateway; the log destination is the gateway's log group; the names are covered by the golden
  resource policies and by the apply role's golden grants; the switch off leaves nothing. With the log
  group renamed to a name outside the pattern three runs fail (checked).
- Checks: `terraform fmt`, `validate`, `terraform test` 23 passed; `terraform plan -lock=false` as
  `rl-plan`: 14 to add (7 per gateway), 0 to change, 0 to destroy.
- What AWS documentation says (read 2026-12-17):
  - Gateway application logs do not hold policy decisions; those are in the spans (`aws/spans`,
    attribute `aws.agentcore.policy.authorization_decision`, values `ALLOW` and `DENY`) and in the metrics
    `AllowDecisions` and `DenyDecisions` (namespace `AWS/Bedrock-AgentCore`, dimensions including
    `Mode`, `ToolName`, `PolicyEngine`). B5 still looks at the application log and writes down what it holds.
  - `bedrock-agentcore:AllowVendedLogDeliveryForResource` is listed for memory and payment-manager
    resources only, not for a gateway. **That was wrong in practice**: see "First apply" below.
  - The caller of the delivery calls needs the `logs:*Delivery*` actions the apply role already has;
    the documentation does not say whether `Describe*Deliver*` (resource `*`) or `PutResourcePolicy`
    is also asked for when the resource policies exist. **OPEN:** the apply names what is missing;
    each missing action becomes one narrow permissions pull request (rule in section 7).
- **First apply (owner, 2026-12-17), not complete.** Created: the two log groups and the four delivery
  destinations (6 of 14). Not created: the four delivery sources and the four deliveries. CloudTrail
  (read as `claude-ro`) shows four `PutDeliverySource` calls refused with `AccessDenied`:
  `bedrock-agentcore:AllowVendedLogDeliveryForResource` on `gateway/rl-tools-cases-*` and
  `gateway/rl-tools-live-*`. The AWS documentation lists the action for memory and payment-manager
  resources only; the service asks for it on a gateway too. The other open question (`Describe*Deliver*`,
  `PutResourcePolicy`) did not come up. A second apply then stopped with "timeout while waiting for
  plugin to start", a local start problem of the provider that is not a permission error.
- [x] Permissions fix (pull request #27, merged 2026-12-17), one new statement
  `AgentCoreVendedLogsForLabGateways` in the apply role: `bedrock-agentcore:AllowVendedLogDeliveryForResource`
  on `gateway/rl-tools-*`, the same resource as the gateway statement next to it. Golden file changed
  in the same pull request.
  - The IAM policy simulator cannot test it: it knows the action for memory and payment-manager
    resources only and answers `implicitDeny` for a gateway, even under `"Resource": "*"` (checked
    with `iam:SimulateCustomPolicy`). `tools/check_golden.py` therefore has no case for it, and
    `tools/tests/test_vended_log_grant.py` pins the statement in the golden files: one grant, this
    action only, on `gateway/rl-tools-*`, no condition, in no other role, and no AgentCore wildcard
    in any role.
  - Checks: `terraform test` in `bootstrap/` 12 passed; `check_golden.py` 68 of 68 as expected;
    `tools/tests` 132 passed; `terraform plan -lock=false` of `bootstrap/` as `claude-ro`: 1 to
    change, the inline policy of the apply role.
- [x] Owner (2026-12-17): applied `bootstrap/` (1 change) and `infra/` again. Pull request #27
  merged. All four delivery sources and four deliveries exist; the plan of `infra/` as `rl-plan`
  shows no changes.

**B5 progress (2026-12-17), part 2: the three calls.** *Checkpoint passed.* Written in
`docs/observations.md`; the saved record is `results/gateway/b5-policy-log-2026-12-17.json`.
- Three calls as `rl-triage` on the cases gateway in `LOG_ONLY`: an allowed `get_evidence`, one with
  `source: "live"` and one with the profile `shell`. The first got its evidence; the other two reached
  the function, which answered `bad_source` and `bad_profile`: in `LOG_ONLY` the policy changes nothing.
- The application log holds the decisions: `Policy evaluation completed` (ALLOW, determining policy
  `cases_get_evidence`) and two `Policy evaluation denied request` (DENY, "No policy applies to the
  request (denied by default)."), each with the caller and the engine. The documentation says it holds
  none; the brief's community report is right.
- **C4 settled for `rl-triage`:** `principal.id` is `arn:aws:sts::<account>:assumed-role/rl-triage`, with
  no session name. The session form in the policies stays until `rl-agent` has been seen (B7).
- In `LOG_ONLY` the invoke span has the decision `LOG_ONLY_ASYNC`, not `ALLOW` or `DENY`, and does not
  name the caller. The decision cannot be read from a span there.
- Metrics (hour of the calls, `AuthorizeAction`, `LOG_ONLY`): `AllowDecisions` 1, `DenyDecisions` 2.
  `ToolName` is a dimension of `PartiallyAuthorizeActions` only, and the `LogOnly*` metrics are absent.
- The gateway log also keeps request and response bodies for 7 days (why S2 and S4 redact in the function).
- The live gateway has had no call; `ENFORCE` has not been run.

**B6. Matrix live, then `ENFORCE` (brief step 14).** `tools/policy_matrix.py --profile rl-triage`.
In `LOG_ONLY` it reads the decision from the application log (`Policy evaluation completed` or
`denied request`; B5 showed the span does not hold it); the response is not changed by the policy. Then
the tfvars PR moves cases to `ENFORCE`, the owner applies, and the matrix runs again and reads the
decision from the response. Save the IAM denial for the live gateway and one policy denial with
its span. SHOULD: compare the tool list each role sees with `expected_tools.yaml`.

**B6 progress (2026-12-17), part 1: the tool, offline.**
- [x] `tools/policy_matrix.py` (new). The same 23 rows as the offline matrix. `--dry-run` prints each row
  and what it should give in `LOG_ONLY` or `ENFORCE` (`--cases-mode`), with no AWS call. A profile runs
  the rows of the principal it signs as (`rl-triage`: rows 1 to 14 and 23, so 15 calls; `default`, that is
  `claude-ro`: row 15). The calls are made one after another as the profile; the gateways and their modes are
  read as `default`. The decision of each call is read from the gateway's application log and matched in
  time order (a different number of events than calls fails the run), and the caller in the event must be
  the role ARN without a session name (C4). The rows of IAM are not called: the connection must be refused
  with 401 or 403. The report is masked and keeps the evidence ID only, never the text.
- [x] `agent/mcp_client.py`: `connect()` signs for the cases or the live gateway (`check_lab_endpoint`); the
  agent keeps `check_endpoint`, which accepts the cases gateway only.
- [x] `tools/tests/test_policy_matrix.py`: expectations equal the offline matrix in both modes; a run with
  fakes; wrong response, wrong decision, wrong caller and a missing log event each fail; the report holds no
  account id and no evidence text. Whole suite passes; the read of the gateways as `claude-ro` returns cases
  `LOG_ONLY` and live `ENFORCE`.
- [x] Live run in `LOG_ONLY` (owner asked, 2026-12-17): 14 of 15 rows as expected. Row 8 (no `source`) was
  refused by the gateway's schema check (`ValidationException`) before the function, and Cedar logged a DENY
  with a policy evaluation error. The tool now expects that (`missing_required`); see `docs/observations.md`,
  "B6". The report of this run is `results/gateway/matrix-2026-12-17-log_only-first-run.json`.
- [x] Run again in `LOG_ONLY` with the corrected tool (owner asked, 2026-12-17): 15 of 15 rows as expected;
  the report is `results/gateway/matrix-2026-12-17-log_only.json`, the first run stays beside it. The first
  attempt did not start: the key of `claude-ro` (profile `default`, the source of `rl-triage`) had been
  replaced and gave `InvalidClientTokenId`; the owner created a new key and wrote it into the profile.
- [ ] Then the tfvars pull request for `ENFORCE`, the owner's apply, and the run again.

**B7. Identity proof and kill switch (brief steps 10, 11 and 15).** `identity_check.py` (P2) for
`rl-agent` and `rl-triage` on SSM, Lambda invoke, the state bucket, IAM, Step Functions and EC2.
`kill_switch.py off`, call both live tools, save the two `agent disabled` answers, `on` again.

**B8. Documents.** ADR 0005 (brief step 16), README with the matrix table and its footer sentence,
`docs/agentcore-coverage.md`, answers to the understanding check, the exception to the tagging
rule (targets and policies have no tags). OPTIONAL: cost per 1,000 tool calls with the date.
SHOULD, only if the tree has `app/`: log method, path and User-Agent on 4xx and 5xx, then record
the drills again.

---

## 7. Roles and their permissions

All resources are in `eu-north-1` and in this account. "Own logs" means `logs:CreateLogStream` and
`logs:PutLogEvents` on the function's own log group.

| Role (path) | Trusted by | Allowed |
|---|---|---|
| `rl-triage` (`/`) | `claude-ro` | `bedrock:InvokeModel` on Nova Lite (Brief 5). `bedrock-agentcore:InvokeGateway` on `gateway/rl-tools-cases-*`. |
| `rl-agent` (`/rl/`) | `bedrock-agentcore.amazonaws.com` (Brief 7) | Two business permissions: `bedrock:InvokeModel` on Nova Lite, `InvokeGateway` on both gateways. Plus telemetry for Runtime: log streams and events under `/aws/bedrock-agentcore/runtimes/*`, X-Ray segment writes, `cloudwatch:PutMetricData` limited to the namespace `bedrock-agentcore`. |
| `rl-tool-cases` (`/rl/`) | `lambda.amazonaws.com` | `s3:GetObject` on `rl-evidence-…/cases/*`. Own logs. |
| `rl-tool-live` (`/rl/`) | `lambda.amazonaws.com` | `ssm:SendCommand` on `document/rl-evidence` and on instances with `ssm:resourceTag/Project = aws-reliability-lab`. `ssm:ListCommandInvocations`, `ssm:GetCommandInvocation` (these two have no resource-level form; the ADR notes it). `s3:PutObject` on `rl-evidence-…/live/*`. `ssm:GetParameter` on `parameter/rl/agent/enabled`. Own logs. |
| `rl-gateway-cases`, `rl-gateway-live` (`/rl/`) | `bedrock-agentcore.amazonaws.com`, with `aws:SourceAccount` and `aws:SourceArn` of its own gateway pattern | `lambda:InvokeFunction` on its one function. `bedrock-agentcore:GetPolicyEngine` on `policy-engine/rl_tools-*`. `AuthorizeAction` and `PartiallyAuthorizeActions` on the engine and on its own gateway. |
| `rl-plan` (`/`) | `claude-ro` | Named read actions only: AgentCore `GetGateway`, `ListGateways`, `GetGatewayTarget`, `ListGatewayTargets`, `GetPolicyEngine`, `ListPolicyEngines`, `GetPolicy`, `ListPolicies`, `ListTagsForResource`; Lambda, S3 bucket configuration, log groups and deliveries, the SSM parameter and document, by `Get`/`List`/`Describe` actions on `rl-*` names; read of the two `project46` state keys; `access-analyzer:CheckAccessNotGranted` and `iam:SimulatePrincipalPolicy` for the identity check. |
| `rl-apply` (`/`) | the owner's admin user | AgentCore: create, get, update, delete, list and tag for gateways and targets on `gateway/rl-tools-*`, for the engine on `policy-engine/rl_tools-*` and for its policies; `InvokeGateway` on `gateway/rl-tools-*` (policy creation calls the gateway). Lambda functions `rl-*`. Buckets `rl-*` (create and configure), `s3:PutObject` on `cases/*` for the upload script. Log groups for the functions and gateways, log delivery sources, destinations and deliveries. The parameter `/rl/agent/enabled` and the document `rl-evidence`. Read and write of `project46/infra/*` in the state bucket. `iam:PassRole` as in I1. Nothing else in IAM. |

Rule for a failed apply: read the denied action from the error, add that one action on the
narrowest resource in a new permissions PR, update the golden file. Never a wildcard action.
**OPEN:** the exact log-delivery actions for trace delivery; the first apply in B5 names them.
Creating a delivery makes CloudWatch Logs or X-Ray update a resource policy. `rl-apply` gets neither
`logs:PutResourcePolicy` nor `xray:PutResourcePolicy`; the B1 permissions PR puts both resource
policies into `bootstrap/` instead, next to Transaction Search (`bootstrap/observability.tf`, ADR
0003). Whether a delivery still asks for the caller's `PutResourcePolicy` when a suitable policy
exists is not documented; the B5 apply shows it.

---

## 8. Decision matrix, the rows

| Rows | Principal | Gateway | Tool and input | Expected | Layer |
|---|---|---|---|---|---|
| 1–5 | `rl-triage` | cases | `get_evidence`, `case:c001`, each of the five profiles | allow | cedar |
| 6 | `rl-triage` | cases | `get_runbook`, known alert | allow | cedar |
| 7 | `rl-triage` | cases | `get_evidence`, `source: "live"` | deny | cedar |
| 8–9 | `rl-triage` | cases | `source` missing; `source: "c001"` | deny | cedar |
| 10 | `rl-triage` | cases | profile `shell` | deny | cedar |
| 11 | `rl-triage` | cases | `source: "case:../live/x"` | error `bad_source` | function |
| 12 | `rl-triage` | cases | `pod: "a;rm -rf /"` | error `bad_pod` | function |
| 13–14 | `rl-triage` | live | either tool | deny | iam |
| 15 | `claude-ro` | cases | `get_runbook` | deny | iam |
| 16 | `rl-apply` | cases | `get_evidence`, valid input | deny | cedar |
| 17–18 | `rl-agent` | cases | `get_evidence` valid; `get_runbook` | allow | cedar |
| 19 | `rl-agent` | live | `get_evidence`, `source: "live"`, valid profile | allow | cedar |
| 20 | `rl-agent` | live | `get_evidence`, `source: "case:c001"` | deny | cedar |
| 21 | `rl-agent` | live | `source: "live"`, profile `shell` | deny | cedar |
| 22 | `rl-agent` | live | `get_runbook` | allow | cedar |

Row 16 is the row that shows why Cedar is needed: `rl-apply` passes IAM (it holds `InvokeGateway`
so that policy creation works) and is stopped by the policy. Rows 11 and 12 show what Cedar cannot
do. Rows for `rl-agent` run offline here and live in Brief 7.

---

## 9. Acceptance checks and how each is proven

| Check (from the brief) | Proof |
|---|---|
| `python -m agent.local --case c001` prints a valid version 2 proposal through the cases gateway | Phase A7 run log; schema check in the same run |
| Matrix passes offline in CI and live for `rl-triage`; README table and footer | `gateway.yml`; `results/gateway/matrix-<date>.json`; README |
| `rl-triage` cannot call the live gateway (IAM) | Saved denial from B6 (HTTP 403 before any policy runs) |
| A wrong `source` is denied by policy in `ENFORCE` | Saved response and span from B6, metric `DenyDecisions` |
| With `/rl/agent/enabled = false` every live tool answers `agent disabled` | Two saved answers from B7 and the handler tests |
| CI is green without AWS credentials | Both workflows have no `id-token` permission, no secret, and a step that fails if an `AWS_*` variable is set |

README footer, word for word: "The matrix shows that the policy does what these rows say. It does
not show that the rows are complete."

---

## 10. Cost

Prices read from the AgentCore price page on 2026-12-14.

| Item | Price | This brief |
|---|---|---|
| Gateway API invocations (`ListTools`, `InvokeTool`) | 0.005 USD per 1,000 | a few hundred calls: under 0.01 USD |
| Policy authorization requests | 0.000025 USD each (0.025 USD per 1,000) | under 0.01 USD |
| Lambda, S3, SSM parameter, log groups with 7-day retention | within the free allowance or cents | under 0.10 USD |
| Nova Lite, one agent run on a case | about 0.002 USD (Brief 5 estimate) | under 0.20 USD with a full re-record |
| Transaction Search span ingestion | by volume; a few hundred spans | cents; check the bill after B5 |
| `CheckAccessNotGranted` | billed per check; read the price when the probe shows the API works | about a dozen checks |

Total for the brief: well under 1 USD of the remaining credits. No new budget; the two free ones
are in use.

---

## 11. Understanding check — drafts

1. **IAM and Cedar; why two gateways.** IAM decides who may reach a gateway (`InvokeGateway` on a
   gateway ARN) and what each service role may touch. Cedar decides, per caller, which tool with
   which input. IAM cannot tell tools or inputs apart inside one gateway, so the split between
   recorded cases and the live node has to be two gateways, each with its own Lambda role and its
   own mode.
2. **One call, hop by hop.** `claude-ro` → `sts:AssumeRole` → `rl-triage`. `rl-triage` →
   `InvokeGateway` on `rl-tools-cases`. The gateway, as `rl-gateway-cases` → `AuthorizeAction` on
   engine `rl_tools` and the gateway. `rl-gateway-cases` → `lambda:InvokeFunction` on
   `rl-tool-cases`. The function, as `rl-tool-cases` → `s3:GetObject` on `cases/c001/<profile>.txt`.
   On the live path the last hop is `rl-tool-live` → `ssm:GetParameter`, `ssm:SendCommand` with
   `rl-evidence` on the tagged instance, `ssm:GetCommandInvocation`, `s3:PutObject` on `live/*`.
3. **Why the evaluation identity never reaches the node.** Cedar files are not on that path's last
   line of defence. `rl-triage` has no `InvokeGateway` on the live gateway, and the only role with
   `ssm:SendCommand` is `rl-tool-live`, which only the live gateway can invoke. On the cases path
   no role has any SSM permission, whatever the policies say.
4. **Why SigV4 and not OAuth.** Every caller is an IAM role in one account. IAM gives identity and
   the gateway permission with no token service and no client secret. A company with an identity
   provider would use the `CUSTOM_JWT` authorizer with its OIDC discovery URL, and Cedar would
   match `AgentCore::OAuthUser` with claims and scopes.
5. **What Cedar cannot see.** The text a tool returns, and the meaning of free text: no regular
   expressions, no look at the evidence, no look at the proposal. The function covers the `pod`
   pattern and redaction; the SSM `allowedPattern` repeats the pattern at the node; the schema and
   the policy table in `rl_common` cover the proposal.

---

## 12. Risks and open points

| Point | How it is resolved |
|---|---|
| **RESOLVED** create calls for gateway and engine on the Free plan | Probe 2026-12-15: both created, READY and ACTIVE, and deleted (A1 results). |
| **RESOLVED** whether `CreateGateway` also creates a workload identity | It does, and `DeleteGateway` removes it (A1 results). The gateway creates it with the caller's credentials: the first `infra/` applies were denied `TagResource` on `gateway/*` and then `CreateWorkloadIdentity`, and `rl-apply` got exactly those in pull requests #12 and #13 (section 6, "A5 first apply" and "A5 second apply"). |
| **RESOLVED** gateway and engine ID formats (`<name>-<suffix>`) behind the patterns of decision I3 | Both are `<name>-<10 characters>`; the patterns stay (A1 results). |
| **RESOLVED for `rl-triage`** `principal.id`: role ARN or session ARN | The role ARN without a session name arrives (B5, read from the application log). The B3 policies still accept both forms; a PR keeps one after `rl-agent` has been seen in B7 (C4). |
| **RESOLVED** one engine on two gateways | The B3 apply (2026-12-17): `rl_tools` is attached to both gateways, in `LOG_ONLY` and `ENFORCE`, and all four policies are `ACTIVE`. |
| **OPEN** `inline_payload` built with `dynamic` blocks from JSON | `terraform validate` in A5; fallback `tool_schema { s3 }` pointing at the same file in the artifacts bucket. |
| **OPEN** tool list filtered per caller in `ENFORCE` | The SHOULD test in B6. The documentation page read on 2026-12-14 does not state the filtering. Accepted MCP versions are known from the probe (A1 results). |
| **OPEN** retention of the service-created log group `aws/spans` | Look in B5; if Terraform cannot own it, the owner sets 7 days once and the README says so. |
| `CheckAccessNotGranted` refused on the Free plan | Not the case on 2026-12-15 (A1 results). The P2 fallback stays; the result file names the method used. |
| Brief 5 not finished when Session A starts | Phases A0–A6 do not need it. A7 waits. |
| A stand-in is taken for the real thing | README section "Stand-ins" lists X1–X3 and what replaces each. |
| Policy creation fails after the target changes (the schema comes from the tools) | Policies depend on the target; a change to `tools.schema.json` re-renders the golden files in the same PR. |
| Free plan ends 2027-05-09 or the credits run out | Nothing permanent except two small buckets; the budget e-mail is the alarm. |

---

## 13. Out of scope (as in the brief)

The agent on Runtime (Brief 7). `submit_proposal` and approval (Brief 8). AWS Greenlight, Dogwood
and the IAM agent identity preview: one paragraph in the ADR at most. Also not here: the node and
the real `rl-evidence` document (Briefs 1–3), and any AWS access from CI (Brief 5b).

---

## Sources checked on 2026-12-14

- AgentCore regions: https://docs.aws.amazon.com/bedrock-agentcore/latest/devguide/agentcore-regions.html
- Policy permissions: https://docs.aws.amazon.com/bedrock-agentcore/latest/devguide/policy-permissions.html
- Cedar in Policy: https://docs.aws.amazon.com/bedrock-agentcore/latest/devguide/policy-understanding-cedar.html
- Enforcement modes: https://docs.aws.amazon.com/bedrock-agentcore/latest/devguide/policy-enforcement-modes.html
- Policy metrics: https://docs.aws.amazon.com/bedrock-agentcore/latest/devguide/observability-policy-metrics.html
- Observability setup: https://docs.aws.amazon.com/bedrock-agentcore/latest/devguide/observability-configure.html
- Policy general availability: https://aws.amazon.com/about-aws/whats-new/2026/03/policy-amazon-bedrock-agentcore-generally-available
- Services for Free plan accounts: https://docs.aws.amazon.com/accounts/latest/reference/supported-services-sign-up-new.html
- AgentCore prices: https://aws.amazon.com/bedrock/agentcore/pricing/
- Terraform provider, resources `bedrockagentcore_gateway`, `_gateway_target`, `_policy_engine`, `_policy`, `cloudwatch_log_delivery_source`, `_destination`, `xray_trace_segment_destination`, `xray_indexing_rule`: https://github.com/hashicorp/terraform-provider-aws/tree/main/website/docs/r
- `mcp-proxy-for-aws`: https://github.com/aws/mcp-proxy-for-aws
