$ErrorActionPreference = 'Stop'
$keys = @(Get-UninstallRegistryKey -SoftwareName 'Worre version *' | Where-Object {
    $_.PSChildName -eq '{B598450B-DC90-41AF-906F-A59921D802B4}_is1'
})
if ($keys.Count -gt 1) { throw 'Multiple Worre installations found. Uninstall from the account that installed this package.' }
if ($keys.Count -eq 0) { Write-Warning 'Worre is not registered for this Windows account; no application was uninstalled.'; return }
$packageArgs = @{
    packageName    = $env:ChocolateyPackageName
    fileType       = 'exe'
    file           = Join-Path $keys[0].InstallLocation 'unins000.exe'
    silentArgs     = '/VERYSILENT /SUPPRESSMSGBOXES /NORESTART'
    validExitCodes = @(0)
}
Uninstall-ChocolateyPackage @packageArgs
