#Requires -Version 7.0
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
$scriptPath = Join-Path $PSScriptRoot '../Compare-WorreDeployment.ps1'
function New-Record($run, $time, $result = 'succeeded', $stage = 'Ship', $job = 'Publish', $pipeline = 7) {
    [pscustomobject]@{
        scopeId = '11111111-1111-1111-1111-111111111111'
        environmentId = if ($stage -eq 'Test') { 12 } else { 34 }
        definition = @{ id = $pipeline }
        owner = @{ id = $run }
        stageName = $stage
        jobName = $job
        result = $result
        finishTime = $time
    }
}
function Assert-Check($ok, $case) {
    if (!$ok) { throw "Failed $case" }
    "Passed $case"
}
$first = New-Record 201 '2026-01-03T11:00:00+01:00'
$rollback = New-Record 190 '2026-01-03T10:01:00Z'
$failed = New-Record 202 '2026-01-03T10:02:00.250Z' failed
$open = New-Record 203 $null inProgress
$params = @{
    PipelineId = 7
    QaRecords = @(New-Record 201 '2026-01-02T10:00:00Z' succeeded Test QA)
    QaStage = 'Test'
    QaJob = 'QA'
    ProdStage = 'Ship'
    ProdJob = 'Publish'
}
$r = & $scriptPath @params -ProdRecords @($first, $open, $failed)
Assert-Check ($r.Comparison -eq 'Same run' -and $r.ProdLastFinished -eq 202 -and $r.ProdResult -eq 'failed' -and $r.ProdUnfinished -eq 1) 'later failure and unfinished attempt'
$r = & $scriptPath @params -ProdRecords @($rollback, $first)
Assert-Check ($r.Comparison -eq 'Different runs' -and $r.ProdLastSuccess -eq 190) 'rollback across offsets'
foreach ($rows in @(@(), @($failed), @($open))) {
    $r = & $scriptPath @params -ProdRecords $rows
    Assert-Check ($r.Comparison -eq 'Unknown' -and $null -eq $r.ProdLastSuccess) "no success with $($rows.Count) records"
}
$other = @(
    New-Record 402 '2026-01-04T10:00:00Z' succeeded Ship Publish 8
    New-Record 403 '2026-01-04T10:00:00Z' succeeded Ship Other
    New-Record 404 '2026-01-04T10:00:00Z' succeeded Other Publish
)
$r = & $scriptPath @params -ProdRecords ($other + $first)
Assert-Check ($r.ProdLastSuccess -eq 201) 'filters pipeline, stage and job'
$cases = @{
    'Tied finish times' = New-Record 809 '2026-01-03T10:00:00Z'
    'Missing run ID' = New-Record 0 '2026-01-03T10:01:00Z'
    'Missing stage' = New-Record 1 '2026-01-03T10:01:00Z' succeeded '' Publish
    'Expected a finish time' = New-Record 2 '2026-01-03T10:02:00'
}
foreach ($case in $cases.Keys) {
    $caught = $false
    try { & $scriptPath @params -ProdRecords @($first, $failed, $cases[$case]) | Out-Null }
    catch { $caught = $_.Exception.Message.StartsWith($case) }
    Assert-Check $caught $case
}

function Assert-SourceError($records, $expected) {
    $caught = $false
    try { & $scriptPath @params -ProdRecords $records | Out-Null }
    catch { $caught = $_.Exception.Message.StartsWith($expected) }
    Assert-Check $caught $expected
}
$bad = New-Record 201 '2026-01-03T11:00:00+01:00'
$bad.environmentId = 12
Assert-SourceError @($bad) 'QA and production refer to the same Environment'
Assert-SourceError @($first, $bad) 'Each input must contain records'
$bad.environmentId = 34
$bad.scopeId = '22222222-2222-2222-2222-222222222222'
Assert-SourceError @($bad) 'QA and production must belong to the same project'
Assert-SourceError @($first, $bad) 'Each input must contain records'
$bad.scopeId = $null
Assert-SourceError @($bad) 'Cannot verify'
$bad.scopeId = $first.scopeId
$bad.environmentId = 0
Assert-SourceError @($bad) 'Cannot verify'
$bad.PSObject.Properties.Remove('environmentId')
Assert-SourceError @($bad) 'Cannot verify'
$open.PSObject.Properties.Remove('finishTime')
$r = & $scriptPath @params -ProdRecords @($open)
Assert-Check ($r.ProdUnfinished -eq 1 -and $r.Comparison -eq 'Unknown') 'unfinished record without finishTime'
