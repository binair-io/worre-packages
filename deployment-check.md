# Is this the job that shipped the change?

You can check with a release you already ran. You don’t need to install Worre, edit your YAML or approve anything.

1. In Azure DevOps Services, open **Pipelines > Environments**. Choose the target environment and open **Deployments**.
2. Find a completed deployment from the pipeline you care about. Follow it back to the run.
3. Open the job logs. Which step actually changed the target? If your YAML uses templates, the logs show which steps ran.

## What did you find?

| What the job did | What you can tell from the record |
| --- | --- |
| Ran a Helm upgrade or applied Kubernetes manifests | Which pipeline run attempted the rollout and how the job ended. Check AKS separately for the image running now. |
| Ran Terraform plan | Which run produced the plan. A green job alone doesn’t say whether the plan found changes. |
| Ran Terraform apply | Which run executed the apply. Check the log for what changed. |
| Ran a checkpoint after approval, then a different job shipped the app | Which run reached the checkpoint. Check the shipping job separately. |
| Still waiting for approval | The stage might not have started. Keep the waiting run separate from the last completed deployment. |

## Did Terraform Apply run?

Suppose run 41 applied a change. Run 42 finished Plan successfully in the same Environment. In Worre Desktop, hover over the Environment cell and check which deployment jobs Azure recorded for run 42. A successful Plan on its own tells you nothing about whether Apply ran.

Open run 42 and check the Apply job and its steps. If it never started, check the last successful Apply separately. A failed Apply can leave partial changes. Even a successful Apply can report no changes.

If both jobs target the Environment, [compare Plan and Apply by job](stage-history.md#check-terraform-plan-and-apply-separately) using the history you already have.

## Why do the build numbers differ?

Suppose your build pipeline produces package **418**. A separate deployment pipeline ships it to QA in run **72** and to production in run **75**. Worre shows **72** and **75** in that deployment pipeline’s row. Both runs could have shipped the same package.

Open each deployment run in Azure DevOps. If the pipeline uses [pipeline resources](https://learn.microsoft.com/en-us/azure/devops/pipelines/process/resources?view=azure-devops#traceability), check which source run and artifact it consumed. Then check the deploy step to see which package or image it actually used. For a handover, record both numbers, for example “Production deploy 75 used app build 418.”

## Two jobs that look similar

These are excerpts to recognise in your own pipeline. The task inputs and other steps are omitted.

**The deployment job runs the AKS task.** Check the task log to confirm the action and target.

```yaml
jobs:
  - deployment: Rollout
    environment: production
    strategy:
      runOnce:
        deploy:
          steps:
            - task: KubernetesManifest@1
              inputs:
                action: deploy
```

**The deployment job only records a checkpoint.** The actual rollout is a separate job. If it fails, the checkpoint can still be green.

```yaml
jobs:
  - deployment: Checkpoint
    environment: production
    strategy:
      runOnce:
        deploy:
          steps:
            - script: echo "Checks passed"
  - job: Rollout
    dependsOn: Checkpoint
    steps:
      - task: KubernetesManifest@1
        inputs:
          action: deploy
```

Azure DevOps evaluates [resource checks before a stage starts](https://learn.microsoft.com/en-us/azure/devops/pipelines/process/approvals?view=azure-devops). The echo step doesn’t create an approval. A job can also [target a resource within an Environment](https://learn.microsoft.com/en-us/azure/devops/pipelines/process/environments?view=azure-devops) using `environment.name` and `resourceName`.

## The run is waiting. Why is there no orange icon?

Open the run in Azure DevOps and check where it paused.

* **Before the stage starts.** Worre looks for pending approval checkpoints on the run. Check the build row as well as the Environment cell. If you can’t see an expected approval, check the selected pipeline and your access in Azure DevOps.
* **Inside a job.** A [ManualValidation task](https://learn.microsoft.com/en-us/azure/devops/pipelines/tasks/reference/manual-validation-v0?view=azure-pipelines) pauses the run inside a stage. Worre doesn’t treat that task as an approval checkpoint. Open the task in Azure DevOps to see the instructions.

For example, a pipeline might pause for manual validation before a separate job publishes a NuGet package. While it waits, the Environment can still show the previous publish. A missing orange icon alone can’t tell you whether the run needs attention.

## Compare one run

If the Environment records the job you care about, [check sign-in permissions](README.md#will-it-work-on-my-project) first. If your organisation allows it, [install Worre on Windows](https://worre.dev/download/windows). Pick the same project, Environment and pipeline. Compare the latest recorded run and its status with Azure DevOps. A newer build can exist without having reached that Environment. To compare an older deployment in Worre Desktop, open the Environment cell’s tooltip, choose **View deployment history**, and click the build number. Check that Azure DevOps opens the run you picked.

On Ubuntu 24.04 or Debian 12 (x64), [install the Worre CLI](https://worre.dev/docs/cli/#install-on-ubuntu-or-debian). Run `worre-cli` to connect your project and compare the current deployment. The history walkthrough above uses the Windows desktop app.

If the history is empty, check the project, your access and the job’s target first. A regular `job:` inside a stage called Production doesn’t create a deployment record by itself. If two jobs share a pipeline and Environment, [check the job history](stage-history.md) before relying on a single dashboard cell.

**Trying it with a teammate?** Have one person start in Azure DevOps and the other in Worre. Did you pick the same run? [Tell me how it went](mailto:info@binair.io?subject=Worre%20deployment%20check) or reply to the person who shared this guide. If you had to open another screen, which one was it? Leave out names, IDs, logs and screenshots.

[Check sign-in permissions and workspace setup](README.md#will-it-work-on-my-project) · [Watch the sample demo](https://worre.dev/#overview) · [Give feedback on GitHub or by email](README.md#how-did-the-check-go)
