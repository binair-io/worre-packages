# Worre packages

[Watch the demo](https://worre.dev/#overview) · [Windows installer](https://worre.dev/download/windows) · [Ubuntu and Debian CLI](https://worre.dev/docs/cli/#install-on-ubuntu-or-debian) · [Setup guide](https://worre.dev/docs/)

I built Worre because I kept opening Azure DevOps runs to answer two questions. Which build reached production? Is the build waiting for approval still the one in staging?

Worre shows the recorded deployments and pending approvals in one Windows dashboard. It will always be free for developers.

## Will it work on my project?

**GitHub Actions on Windows.** Pick one GitHub.com repository with a recorded Environment deployment. Follow the [GitHub setup guide](https://worre.dev/docs/guides/github-actions/), then compare the staging or production cell with that deployment in GitHub. Did the release and result match? [Share your result or where setup stopped](https://github.com/binair-io/worre-packages/issues/new?template=release-check.yml), or reply privately where we spoke. The Linux CLI supports Azure DevOps Services.

**Try GitHub with sample data first.** Load binair-io/worre-github-environment-samples and select the staging environment. Commit a419b98 has both a [successful staging job](https://github.com/binair-io/worre-github-environment-samples/actions/runs/52797408144/job/163425988788) and a [failed staging job](https://github.com/binair-io/worre-github-environment-samples/actions/runs/52798648514/job/163431645750). Compare the results in deployment history. Both runs already exist.

On Azure DevOps Services, open **Pipelines > Environments**. Pick an environment and open **Deployments**. Pick a recorded deployment from your pipeline. A failed first deployment works for this check too. Compare its run number and result in Worre. Worre uses records from YAML deployment jobs that target Environments. A stage name alone won’t create one.

[Is this the job that shipped the change?](deployment-check.md) Compare an AKS rollout, a Terraform plan and an approval-only job before installing anything.

**Check what the job does.** Open the run and look at the steps under `deployment:`. If that job only records an approval and a separate job ships the app, the Environment record alone can’t tell you which version is live. Check the deployment step and the running version before using that build number for a handover.

Worre Desktop runs on Windows 10 and 11 x64. For a terminal view on Ubuntu 24.04 or Debian 12 (x64), [install the Worre CLI](https://worre.dev/docs/cli/#install-on-ubuntu-or-debian) and run `worre-cli` to connect your project. Use `worre-cli --sample` for the offline demo. Classic releases and Azure DevOps Server aren’t supported. On Windows, choose **Try sample data** for an offline look without signing in.

**Do I need Windows admin rights?** The [Windows installer](https://worre.dev/download/windows) runs under your account and installs to `%LOCALAPPDATA%\Programs\Worre` by default. It doesn’t request administrator rights. On a managed laptop, check that your organisation allows the installation. If it’s blocked, you can [watch the sample release](https://worre.dev/#overview) in your browser.

**Can I connect my work account?** Check with your organisation first. Microsoft sign-in may require separate admin consent. Worre can act on your behalf in Azure DevOps, including approving runs if you have that permission. Selecting a project filters the dashboard without narrowing the account’s permissions.

**Do I need a personal access token (PAT)?** No. You can sign in with Microsoft. If your organisation allows it, **Connect with PAT** is another option. When you choose **Open my dashboard**, Worre encrypts the PAT using Windows DPAPI for your Windows account and saves it locally. **Sign out** removes that local copy. To invalidate the token itself, [revoke it in Azure DevOps](https://learn.microsoft.com/en-us/azure/devops/organizations/accounts/use-personal-access-tokens-to-authenticate?view=azure-devops#revoke-a-pat). Never send a token with feedback.

<details>
<summary>Which permissions does Worre Desktop request?</summary>

Worre requests `499b84ac-1321-427f-aa17-267ca6975798/.default`. The app has one delegated Azure DevOps permission, `user_impersonation`. That means Worre can use the Azure DevOps APIs with your account’s rights, including writes. Microsoft’s sign-in library also requests `openid` and `profile` for sign-in and `offline_access` to refresh tokens.

For a limited trial, use an approved account with read access to just the project you want to check. First make sure that account can see the run and its deployment under **Pipelines > Environments**. Compare an existing deployment in Worre. You don’t need to start or approve a run. If a check is missing, verify what the same account can see in Azure DevOps before requesting more access.

</details>

<details>
<summary>What stays on the PC after sign-out?</summary>

Worre Desktop 0.9.2579 keeps workspace settings and deployment history under `%LOCALAPPDATA%\Worre`. Sign-out leaves those files in place. The deployment cache is readable JSON. It can include project names, build titles, deployment results and approvers’ display names. An Environment shared by several pipelines can contribute records from pipelines you didn’t select for the dashboard.

Before connecting a work project, check that your team allows local storage of that information. Use your own Windows profile. If local storage isn’t allowed, use the [sample video](https://worre.dev/#overview) and leave the project disconnected. Please don’t send cache files with feedback.

</details>

## Check one release with a teammate

[Set up a view-only workspace](https://worre.dev/docs/#permissions-and-view-only-access) if you want to test with a Reader account.

[Need IT approval first?](team-review.md) Check the Windows installer signature, account permissions, local data and update behaviour before connecting a work project.

**Choose pipelines with distinct names for the trial.** If two pipelines have the same name in different folders and share an Environment, use Azure DevOps directly to check the full pipeline path and run number. Handle approvals for those pipelines in Azure DevOps. You can try Worre without approving or cancelling any runs.

**Try two services together.** Pick two pipelines that deploy to QA and production in the same project. Have one person check Azure DevOps and the other use Worre. Can you both tell which builds reached production and which are waiting for approval? If a single job deploys both services together, the deployment record covers that job. Check the release manifest for individual versions.

**Sharing a workspace?** You can each select the same pipeline and environments without exchanging a file. If you prefer to export your layout, open **Workspace**, confirm the project and use **Continue** to visit **Environments** and then **Builds**. Check your selections before choosing **Personalize > Export workspace…**. Skipping those tabs can leave environment columns out of the file or prevent export.

Review the JSON before sharing it inside your team. It includes organisation and project details, pipeline and environment names and IDs, and preferences. Your teammate still needs their own access.

[Share a workspace on Windows](https://worre.dev/docs/guides/try-with-a-teammate/). On Ubuntu 24.04 or Debian 12 x64, [install the CLI](https://worre.dev/docs/cli/#install-on-ubuntu-or-debian) and run `worre-cli` to connect your project. Pick the same pipeline and Environment as your teammate and compare the build number from your last deployment.

## How did the check go?

If I sent you Worre, you can reply where we spoke. A sentence or two is enough. Please leave out names, IDs, logs, screenshots and credentials.

If the results differ, compare the same run in both tools. The build column can show a newer run than the environment cell. If that cell says **Done**, open the deployment job for that run in Azure DevOps and check its result.

Already signed in to GitHub? [Report a planned trial, a release check or a setup problem](https://github.com/binair-io/worre-packages/issues/new?template=release-check.yml). Your answer and username will be public. For private feedback without a GitHub account, reply in your original conversation or use the email links below.

- [Tell me how it went](mailto:info@binair.io?subject=Worre%20release%20check&body=Was%20this%20a%20real%20project%2C%20a%20lab%20or%20sample%20data%3F%0D%0AWas%20it%20your%20first%20check%20with%20Worre%20or%20had%20you%20used%20it%20before%3F%0D%0AWhat%20matched%20or%20differed%3F%0D%0A). Was it a real project, a lab or sample data? Was this your first check or a repeat? What matched or differed?
- [Get help with setup](mailto:info@binair.io?subject=Worre%20setup%20help&body=Which%20step%20stopped%20you%3F%0D%0AWhat%20did%20you%20expect%20to%20see%3F%0D%0A). Where did you get stuck?
- [Try it with your team](mailto:info@binair.io?subject=Worre%20team%20evaluation&body=How%20many%20people%20would%20try%20it%3F%0D%0AWhat%20would%20you%20like%20to%20check%20next%3F%0D%0A). How many people would try it, and what would you like to check next?

These links open drafts in your email app. You decide what to send.

## Check a release in PowerShell

[Did QA and production last succeed on the same run?](compare-deployments.md) Compare two jobs and see whether a newer attempt failed. Includes an offline example for PowerShell 7.

[Which deployment do I mention at handover?](stage-history.md) Try an offline example where the API deployed but the website failed. Then compare one stage with a teammate using the Worre CLI.

## Package contents

This repository contains the [Chocolatey manifest and installation scripts](chocolatey/worre/). The application source is not included. The manifest here can lag behind the published package and the Windows installer. For the latest release, use the Windows download above.
