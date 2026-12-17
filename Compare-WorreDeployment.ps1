#Requires -Version 7.0
# Compare two deployment jobs in one Azure DevOps project and YAML pipeline.
# Input is local. This script makes no requests and takes no credentials.
[CmdletBinding()]
param(
    [Parameter(Mandatory)][ValidateRange(1,2147483647)][int]$PipelineId,
    [Parameter(Mandatory)][AllowEmptyCollection()][object[]]$QaRecords,
    [Parameter(Mandatory)][string]$QaStage,
    [Parameter(Mandatory)][string]$QaJob,
    [Parameter(Mandatory)][AllowEmptyCollection()][object[]]$ProdRecords,
    [Parameter(Mandatory)][string]$ProdStage,
    [Parameter(Mandatory)][string]$ProdJob
)
$ErrorActionPreference = 'Stop'

function Get-JobSummary($Rows, $Stage, $Job) {
    $pending = 0
    $finished = foreach ($row in $Rows) {
        if (-not $row.definition.id) { throw 'Expected an array of deployment records with pipeline IDs.' }
        if ([long]$row.definition.id -ne $PipelineId) { continue }
        if (-not $row.stageName -or -not $row.jobName) { throw 'Missing stage or job name in the selected pipeline.' }
        if ($row.stageName -ne $Stage -or $row.jobName -ne $Job) { continue }
        if (-not $row.finishTime) {
            $pending++
            continue
        }
        if ([long]$row.owner.id -le 0 -or -not $row.result) { throw 'Missing run ID or result.' }
        $stamp = $row.finishTime
        if ($stamp -is [string] -and $stamp -notmatch '(Z|[+-]\d\d:\d\d)$') {
            throw 'Expected a finish time with a UTC offset or Z.'
        }
        if ($stamp -is [datetime] -and $stamp.Kind -eq 'Unspecified') { throw 'Missing time zone.' }
        [pscustomobject]@{
            Time = ([datetimeoffset]$stamp).UtcDateTime
            Run = [long]$row.owner.id
            Result = [string]$row.result
        }
    }
    $ordered = @($finished | Sort-Object Time -Descending)
    $success = @($ordered | Where-Object Result -eq 'succeeded')
    foreach ($list in @($ordered, $success)) {
        if ($list.Count -gt 1 -and $list[0].Time -eq $list[1].Time) {
            throw 'Tied finish times. Check the individual jobs in Azure DevOps.'
        }
    }
    [pscustomobject]@{
        LastSuccess = if ($success.Count) { $success[0].Run }
        LastFinished = if ($ordered.Count) { $ordered[0].Run }
        Result = if ($ordered.Count) { $ordered[0].Result }
        Unfinished = $pending
    }
}

$qa = Get-JobSummary $QaRecords $QaStage $QaJob
$prod = Get-JobSummary $ProdRecords $ProdStage $ProdJob
[pscustomobject]@{
    Comparison = if (!$qa.LastSuccess -or !$prod.LastSuccess) { 'Unknown' }
                 elseif ($qa.LastSuccess -eq $prod.LastSuccess) { 'Same run' }
                 else { 'Different runs' }
    QaLastSuccess = $qa.LastSuccess
    ProdLastSuccess = $prod.LastSuccess
    QaLastFinished = $qa.LastFinished
    QaResult = $qa.Result
    ProdLastFinished = $prod.LastFinished
    ProdResult = $prod.Result
    QaUnfinished = $qa.Unfinished
    ProdUnfinished = $prod.Unfinished
}
