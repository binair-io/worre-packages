# Which deployment do I mention at handover?

Run 104 deployed the API but failed on the website. Run 103 was the last successful website deployment. If you only look at the latest success for the whole environment, you can miss that difference.

## Try it offline

Paste this into PowerShell 7. The three records below are examples from one Environment. You don't need an Azure account or Worre for this part.

```powershell
$history = @'
[
  {"id":41,"definition":{"id":7,"name":"Orders"},"stageName":"Deploy","jobName":"Web","owner":{"id":103},"finishTime":"2026-12-01T09:00:00Z","result":"succeeded"},
  {"id":42,"definition":{"id":7,"name":"Orders"},"stageName":"Deploy","jobName":"API","owner":{"id":104},"finishTime":"2026-12-01T10:00:00Z","result":"succeeded"},
  {"id":43,"definition":{"id":7,"name":"Orders"},"stageName":"Deploy","jobName":"Web","owner":{"id":104},"finishTime":"2026-12-01T10:05:00Z","result":"failed"}
]
'@ | ConvertFrom-Json
```

Group finished records by pipeline ID, stage and job. The API and website share a stage here. Grouping by stage alone would hide the website's last successful deployment. Sort by finish time, using the record ID to break ties.

```powershell
function Get-WorreStageHistory {
    param([Parameter(Mandatory)][AllowEmptyCollection()][object[]]$Records)

    $finished = foreach ($record in $Records) {
        if (-not $record.finishTime) { continue }
        if (-not $record.definition.id -or -not $record.stageName -or -not $record.jobName -or
            -not $record.owner.id -or -not $record.result -or -not $record.id) {
            throw 'Incomplete deployment record. Check the original history.'
        }
        [pscustomobject]@{
            PipelineId = $record.definition.id
            Pipeline = $record.definition.name
            Stage = $record.stageName
            Job = $record.jobName
            Run = $record.owner.id
            Result = $record.result
            Finished = [datetimeoffset]$record.finishTime
            RecordId = [long]$record.id
        }
    }
    foreach ($group in ($finished | Sort-Object PipelineId, Stage, Job | Group-Object PipelineId, Stage, Job)) {
        $sorted = $group.Group | Sort-Object Finished, RecordId -Descending
        $latest = $sorted | Select-Object -First 1
        $ok = $sorted | Where-Object Result -eq 'succeeded' | Select-Object -First 1
        [pscustomobject]@{
            PipelineId = $latest.PipelineId
            Pipeline = $latest.Pipeline
            Stage = $latest.Stage
            Job = $latest.Job
            LastFinished = $latest.Run
            Result = $latest.Result
            LastSuccess = if ($ok) { $ok.Run }
        }
    }
}

Get-WorreStageHistory -Records $history
```

| PipelineId | Pipeline | Stage | Job | LastFinished | Result | LastSuccess |
|---|---|---|---|---|---|---|
| 7 | Orders | Deploy | API | 104 | succeeded | 104 |
| 7 | Orders | Deploy | Web | 104 | failed | 103 |

These numbers are run IDs. A blank LastSuccess means no record in that group had the result `succeeded`. A deployment result only describes that record. Check the full run and the service itself before assuming what's live, especially after a partial failure. If a finished record lacks a stage or job name, the script stops to avoid combining unrelated deployments. [Azure DevOps deployment record fields](https://learn.microsoft.com/en-us/rest/api/azure/devops/environments/environmentdeploymentrecords/list?view=azure-devops-rest-7.2)

## Check Terraform Plan and Apply separately

Keep the function above in your PowerShell session. Here are two sample records from one Environment. The jobs share a stage and use different job names.

```powershell
$terraform = @'
[
  {"id":1,"definition":{"id":7,"name":"Infrastructure"},"stageName":"Release","jobName":"Apply","owner":{"id":41},"finishTime":"2026-12-01T10:00:00Z","result":"succeeded"},
  {"id":2,"definition":{"id":7,"name":"Infrastructure"},"stageName":"Release","jobName":"Plan","owner":{"id":42},"finishTime":"2026-12-02T10:00:00Z","result":"succeeded"}
]
'@ | ConvertFrom-Json
Get-WorreStageHistory -Records $terraform
```

Plan last succeeded on run **42**. Apply last succeeded on **41**. There’s no finished Apply record for run 42 in this sample. Open that run to check whether Apply is waiting, skipped, running or recorded elsewhere.

If Apply later fails on run 42, its row will show **LastFinished 42**, **Result failed** and **LastSuccess 41**. Check the Apply log for partial changes. If Apply succeeds, check what actually changed before handing over.

## Compare one release with a teammate

On Azure DevOps Services, open **Pipelines > Environments**, choose an environment used by your YAML deployment jobs, then open **Deployments**. Pick one deployment job in a specific pipeline and stage. Have one person find its last successful deployment in the portal and the other use the report.

Follow the [Worre CLI setup for Windows, Ubuntu 24.04 LTS or Debian 12](https://worre.dev/docs/cli/) if your organisation allows it. The example below uses PowerShell 7 on all three platforms. Keep the function above in the same PowerShell session. Replace the example organisation, project and numeric Environment ID below. The command only reads deployment history. It won't start or approve a release.

```powershell
$json = worre-cli deployments my-org 'My Project' 42
if ($LASTEXITCODE -ne 0) { throw 'Could not load deployment history.' }
$records = ConvertFrom-Json -InputObject ($json -join [Environment]::NewLine) -NoEnumerate
Get-WorreStageHistory -Records $records
```

Clear the session credential as described in the CLI guide. Worre is always free for developers.

[Did you both find the same run?](mailto:info@binair.io?subject=Worre%20stage%20history) A yes or no and what tripped you up is enough. Please keep project names, output, screenshots and credentials private.

[Other ways to give feedback or ask for help](README.md#how-did-the-check-go)

