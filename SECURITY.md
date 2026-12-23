# Security Policy

## Reporting a vulnerability

Please **do not** open a public issue for security problems.
Report them privately through GitHub Security Advisories:

- https://github.com/enerBydev/nixos-config/security/advisories/new

Include a description of the issue, the affected file or commit, how to
reproduce it and the expected impact. We will acknowledge the report and
coordinate a fix and disclosure.

## Scope

This repository holds a NixOS configuration.
Secrets are encrypted with sops-nix/age and private keys are never committed.
Please do not test against hosts you do not own or operate.

## Supported versions

Only the latest release on `main` receives fixes.
