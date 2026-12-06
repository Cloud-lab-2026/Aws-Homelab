# A student's guide to changing this AWS lab with a local LLM

[Documentation index](README.md) · [Project rules](../AGENTS.md) · [Architecture](architecture.md)

A local large language model (LLM) can explain code, suggest edits and help diagnose errors. You remain responsible for deciding what to change and checking the result. This walkthrough starts with a small documentation edit, then shows how to request and validate a Terraform change. You do not need to deploy a cloud VM to practice editing code.

## 1. Understand what you are using

| Term | Meaning in this lab |
|---|---|
| Model | The software that generates answers; it can make mistakes or invent resource names |
| Local runner | The application running the model on your workstation or a school-managed machine |
| Coding agent/editor | A tool that can give the model files and possibly permission to edit files or run commands |
| Prompt | Your instructions to the model |
| Context | Files and conversation the model can currently see |
| Diff | A before/after comparison of file changes |
| Terraform root | One independently operated folder with its own Terraform state |
| Git commit | A local saved checkpoint of tracked code; it does not deploy or upload anything |
| Git push | Uploads commits to a remote repository; currently on hold in these projects |

A chat-only model cannot edit your repository unless you copy its proposed changes into files. An agent may be able to edit files and run a terminal. Know which mode your tool uses before starting.

## 2. Prepare your workstation and model

1. Complete the [Windows setup](windows-setup.md) or [Linux setup](linux-setup.md) through tool installation and cloning. For this editing exercise, skip cloud deployment. Cloud sign-in is not needed for the existing mocked tests.
2. Use the local-model runner/editor provided or approved by your instructor. Reuse its installed model. If none is provided, ask which runner, model and hardware configuration the course supports before downloading large files. This guide does not require a particular application or another model download.
3. In your editor's model/provider settings, select the intended local provider and installed model. If the application requests an endpoint or model identifier, use the exact values displayed by your runner or supplied by your instructor; do not guess them.
4. Check whether cloud fallback, web tools or external telemetry are enabled. A model described as “local” does not guarantee that every editor feature stays local. Keep a local inference server bound to loopback unless your instructor has configured an authenticated shared service.
5. Open **only this repository's root folder**, where `AGENTS.md`, `README.md`, `networking/` and `compute/` are visible. Do not open your home directory or the parent containing both cloud repositories as the editing workspace.
6. Start with file-read access and ask before terminal commands or writes. If your tool supports exclusions, exclude real `.tfvars`, `.terraform/`, state/plan files, SSH keys, cloud credential folders and CLI caches. Git's ignore rules do not prevent an agent from reading those files.
7. Ask: “List the folders you can see and explain this project's purpose without changing anything.” Confirm that it reports **AWS, `us-east-2`, `172.17.0.0/16`**. If it cannot read files, provide only the necessary source files manually.

Never paste passwords, private keys, tokens, `.tfstate`, binary plans or real `.tfvars` into model chat. Use placeholder inputs from `.example` files. A local agent does not need cloud credentials to edit HCL or run mocked tests. Do not grant administrator privileges just to edit this repository.

## 3. Make a clean Git starting point

Run commands in a terminal **inside this repository**, not inside `networking/`. These commands work in PowerShell and Bash:

```text
git rev-parse --show-toplevel
git status --short
git branch --show-current
git switch -c student/local-llm-practice
```

The first command prints the repository path. `git status --short` should print nothing for a clean checkout. If it lists files, identify and preserve those changes before starting; do not ask the model to reset or clean them away. The last command creates a new local branch and switches to it. If that branch already exists, use a new descriptive branch name or intentionally return to the existing branch with `git switch`.

A branch separates code changes, **not cloud infrastructure or Terraform state**. Two Git branches can still operate the same state and cloud resources. Do not run cloud operations merely because you are on a practice branch.

## 4. Give the model the project rules

Some agents automatically read `AGENTS.md`; others do not. Explicitly ask the model to read it and summarize the constraints. Use this starter prompt:

```text
We are working only in this repository. Read AGENTS.md, README.md,
docs/architecture.md and the files needed for my task.

First tell me the cloud, region, network range, affected Terraform root,
and the smallest change you propose. Do not edit until I approve that plan.

Preserve the documented AMD sizes, disks, security boundaries and independent
network/compute states. Do not add paid services or deploy the optional Linux
bastion. Do not read credentials, real tfvars, state, plans or private keys.

Do not run terraform apply/destroy, cloud-changing commands, git push,
reset --hard, git clean, state rm or provider upgrades. Do not change unrelated
files or suppress failing tests. Report exactly what you checked and what you
could not check. Ask me when a required input is missing; never invent it.
```

