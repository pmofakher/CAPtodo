# Android build and organized GitHub release implementation plan

> **For agentic workers:** Use superpowers:executing-plans to implement this plan task-by-task.

**Goal:** Build a signed installable Android APK through GitHub Actions and publish
the latest Windows, universal macOS and Android downloads in one clear GitHub release.

**Architecture:** Keep the existing shared Flutter application. Add an Android
workflow and stable release signing; continue the existing macOS workflow and
local Windows build. Publish only validated, version-matching binaries and hashes.

**Tech stack:** Flutter 3.47.9, Java 21, Kotlin/Gradle, Python, GitHub Actions/CLI.

**Spec:** User requests Android via GitHub Actions and simple categorized public
downloads. Existing Android background notifications and Google Cloud setup are
outside this build work; expose those limitations and provide setup instructions.

## Constraints and review focus

- One new commit increments 0.0.14+14 to 0.0.15+15 with bilingual dated changelog.
- Preserve existing user files and desktop data; do not commit signing/OAuth credentials.
- Stable Android application ID: com.pmofakher.captodo; stable signing key across updates.
- No debug signing fallback for Release; no desktop client secret in Android defines.
- Do not publish APK until actual signature, package, version and ABI checks pass.
- Release downloads: Windows ZIP, universal macOS ZIP, universal Android APK, checksums.
- Android is an early build without background notifications; macOS is ad-hoc signed.

## Steps

- [x] Configure the stable private key locally and in encrypted GitHub Secrets.
- [x] Add Gradle release signing, package identity and Android workflow.
- [x] Validate Flutter analysis/tests and review signing/build configuration.
- [x] Document Android install, limitations, certificate and OAuth setup.
- [ ] Commit version 0.0.15+15 and trigger both platform workflows.
- [ ] Build and package Windows; download and verify Android/macOS CI artifacts.
- [ ] Publish a release with a three-row download table and clear install instructions.
- [ ] Check public asset links and report the published release URL.

Ruling: retain the established main-branch publishing workflow under the user's
existing commit/push authorization. Native results and asset publication are
operational follow-through recorded in Actions and Releases after this commit.
