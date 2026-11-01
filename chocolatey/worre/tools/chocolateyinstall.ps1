$ErrorActionPreference = 'Stop'
if (Get-OSArchitectureWidth -Compare 32) { throw 'Worre requires 64-bit Windows.' }
Write-Warning 'Worre installs for the Windows account running Chocolatey. Use the same account to uninstall.'
$packageArgs = @{
    packageName    = $env:ChocolateyPackageName
    fileType       = 'exe'
    url64bit       = 'https://stweworre5jbqjt.blob.core.windows.net/releases/installers/1793562002/worre-setup.exe'
    checksum64     = 'CA4E7EB902FB5EAF1CA2F3ED49548990145B18D6A697A99760983615931F5B56'
    checksumType64 = 'sha256'
    silentArgs     = '/VERYSILENT /SUPPRESSMSGBOXES /NORESTART /SP-'
    validExitCodes = @(0)
    softwareName   = 'Worre version *'
}
Install-ChocolateyPackage @packageArgs
