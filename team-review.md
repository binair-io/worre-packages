# Before you connect a work project

The installer check below covers **Worre Desktop 0.9.3129** on Windows x64. The account, storage and network review below was written for 0.9.2579. For current access guidance, see [permissions and view-only access](https://worre.dev/docs/#permissions-and-view-only-access). I wrote it for the developer and IT reviewer deciding whether to try Worre on an existing Azure DevOps Services release. It describes the installer and release code. It isn't an independent security audit.

Developers always use Worre free. Company management and governance are planned paid features. You can compare an existing release without starting, approving or cancelling a run.

## What would we install?

The [Windows download](https://worre.dev/download/windows) includes the desktop app and CLI. Setup installs under the current Windows account, normally in `%LOCALAPPDATA%\Programs\Worre`, and can add that folder to the user's `PATH`. Check your organisation's software policy and the [preview terms](https://worre.dev/terms.html) first.

If you already have the installer, you can check it without running it. Open PowerShell in the folder containing `worre-setup.exe`. These checks apply **only to version 0.9.3129**. The download link may point to a later release.

```powershell
& {
    $ErrorActionPreference = 'Stop'
    $file = Get-Item -LiteralPath '.\worre-setup.exe'
    $version = $file.VersionInfo.ProductVersion.Trim()
    if ($version -ne '0.9.3129') {
        throw "Found version $version. Get the checks for that release before proceeding."
    }
    $expected = '980C47E4CF75532EE99DCA903BECEDEAB4E9B8194AEA5F1625031EBE7212CD2C'
    $hash = (Get-FileHash -LiteralPath $file.FullName -Algorithm SHA256).Hash
    if ($hash -ne $expected) { throw 'Installer hash mismatch. Stop here.' }
    $signature = Get-AuthenticodeSignature -LiteralPath $file.FullName
    if ($signature.Status -ne 'Valid') { throw "Signature status is $($signature.Status). Stop here." }
    $publisher = $signature.SignerCertificate.GetNameInfo('SimpleName', $false)
    if ($publisher -ne 'Binair') { throw 'Unexpected publisher. Stop here.' }
    "Version $version matches the published hash and has a valid $publisher signature."
}
```

Microsoft documents [Get-FileHash](https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.utility/get-filehash) and [Get-AuthenticodeSignature](https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.security/get-authenticodesignature). A match identifies the installer. Your team still decides whether to allow it.

## What can the app do?

- **Account access.** Microsoft sign-in uses delegated Azure DevOps access. Worre can approve runs and cancel older waiting runs when the account has those rights. Selecting one project filters the view. It doesn't restrict the account. For a viewing trial, use an approved account that can read the relevant runs and deployments without approval or cancellation rights.
- **Local data.** Workspace settings and readable deployment history remain under `%LOCALAPPDATA%\Worre` after sign-out. History can include build titles, approver names and records from other pipelines sharing an Environment. [Review the sign-in, optional PAT and storage details](README.md#will-it-work-on-my-project).
- **Network access.** Microsoft sign-in starts at `login.microsoftonline.com`. Account discovery uses `app.vssps.visualstudio.com` and project requests use `dev.azure.com`. These are the main application endpoints, not a complete firewall allowlist.
- **Updates.** The default update check gets a signed manifest from `updates.worre.dev` without dashboard credentials or project data. Packages come from `stweworre5jbqjt.blob.core.windows.net`. The user chooses when to apply a desktop update. When the desktop version is current, the check can also download and replace a missing CLI or one with a different size or version. The updater verifies package hashes against the signed manifest.

If installation, access or storage needs approval, leave the project disconnected. The [sample video](https://worre.dev/#overview) shows the workflow in a browser.

## What would a small trial prove?

Pick a recent run with a YAML deployment job targeting an Environment. One teammate checks **Pipelines > Environments > Deployments**. The other checks the same pipeline and environment in Worre. Compare the last completed run and any pending approval separately.

If several jobs share that environment, open the individual jobs in Azure DevOps. A single cell in this version can hide a failed job. A rollback outside the pipeline can also change what's running without changing the recorded deployment.

Would you use this at your next handover? If so, [tell me how many teammates would try it and what you'd check next](mailto:info@binair.io?subject=Worre%20team%20trial), or reply in our original conversation. Please leave out project names, credentials, logs and screenshots.

If you're already using GitHub, you can also [share a release check](https://github.com/binair-io/worre-packages/issues/new?template=release-check.yml). Your username and answer will be public. Leave out company details.
