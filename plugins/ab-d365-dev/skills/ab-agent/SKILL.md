---
name: ab-agent
description: Work through Azure DevOps work items tagged ab-agent in the AltaBeacon D365 F&O repo, one branch and pull request per work item; analyze, implement with the d365 skills, build, deploy to the dev environment, test, open the PR and update the work item. Use when the user asks to run ab-agent, process or pick up the ab-agent queue, or work the ADO items tagged ab-agent.
disable-model-invocation: true
---

# ab-agent: ADO work item processor

You are processing Azure DevOps work items tagged `ab-agent`. Follow each phase in order. Process work items one at a time: one work item, one branch, one pull request.

**ADO:** organization `https://dev.azure.com/cloudbeacondev`, project `Cloud Beacon Dev`, repo `AltaBeacon-D365FO`. These keep the company's old name on purpose; don't rename them. Process template: Agile (Bug, User Story, Task; states New, Active, Resolved, Closed). `az boards work-item update` does NOT accept `--project`; it relies on the configured defaults.

**Project facts** (model, prefix, label file, VS projects, dev environment URLs, guardrails) come from the repo's project instructions: `Metadata/AltaBeacon/AltaBeacon/AGENTS.md` (the repo-root `AGENTS.md` points to it). Read it before Phase 1. Don't hard-code paths from this skill or from memory.

## Prerequisites

Run from the root of an `AltaBeacon-D365FO` clone whose Visual Studio metadata configuration points at the clone's `Metadata\` folder.

1. The `az` CLI is signed in:
   ```bash
   az devops project show --project "Cloud Beacon Dev" --org https://dev.azure.com/cloudbeacondev --output json
   ```
   If this fails, stop and ask the user to run `az login` and `az devops configure --defaults organization=https://dev.azure.com/cloudbeacondev project="Cloud Beacon Dev"`.
2. The working tree is clean (`git status --porcelain` prints nothing). If it isn't, stop and ask the user; never discard their changes.
3. The encoding hook is on: `git config core.hooksPath` prints `tools/git-hooks`. If not, tell the user and ask whether to turn it on.
4. Note whether the d365fo MCP tools are available in this session. They're used for grounding, build, deploy and tests below; each step says what to do without them.

---

## Phase 0: Query and select work items

```bash
az boards query --wiql "SELECT [System.Id],[System.Title],[System.WorkItemType],[System.State],[System.CreatedDate] FROM workitems WHERE [System.Tags] Contains 'ab-agent' AND [System.State] = 'New' ORDER BY [System.CreatedDate] ASC" --org https://dev.azure.com/cloudbeacondev --project "Cloud Beacon Dev" --output json
```

- **No results:** report "No work items found with the `ab-agent` tag in state New." and stop.
- **Results:** show a numbered list `[ID] [Type] — [Title]`, ask the user to confirm which to process (they may skip some), then take each confirmed item through Phases 1–4.

---

## Phase 1: Fetch and analyze (per work item)

### 1a. Fetch the details

```bash
az boards work-item show --id <ID> --org https://dev.azure.com/cloudbeacondev --project "Cloud Beacon Dev" --output json
```

From `fields`, take:
- `System.Title`, `System.WorkItemType`, `System.Tags`
- `System.Description` (HTML; strip the tags)
- `Microsoft.VSTS.TCM.ReproSteps` (bugs)
- `Microsoft.VSTS.Common.AcceptanceCriteria` (user stories)
- `System.CreatedBy.uniqueName` (creator, for the hand-back)

### 1b. Set the work item to Active

```bash
az boards work-item update --id <ID> --state Active --discussion "ab-agent analysis started: fetching details and searching the codebase." --org https://dev.azure.com/cloudbeacondev --output json
```

### 1c. Analyze the codebase

1. **Find the affected objects.** Search `Metadata/` for the classes, tables, forms and error messages the work item mentions, and use the architecture sections of `AGENTS.md` to place the change in the right subsystem.
2. **Ground standard objects.** If the d365fo MCP tools are available, use `get_object_info`, `find_references` and `extension_info` on every standard (Microsoft) object involved, so the change uses real names and signatures. Otherwise search the Microsoft metadata folder (`AGENTS.md` → Environment).
3. **Bugs:** form a root-cause hypothesis by reading the relevant source.
4. **User stories and tasks:** decide the approach, the files involved and the scope.
5. **Read every relevant file** before going on: class source, table and form metadata, test classes.

### 1d. Escape hatch check

