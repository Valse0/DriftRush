---
name: studio-release
description: Prepare and audit software releases, builds, store packages, documentation, and delivery handoffs without accidental publication.
compatibility: OpenCode with project build and release tools
metadata:
  category: studio-workflow
  version: "1.0"
---

# Studio Release

Use when a project is packaged, distributed, submitted, deployed, or handed to another person.

## Release gates
1. Confirm target platform, channel, version, package identity, and release scope.
2. Read current project release instructions and platform requirements.
3. Verify assets, licenses, icons, screenshots, metadata, privacy disclosures, and permissions.
4. Check version/build number, signing configuration, package identifier, architecture, minimum OS, and dependencies.
5. Run strongest available tests and build/export checks.
6. Inspect produced artifact and verify signature/checksum when applicable.
7. Produce release notes and a concise handover with known limitations.
8. Obtain explicit user authorization before external publication, store submission, deployment promotion, or irreversible distribution.

## Security
- Never expose or commit signing keys, passwords, tokens, API keys, or private environment files.
- Do not copy secrets into logs, screenshots, reports, or agent handoffs.
- Do not replace an existing signing identity without explicit authorization.
- Verify artifact provenance and distinguish debug/test builds from production builds.

## Verdict
Report READY, READY WITH CONDITIONS, BLOCKED, or NOT VERIFIED. Include exact artifact path/version, checks performed, outstanding risks, and next required action. Never claim a release was published unless the platform confirms it.