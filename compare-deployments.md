# Did QA and production last succeed on the same run?

17 December 2026

I made [Compare-WorreDeployment.ps1](Compare-WorreDeployment.ps1) for a handover where one person checks QA and another checks production. It compares the last successful run IDs and shows the latest finished attempt for each job. A failed deployment can leave the same last success on both sides.

The script is free for developers. It takes two arrays of records in memory. It doesn't connect to Azure DevOps, read credentials, write files or approve anything. The optional Worre CLI commands below read deployment history from Azure DevOps Services.

## Try it offline

Review the script and save it under its original name. Open PowerShell 7 in that folder. Follow your organisation's script policy. You can try this example without Worre or an Azure account.

```powershell
$qa = '[{"scopeId":"11111111-1111-1111-1111-111111111111","environmentId":12,"definition":{"id":7},"owner":{"id":42},"stageName":"Test","jobName":"PushQA","finishTime":"2026-12-01T10:00:00Z","result":"succeeded"}]' | ConvertFrom-Json -NoEnumerate
$prod = @'
[
  {"scopeId":"11111111-1111-1111-1111-111111111111","environmentId":34,"definition":{"id":7},"owner":{"id":42},"stageName":"Release","jobName":"PushProd","finishTime":"2026-12-01T11:00:00Z","result":"succeeded"},
  {"scopeId":"11111111-1111-1111-1111-111111111111","environmentId":34,"definition":{"id":7},"owner":{"id":43},"stageName":"Release","jobName":"PushProd","finishTime":"2026-12-01T12:00:00Z","result":"failed"}
]
'@ | ConvertFrom-Json -NoEnumerate
$jobs = @{
    PipelineId = 7
    QaStage = 'Test'
    QaJob = 'PushQA'
    ProdStage = 'Release'
    ProdJob = 'PushProd'
}
./Compare-WorreDeployment.ps1 @jobs -QaRecords $qa -ProdRecords $prod
```

Both jobs last succeeded on run 42. The production attempt on run 43 failed. Check what changed during that attempt before saying what's live.

## Compare one real release

Use one Azure DevOps Services project with one YAML pipeline that deploys to two Environments. Choose a job for each environment. Use the stage and job identifiers from YAML. The pipeline definition ID is different from the individual run IDs.

On Windows, follow the [Worre CLI setup](https://worre.dev/docs/cli/) if your team allows it. Keep the same PowerShell session and update the five values in `$jobs` above. Replace the organisation, project and two numeric Environment IDs below. Keep the records private.

```powershell
function Read-WorreRecords([int]$EnvironmentId) {
    $json = worre-cli deployments my-org 'My Project' $EnvironmentId
    if ($LASTEXITCODE -ne 0 -or !$json) { throw 'Could not load deployment history.' }
    ConvertFrom-Json -InputObject ($json -join [Environment]::NewLine) -NoEnumerate -ErrorAction Stop
}
$qa = Read-WorreRecords 12
$prod = Read-WorreRecords 34
./Compare-WorreDeployment.ps1 @jobs -QaRecords $qa -ProdRecords $prod
```

Clear the session credential as described in the CLI guide. Compare both jobs with **Pipelines > Environments > Deployments**. Check any unfinished records in Azure DevOps. An unfinished record doesn't tell you why a job is waiting.

- **Same run** means both last successes point to one run. Verify the artifact and running version separately.
- **Different runs** means the two last successes differ. A rollback can put an older run back in production.
- **Unknown** means at least one side has no matching success in the records supplied. Check the stage, job and available history.

Use records from the same project and pipeline. The script checks that the project IDs (`scopeId`) match and that the two Environment IDs (`environmentId`) differ. If either ID is missing from a record, it stops. It cannot check whether you picked the intended environments or retrieved every page. It counts only `succeeded` as a success. If finish times tie for the latest attempt or latest success, check the runs manually.

[View the offline tests](tests/Compare-WorreDeployment.Tests.ps1) · [Check the Azure DevOps record format](https://learn.microsoft.com/en-us/rest/api/azure/devops/environments/environmentdeploymentrecords/list?view=azure-devops-rest-7.2)

Would your team use this at the next handover? [Tell me what you'd check next](mailto:info@binair.io?subject=Worre%20release%20handover) or reply where we spoke. Please leave out names, IDs, logs and screenshots.
