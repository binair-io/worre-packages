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

function Get-RecordSource($Rows) {
    # Optional fields omitted from JSON should follow the same checks as nulls.
    Set-StrictMode -Version 1.0
    $source = $null
    foreach ($row in $Rows) {
        $project = [guid]::Empty
        $environment = 0
        if (!$row -or ![guid]::TryParse([string]$row.scopeId, [ref]$project) -or
            $project -eq [guid]::Empty -or
            ![int]::TryParse([string]$row.environmentId, [ref]$environment) -or
            $environment -le 0) {
            throw 'Cannot verify the project and Environment IDs. Use complete deployment records.'
        }
        if (!$source) {
            $source = [pscustomobject]@{
                Project = $project
                Environment = $environment
            }
        } elseif ($source.Project -ne $project -or $source.Environment -ne $environment) {
            throw 'Each input must contain records from only one project and Environment.'
        }
    }
    $source
}

$qaSource = Get-RecordSource $QaRecords
$prodSource = Get-RecordSource $ProdRecords
if ($qaSource -and $prodSource) {
    if ($qaSource.Project -ne $prodSource.Project) {
        throw 'QA and production must belong to the same project.'
    }
    if ($qaSource.Environment -eq $prodSource.Environment) {
        throw 'QA and production refer to the same Environment. Check the two Environment IDs.'
    }
}

function Get-JobSummary($Rows, $Stage, $Job) {
    Set-StrictMode -Version 1.0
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
