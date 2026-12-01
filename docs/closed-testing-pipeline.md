# Closed-testing delivery

Pushes to `feature/project_setup` run checks, build a signed AAB, and upload only
to the closed-testing `alpha-sequential` track for `com.apps.knowyourexpenses`.
Production promotion is always manual in Play Console; promote the tested AAB
instead of rebuilding it. The uploader must not have production-release access.

## One-time account configuration

1. The Google Play Android Developer API is enabled in the app's Firebase project,
   `know-your-expenses-35923`.
2. `play-closed-testing@know-your-expenses-35923.iam.gserviceaccount.com` has no
   Google Cloud project roles. Play Console grants it read access and test release
   access for `com.apps.knowyourexpenses`. The workflow targets `alpha-sequential`.
3. In the dedicated service account's **Keys** tab, create a JSON key. Put it in the
   [GitHub environment](https://github.com/Aryan0288/know_your_transactions/settings/environments/29000836327/edit) secret
   `PLAY_SERVICE_ACCOUNT_JSON`. Never commit it, print it, or upload it as an artifact.
4. Add the signing secrets below to the same environment. Its deployment branch
   rule for `feature/project_setup` is already configured.

| Secret | Value |
| --- | --- |
| `ANDROID_KEYSTORE_BASE64` | Base64 of the existing Play upload keystore |
| `ANDROID_STORE_PASSWORD` | Keystore password |
| `ANDROID_KEY_PASSWORD` | Upload key password |
| `ANDROID_KEY_ALIAS` | Upload key alias |
| `PLAY_SERVICE_ACCOUNT_JSON` | Dedicated publishing account's JSON credential |

The local release keystore configured by `android/key.properties` was verified
against Play Console's **upload certificate** under Protected with Play → Play Store
protection → Manage Play app signing. Use that release keystore and its settings.
To copy its Base64 value without printing it, run this from the repository root in
your PowerShell terminal, then paste into `ANDROID_KEYSTORE_BASE64`:

```powershell
$signing = Get-Content -LiteralPath 'android/key.properties' -Raw | ConvertFrom-StringData
$keystore = if ([IO.Path]::IsPathRooted($signing.storeFile)) {
    $signing.storeFile
} else {
    Join-Path (Resolve-Path 'android') $signing.storeFile
}
[Convert]::ToBase64String([IO.File]::ReadAllBytes($keystore)) | Set-Clipboard
```

Copy `storePassword`, `keyPassword`, and `keyAlias` from your local signing settings
into their matching secrets. Clear the clipboard after adding the secrets.

The existing tracked `android/app/google-services.json` is Firebase app config,
not the publishing service account's private key. Keep private publishing keys
separate. Branch protection should protect the workflow and all scripts it runs:
code allowed to run in this environment can use its secrets.

## Before the first run

- Include the intended application changes in your push; a checkout builds only
  committed code. Current local UI/assets/test changes are not automatically staged.
- Ensure all bundled Manrope fonts and category assets referenced by pubspec/tests
  are committed. Verify Firebase Android config matches this app.
- Ensure the tester lists and countries are configured for `alpha-sequential`.
- Confirm no conflicting pending Play edits/releases or managed-publishing holds.
- Run `node --test tools/ci/prepare-release.test.cjs` and Flutter tests.
- Push the reviewed workflow and intended code. First upload needs real credentials;
  a local validation is not proof of a successful Play upload.

## Versions and checks

Both Android version values come from `pubspec.yaml`. For example,
`version: 1.0.13+13` builds version name `1.0.13` and version code `13`.
Increment the build number before each new upload and confirm that the number
is unused in Play Console. After a successful upload, promote that same bundle
manually when ready for production. Release jobs are serialized.

Flutter is pinned to the locally installed 3.44.0, Java to 17; actions use immutable
commit pins. The analyzer blocks errors, and reports existing warnings/info without
failing on that existing lint debt. Tests must pass. A missing signing secret fails
the run rather than generating a debug-signed Play upload.

The AAB and R8 mapping are retained as GitHub artifacts for 14 days. Signing keys,
passwords, and publisher credentials are excluded and removed after the job.
Play review, processing and managed publishing can delay tester availability even
after an API upload succeeds. The workflow summary confirms the target and version;
check Play Console before distributing the update to testers.

## Status

The publishing account, Play permissions, environment branch rule, and signing
certificate are verified. Check the individual release run and the
`alpha-sequential` track for the status of each build.