Check the model's summary against these defaults:

| Setting | This repository |
|---|---|
| Cloud / region | AWS / `us-east-2` |
| Network | `172.17.0.0/16` |
| Linux recommendation | `t3a.medium / 32 GiB encrypted gp3` |
| Windows recommendation | `t3a.large / 128 GiB encrypted gp3` |
| Default inventory | Three Windows Servers, three Rocky Linux VMs, one Windows jump host |
| Optional Linux VPN bastion | Documentation only; not a provisioned compute stack |
| WireGuard/site-to-site rules | Off by default; described in [remote access](remote-access.md) |
| Publishing | No push until explicitly authorized |

`AGENTS.md` is project guidance, not a security boundary. Verify actions in the editor/terminal permission dialog. Reject a command that exceeds the task even if the model says it is necessary.

## 5. First exercise: make a small documentation change

Try this prompt:

```text
Task: Improve docs/troubleshooting.md for first-time Terraform users.
Add one short explanation of the difference between terraform validate and
terraform plan. Link to the existing operations guide. Keep it beginner-friendly.

Scope: docs/troubleshooting.md only. Do not change Terraform or run cloud commands.
Acceptance: explain that validation checks configuration, while a normal plan
can read live cloud resources and show proposed changes. Neither proves that
SSH/RDP works. Show the diff and explain the wording.
```

Read the proposed plan, then respond: “Make that documentation edit only.” In a chat-only tool, ask for a unified diff or an exact replacement section with the filename, then apply it in your editor. Do not run shell commands embedded in an answer just to copy text.

Review the result:

```text
git diff --stat
git diff -- docs/troubleshooting.md
git diff --check
```

Expect only the requested file to change. In a diff, `+` marks additions and `-` marks removals; these markers are not part of the file. `git diff --check` reports whitespace errors, not factual correctness. Open the document and follow its local links too. No Terraform test is needed for a prose-only edit.

## 6. Request a bounded Terraform change

Use a clear task with a purpose, allowed files, constraints and a way to check success. Avoid “fix everything” or “make the lab better.” Here is a **request example**, not a feature already implemented:

```text
Task: Let students optionally label compute resources with a course code.

Inspect networking variables, local.tags, compute_context and compute tag use.
Propose an optional string input named course_code, default null. If provided,
require nonblank text and add a Course tag to the shared tag map passed to compute.
Default null must preserve existing tags and resource behavior.

Scope: only the necessary networking source, mocked tests, variable example
and documentation. Tell me which resources actually consume that map; do not
claim every resource is tagged without checking. Do not restructure the stacks.

Acceptance: tests demonstrate unchanged defaults, a supplied Course tag in the
shared context, and rejection of blank text. Preserve existing tests. Run fmt,
init without a backend, validate and the relevant mocked tests. If credentials
or a real apply appear necessary, stop and explain; do not perform them.

Show your proposed files and approach first. After approval, make the edit and
report the diff, commands/results, and anything requiring a later live plan.
```

Approve the scope before editing. If the model changes VM counts, IP ranges, security rules, provider versions or other files, ask why and request a narrower patch. Documentation examples are not real credentials or approved public addresses.

## 7. Validate code locally

Run one command at a time and stop on failure. For a networking edit, from the repo root:

```text
terraform -chdir=networking fmt -check -recursive
terraform -chdir=networking init -backend=false -input=false -lockfile=readonly
terraform -chdir=networking validate
terraform -chdir=networking test
```

| Command | What to expect |
|---|---|
| `fmt -check` | No output and success when formatting is correct; otherwise format the affected files and review the diff |
| `init -backend=false` | Installs the locked providers/modules without initializing a remote state backend; may require internet |
| `validate` | A configuration-valid success message; does not verify account quota, image availability or connectivity |
| `test` | Existing tests use mocked providers and should report passed runs without deploying resources |

Read any newly generated tests **before executing them**. Terraform tests can provision real resources when not mocked. Do not assume every file the model adds under `tests/` is safe simply because existing tests are mocked. Preserve `.terraform.lock.hcl`; if initialization requests a lock update, investigate instead of adding `-upgrade` automatically.

