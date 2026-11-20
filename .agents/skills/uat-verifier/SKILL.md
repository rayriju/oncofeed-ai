---
name: uat-verifier
description: Starts the application locally and uses Antigravity browser control to validate all clinician workflows and capture UAT screenshot artifacts.
---
# Clinician End-to-End UAT Skill

1. Start the FastAPI + web UI server on `http://127.0.0.1:8080` with `STORAGE_BACKEND=sqlite` and seeded sample briefs across RadOnc and MedOnc.
2. Using the browser tool, verify every user journey:
   - Landing screen renders cleanly on both desktop and mobile viewports with the mandatory Clinical Disclaimer banner and displays the 100-journal coverage badge.
   - Filtering by `Radiation Oncology`, `Medical Oncology`, `Practice-Changing`, and Journal Tier updates the feed accurately.
   - Clicking a biomarker or drug tag (e.g., `HPV+`, `Cisplatin`, `IMRT`, `Osimertinib`) filters related cross-linked studies.
   - Opening a 1-Page Evidence Brief displays structured clinical fields, ClinicalTrials.gov NCT link, and primary DOI link.
   - Submitting an `India-Relevance Note` (e.g., drug affordability / LINAC availability) and toggling `Clinician Verified` persists after page reload.
3. Capture and attach screenshot Artifacts for every UAT scenario.
