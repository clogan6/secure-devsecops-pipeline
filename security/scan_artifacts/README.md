# Historical Security Scan Artifacts

This directory contains selected historical Trivy vulnerability scan reports generated during the manual security testing and hardening of the Secure DevSecOps Pipeline container image.

These reports are retained to document the project's security assessment and remediation process, including the initial vulnerability findings that informed subsequent investigation and remediation.

## Contents

- `trivy-os-high.json` – Initial high-severity operating system vulnerability scan.
- `trivy-os-high-1.1.json` – High-severity operating system vulnerability scan for image version 1.1.

## Important Notes

- These reports are historical artifacts, not representations of the current image's vulnerability status.
- Subsequent image updates and vulnerability assessments may have addressed findings shown in these reports.
- Current vulnerability decisions and applicability assessments are documented in `security/vulnerability-assessment.md` and `security/vex.json`.

These artifacts are preserved for transparency and to demonstrate the security testing and remediation process undertaken during project development.