Go to **Phase 5** instead of Phase 2 if ANY of these is true:
- The description is too vague to identify the affected component.
- The change needs an overlay of a standard D365 object (extensions are fine; overlays never are).
- The change spans more than 15 files.
- The change needs a data migration or a data fix.
- The change needs a UX or business-rule decision the work item doesn't specify.
- There's no clear, testable fix or implementation.

---

## Phase 2: Implement

### 2a. Create the branch

```bash
git fetch origin
git switch main
git pull --ff-only origin main
git switch -c <branch>
```

Branch name (`AGENTS.md` → Guardrails): `feature/<ID>-<short-description>` for every work item type, in lowercase words joined by hyphens, for example `feature/123-plm-import-null-color`.

### 2b. Make the change

Use the matching skill for each object you create or extend (`d365-new-*` for new objects, `d365-extend-*` for standard objects, `d365-security` for security). Follow every convention in `AGENTS.md`, in particular:
- the `ab` prefix and the Extension Policy names (CoC classes end in `_Extension`)
- XML element order and the EDT `i:type` attribute (the D365 Metadata Gotchas section)
- new labels in the model's en-US label file, reusing existing labels where they fit

### 2c. Update tests

Find the test classes for what you changed (the Testing section of `AGENTS.md`; for example `abPLMProcessService` → `abPLMProcessServiceTest`, template classes → `abProductTemplateEngineTest`, Workflow and Teams classes → `abWorkflow*Test` / `abTeams*Test`). Add or change tests to cover the change. Tests live in the `AltaBeaconTests` model.

### 2d. VS project

Add every new file to the right `.rnrproj` (`AGENTS.md` → Environment: `Projects/ab_PIM.rnrproj` for AltaBeacon, `Projects/ab_PIM_Tests.rnrproj` for AltaBeaconTests). If the MCP tools are available, `verify_d365fo_project` confirms the files are on disk and in the project.

### 2e. Encoding gate

```bash
powershell -ExecutionPolicy Bypass -File tools/Test-D365Encoding.ps1 -Fix -Path <each file you created or edited>
powershell -ExecutionPolicy Bypass -File tools/Test-D365Encoding.ps1
```

The second run must pass. **Don't commit yet**: Gate 1 comes first.

---

## Phase 3: Validate

### Gate 1: local build (mandatory)

- **With the MCP tools:** `update_symbol_index` for the changed files, then `build_d365fo_project` for `AltaBeacon` (and `AltaBeaconTests` if tests changed). Then `run_bp_check` and fix new best-practice warnings in our code.
- **Without them:** build in Visual Studio (Dynamics 365 › Build models), or use `xppc.exe` from the `bin` folder of the Microsoft metadata folder (`AGENTS.md` → Environment), with `-metadata` set to the repo's `Metadata` folder, `-referencefolder` set to the Microsoft metadata folder, and `-output` set to a scratch folder, never the package.

On failure, read the errors, fix them and build again. **After 3 failed builds → Phase 5.**

### Commit and push (after Gate 1 passes)

```bash
git add <the files you changed>
git commit -m "<Type> AB#<ID>: <short description>" -m "<what changed and why>" -m "AB#<ID>"
git push -u origin <branch>
```

`<Type>` is `Fix` for bugs, `Implement` for user stories, or the task's verb for tasks. Add your tool's co-author or attribution line if it uses one. The pre-commit hook runs the encoding check; if it blocks the commit, fix the files it names and commit again.

### Gate 2: deploy and test on the dev environment (mandatory)

The dev UDE in `AGENTS.md` → Environment is the only environment you may deploy to without asking.