For compute edits, substitute the affected root, for example:

```text
terraform -chdir=compute/rocky-linux fmt -check -recursive
terraform -chdir=compute/rocky-linux init -backend=false -input=false -lockfile=readonly
terraform -chdir=compute/rocky-linux validate
terraform -chdir=compute/rocky-linux test
```

Other roots are `compute/windows-servers` and `compute/jump-host`. Test additional roots when a shared interface change affects them. Keep their state separate. For a change to `scripts/lab.py`, run the existing Python tests from the repo root:

Windows PowerShell:

```powershell
python -m unittest discover -s tests -v
```

Linux Bash:

```bash
python3 -m unittest discover -s tests -v
```

No cloud login, real plan or deployment belongs in this practice workflow. A live plan is a later instructor-directed step using the correct sandbox account and protected variables. Follow [operations](operations.md) and [compute lifecycle](compute.md) then. State and saved plans can contain secrets; do not send them to the model.

## 8. When the model or a command gets stuck

Give the model the exact command, a **redacted** error and the relevant source snippet. Ask for one diagnosis at a time:

```text
This command failed: [exact command]
This is the redacted error: [error]
The affected source is: [small relevant snippet]

Explain the likely cause and propose the smallest correction. Do not broaden
permissions, change providers, delete state or disable the failing test. Tell
me whether the failure is in the code or the local environment. Wait before edits.
```

| Problem | Next step |
|---|---|
| Model invents a file/resource | Ask it to list actual files and cite the exact path before editing |
| It loses earlier instructions | Start a fresh task with `AGENTS.md`, current diff, requirements and last error |
| Provider download or socket fails | Check network/tool restrictions; report the test as blocked, not passed |
| `validate` passes but tests fail | Inspect the expected behavior and source together; do not just remove the assertion |
| It asks for cloud credentials | Keep credentials outside chat; local mocked validation should not need them |
| It claims to have run tests | Check the actual command output; a suggested command is not execution evidence |
| Change becomes large/confusing | Stop editing, inspect the diff and return to one small task |

Use [troubleshooting](troubleshooting.md) for workstation problems and [remote access](remote-access.md) for SSH/RDP/VPN problems.

## 9. Review and save your work locally

Ask the model for changed files, purpose, cost/security effects and test results. Then review yourself:

```text
git status --short
git diff --stat
git diff
```

Check that VM defaults, addresses, ports, state boundaries and optional feature defaults still match the approved task. Review new files too: ordinary `git diff` does not show the contents of untracked files. Never approve an unexpected paid service, world-open management rule, private key, real `.tfvars`, state or plan in a commit.

For the first documentation exercise, stage only that file:

```text
git add docs/troubleshooting.md
git diff --cached --check
git diff --cached
git commit -m "Explain Terraform validation and planning for students"
```

For a code task, list each reviewed file explicitly in `git add`. A commit stays on your computer. **Do not push while this project's publishing hold is active.** Ask the instructor how to submit the branch/diff; do not change the remote to publish somewhere else.

On your **own student clone**, use your own Git identity, not the maintainer's. Inspect it with `git config --get user.name` and `git config --get user.email`. If needed, set repository-local values with `git config user.name "YOUR NAME"` and `git config user.email "YOUR SCHOOL EMAIL"`. Replace placeholders; do not change a shared instructor checkout's identity.

## 10. Correct or undo an edit

Before undoing anything, use `git diff` and confirm the exact files and changes belong to this exercise. Prefer your editor's diff view to discard individual unwanted hunks. To unstage a file while keeping its edits, use:

```text
git restore --staged docs/troubleshooting.md
```

If the whole uncommitted file edit is unwanted and contains no work you need, `git restore -- docs/troubleshooting.md` discards that file's tracked edits. It cannot recover them afterward. Do not use a repository-wide restore, `reset --hard` or `git clean` as a beginner troubleshooting step.

For an already committed change, ask the instructor to help review `git revert COMMIT_ID`; this creates a new commit undoing the selected commit. **Reverting code does not undo deployed cloud resources.** Cloud recovery needs a separate reviewed Terraform plan and may not restore deleted data.

## What to hand in

Provide the task you gave the model, a short explanation in your own words, the reviewed diff or local commit ID, exact test commands/results and remaining limitations. Include which local model/tool you used if the instructor asks. You should be able to explain every changed block without relying on the model's answer.
