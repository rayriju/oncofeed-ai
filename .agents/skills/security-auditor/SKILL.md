---
name: security-auditor
description: Audits dependencies, static code security, secret hygiene, rate limiting, authentication enforcement, and LLM prompt-injection defenses.
---
# Medical-Grade Security Audit Skill

1. Run `bandit -r src/` and `pip-audit` to detect code vulnerabilities or insecure dependencies.
2. Inspect `.gitignore`, source files, and environment templates to verify zero hardcoded secrets or keys.
3. Verify FastAPI security controls:
   - Unauthenticated requests to protected write/admin endpoints return `401 Unauthorized` when `DEV_BYPASS_AUTH` is disabled.
   - Rate-limiting middleware protects `/api/ingest` and `/api/notes` against abuse and billing spikes.
   - Untrusted abstract text from RSS/APIs is wrapped in strict XML delimiters (`<clinical_source_text>...</clinical_source_text>`) to prevent prompt injection.
4. Generate a `SECURITY_AUDIT_REPORT.md` artifact documenting all checks and remediations.
