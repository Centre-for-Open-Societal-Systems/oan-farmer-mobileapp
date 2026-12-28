# CI/CD setup

| Event | What runs | Result |
| --- | --- | --- |
| Pull request to `develop`, `staging` or `main` | `ci.yml`: analyzer and tests | Pass or fail on the pull request |
| Push to `develop` | Checks, then `build-android.yml` | Signed APK for `development` |
| Push to `staging` | Same | Signed APK for `staging` |
| Tag `v1.2.3` | Same, after approval | Signed APK and AAB for `production` |

Builds are on the run's page under **Actions > Build Android > Artifacts** for 30 days.
The build number is the workflow run number, and a tag sets the version name.

## One-time setup (repository admin)

### 1. Create the environments

**Settings > Environments**: create `development`, `staging` and `production`.
In `production`, add required reviewers and limit deployments to tags matching `v*`.
Limit `development` to the `develop` branch and `staging` to the `staging` branch.

### 2. Create the signing key

This needs a JDK. Run it once, outside the repository:

```
keytool -genkeypair -v -storetype PKCS12 -keystore oan-release.jks -alias oan-farmer -keyalg RSA -keysize 4096 -validity 10000
```

Back up the file and its password in the team's password manager. Never commit it.
A PKCS12 keystore uses one password, so the store and key passwords are the same.

Use a separate key for `development` and `staging`. A phone must uninstall the app
before it can switch between builds signed with different keys.

### 3. Add the secrets to each environment

| Secret | Value |
| --- | --- |
| `ANDROID_KEYSTORE_BASE64` | The keystore file as base64 |
| `ANDROID_KEYSTORE_PASSWORD` | The keystore password |
| `ANDROID_KEY_ALIAS` | `oan-farmer` |
| `ANDROID_KEY_PASSWORD` | The same password |

To copy the base64 text in PowerShell:

```
[Convert]::ToBase64String([IO.File]::ReadAllBytes("$PWD\oan-release.jks")) | Set-Clipboard
```

### 4. Add the server addresses as environment variables

`staging` and `production` need all eight, or the build stops. In `development`
they are optional, because the app already defaults to the development servers.

`API_BASE_URL`, `IAM_BASE_URL`, `CATALOG_API_BASE_URL`, `CONSENT_API_BASE_URL`,
`GRIEVANCE_API_BASE_URL`, `GRIEVANCE_SERVICE_BASE_URL`, `MARKETPLACE_API_BASE_URL`,
`CONSENT_SERVICE_BASE_URL`

`SYNC_ENDPOINT` is optional everywhere. These values can be read from the built app,
so never put a password or private key in them.

### 5. Protect the branches

After the first pull request has run, go to **Settings > Rules** and, for `develop`,
`staging` and `main`, require a pull request and the `analyze` and `test` checks.

## Releasing

1. Merge into `develop` and try the development APK.
2. Open a pull request from `develop` to `staging` and test the staging APK.
3. Open a pull request from `staging` to `main`.
4. Tag `main`: `git tag v1.0.0 && git push origin v1.0.0`.
5. Approve the `production` run, download the AAB and upload it to Play Console.

## Upgrading Flutter

Change `FLUTTER_VERSION` in both workflow files.