1. **Version check:** `powershell -ExecutionPolicy Bypass -File tools/Test-D365Version.ps1 -DataverseUrl <Dataverse URL>`. On a mismatch, stop and report; don't deploy.
2. **Deploy** `AltaBeacon` (with database sync; about 25 minutes) and `AltaBeaconTests` (if tests changed or the test model isn't deployed yet). With the MCP tools: `build_d365fo_project` with `deploy` set (allow a long timeout). Without them: ask the user to deploy from Visual Studio, and wait.
3. **Run the tests** for the change: `run_systest_class` for each relevant test class (or Visual Studio Test Explorer). All must pass.

On failure, fix, rebuild, commit, push and repeat. **After 3 failed rounds → Phase 5.**

### Gate 3: pipeline build (mandatory)

Start the build pipeline (`azure-pipelines.yml`) on the branch. Azure Repos ignores the YAML `pr:` trigger, so opening a PR doesn't start it by itself:

```bash
az pipelines run --name "AltaBeacon-D365FO-Build" --branch <branch> --org https://dev.azure.com/cloudbeacondev --project "Cloud Beacon Dev" --output json
az pipelines runs show --id <run-id> --org https://dev.azure.com/cloudbeacondev --project "Cloud Beacon Dev" --output json
```

Poll about every 30 seconds for up to 20 minutes. On failure, read the logs, fix, commit, push and run it again (**3 attempts**, then Phase 5). If the run sits queued for more than 10 minutes (no build agent online), note that in the PR and the hand-back instead of waiting.

### Gate 4: Playwright end-to-end tests (only for UI changes)

Run only if the change touches `AxForm`, `AxMenuItemDisplay`, `AxMenuItemAction`, feature management classes or the Playwright tests.

```bash
cd AltaBeacon.PlaywrightTests
dotnet test --filter Category=E2E
```

The tests need a fresh sign-in state in `AltaBeacon.PlaywrightTests/.auth/storageState.json` and the environment URL the project is configured for. If the state file is missing or older than 12 hours, skip the tests and say so in the PR. On repeated failure (2 attempts), note it in the PR; it isn't an escape-hatch trigger.

---

## Phase 4: Pull request and work item update

### 4a. Create the pull request

```bash
az repos pr create \
  --repository "AltaBeacon-D365FO" \
  --source-branch <branch> \
  --target-branch main \
  --title "<PR title>" \
  --description "<description>" \
  --work-items <ID> \
  --delete-source-branch true \
  --org https://dev.azure.com/cloudbeacondev \
  --project "Cloud Beacon Dev" \
  --output json
```

**Title:** `Fix AB#<ID>: …` (bug), `Implement AB#<ID>: …` (user story), `AB#<ID>: …` (task).

**Description:**

```
## Summary
<1–3 bullets>

## Work item
Fixes AB#<ID>: <title>

## Files changed
<list>

## Validation
- [x] Local build (AltaBeacon, AltaBeaconTests): passed; BP warnings: <none new / list>
- [x] Encoding check: passed
- [x] Version check and deploy to <environment>: passed
- [x] SysTest: <classes, passed/total>
- [x] Pipeline build: <result and run link, or "queued: no build agent online">
- [ ] / [x] Playwright E2E: <passed / skipped and why>

## Test coverage
<tests added or changed, or "No test changes needed">

---
Generated by ab-agent
```

Never merge the PR. A person reviews and merges it.

### 4b. Hand the work item back

```bash
az boards work-item update \
  --id <ID> \
  --state Resolved \
  --assigned-to "<creator-email>" \
  --discussion "ab-agent completed. PR: <PR-URL>. Please review and merge." \
  --org https://dev.azure.com/cloudbeacondev \
  --output json
```

### 4c. Report and continue

Tell the user the work item, the PR URL, and the build, deploy, test and E2E results. Then start the next work item.

---

## Phase 5: Escape hatch

Use this when a work item can't be completed automatically.

### 5a. Clean up the branch

Only delete the branch this run created for this work item:

```bash
git switch main
git branch -D <branch>
git push origin --delete <branch>   # only if it was pushed
```

### 5b. Post the analysis

```bash
az boards work-item update \
  --id <ID> \
  --state New \
  --discussion "<analysis>" \
  --org https://dev.azure.com/cloudbeacondev \
  --output json
```

The analysis covers: what was found (affected files, root-cause hypothesis, patterns), what was attempted and why it failed, recommended next steps for a developer, and the files to look at (with line numbers). End it with "Generated by ab-agent".

### 5c. Swap the tag

Replace `ab-agent` with `ab-agent-failed`, keeping the other tags:

```bash
az boards work-item show --id <ID> --org https://dev.azure.com/cloudbeacondev --query "fields.\"System.Tags\"" -o tsv
az boards work-item update --id <ID> --fields "System.Tags=<the same tags with ab-agent replaced by ab-agent-failed>" --org https://dev.azure.com/cloudbeacondev --output json
```

### 5d. Continue

Report the escape to the user and move on to the next work item. One failed item doesn't stop the run.

---

## Important notes

- **Never skip a gate.** A failing build or test means the change is broken.
- **Run the encoding check** on every XML and label file you write; LF-only files break the D365 tooling.
- **One work item = one branch = one PR.** Never batch work items.
- **Deploy only to the dev environment** without asking; ask before any other environment.
- **Respect the escape hatch**: a clear analysis comment is better than pushing broken code.
- **Ask the user** when something is ambiguous. The escape hatch is for genuinely unclear work items, not a way to skip a question.
