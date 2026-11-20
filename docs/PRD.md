# OncoFeed-AI â€” Medical-Grade PoC Product Requirements Document (PRD)

## 1. Clinical Purpose & Founders
- **Founders:** Dr. Animesh Saha (Senior Consultant Clinical Oncologist, Apollo Multi-Speciality Hospital, Kolkata) & Riju Ray (Lead Data & AI Architect).
- **Target Showcase:** AROICON 2026 YROF Shark Tank ("Low Economics. High Clinical Value in Oncology") & Practicing Oncologists/PGs/SRs.
- **Core Objective:** Continuously monitor the **Top 100 High-Impact Oncology Journals**, filter out non-clinical noise, enrich clinical trials via ClinicalTrials.gov API v2, and generate source-verified **1-Page Evidence Briefs** with an India-Relevance Layerâ€”hosted on Google Cloud Run at near-zero cost.

## 2. Medical-Grade Safety & Provenance Rules (Non-Negotiable)
1. **Strict Grounding (Zero Hallucination Tolerance):** Every clinical metric (OS, PFS, HR, CI, Gy/fraction, target volumes, OAR dose constraints, Grade 3+ toxicities) MUST be extracted strictly from the source abstract/registry. If absent, output `"Not reported in source"`.
2. **Pre-Synthesis Clinical Gatekeeper:** Basic/preclinical laboratory papers without human patient data, clinical trial endpoints, or clinical guidelines MUST be filtered out before LLM synthesis so clinicians see only actionable clinical intelligence and free API quotas are preserved.
3. **Evidence Provenance Tagging:** Every record must carry an explicit badge: `PEER_REVIEWED`, `CONFERENCE_ABSTRACT`, `PREPRINT`, or `GUIDELINE_UPDATE`.
4. **Practice-Changing Tracker:** Classify each study into one of three clinical impact tiers with rationale:
   - `PRACTICE_CHANGING` (Phase III RCTs, definitive survival/toxicity shifts, major NCCN/ASCO/ESMO/ASTRO guideline updates)
   - `INCREMENTAL_UPDATE` (Phase II trials, subgroup analyses, confirmatory clinical cohorts)
   - `HYPOTHESIS_GENERATING` (Phase I human trials, retrospective clinical series, translational biomarker studies)
5. **Mandatory Clinical Disclaimer:** Every UI view and exported brief must display: *"Clinical Decision Support & Literature Synthesis Tool â€” Verify all protocols against primary publications before clinical application."*

## 3. 100-Journal Ingestion, Enrichment & Entity Linking
- **100-Journal Seed Catalog (`src/ingestion/journal_registry.json`):** Covers the top 100 global oncology journals across Radiation Oncology (`RAD_ONC`), Medical Oncology (`MED_ONC`), and General/Translational Oncology (`GENERAL_ONC`), indexed by verified ISSN + RSS feeds, deduplicated by DOI.
- **ClinicalTrials.gov API v2 Enrichment:** Whenever an `NCTxxxxxxxx` ID is detected in a title or abstract, query `https://clinicaltrials.gov/api/v2/studies/{nctId}` to cross-verify official trial phase, sponsor, enrollment, and primary endpoint definitions.
- **Entity Arrays for Cross-Linking:** Extract `tumor_sites[]`, `biomarkers[]` (e.g., HPV, EGFR, PD-L1, HER2, MSI-H), `drugs_or_techniques[]` (e.g., IMRT, SBRT, Cisplatin, Osimertinib, Pembrolizumab), and `nct_id` so clinicians can click any tag to view all connected RadOnc & MedOnc trials.

## 4. Structured 1-Page Evidence Brief Schemas
- **Targeted RadOnc Fields:** `tumor_site`, `patient_cohort`, `fractionation_regimen`, `target_volumes`, `radiation_technique`, `oar_toxicities`, `overall_survival`, `limitations`.
- **Targeted MedOnc Fields:** `tumor_site`, `molecular_markers`, `targeted_or_immunotherapy_agent`, `comparator_arm`, `pfs_result`, `os_result`, `grade3_plus_toxicities`, `limitations`.
- **India-Relevance Layer:** `indian_regulatory_status`, `accessibility_and_affordability_notes` (editable by authenticated clinicians), `clinician_verified` (bool), `verified_by`, `verified_at`.

## 5. Zero/Low-Cost Google Cloud Architecture
- **Backend & Web UI (Single Container):** FastAPI + Jinja2 + HTMX + Tailwind CSS (mobile-responsive clinical reading cards; runs on port 8080).
- **Storage Abstraction (`STORAGE_BACKEND`):** SQLite (`sqlite`) for local zero-cost dev/testing; Google Cloud Firestore Native Mode (`firestore`) for Cloud Run production.
- **Authentication:** Firebase Authentication (Email/Password) gating all UI views and write APIs.
- **AI Synthesis:** `google-genai` SDK using `gemini-2.5-flash` at `temperature=0.0` with strict Pydantic `response_schema`.
- **Cost Protection:** Ingestion and AI synthesis run ONLY via scheduled cron or authenticated admin triggerâ€”never on public page loads.
