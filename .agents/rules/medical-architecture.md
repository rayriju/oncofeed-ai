---
trigger: always_on
---
# OncoFeed-AI Medical-Grade Architecture & Safety Rules

1. **Modular Separation:** Enforce strict boundaries across `src/ingestion`, `src/ai_engine`, `src/storage`, `src/api`, and `src/ui`. `src/ui` templates/routes must never directly invoke database drivers or Gemini APIs; all data flows through `src/api` and repository interfaces.
2. **100-Journal Batch Ingestion & Pre-Synthesis Gatekeeper:**
   - Iterate across all 100 journals in `src/ingestion/journal_registry.json` using primary RSS (where available) and automatic ISSN-based fallback to Crossref (`api.crossref.org`) and Europe PMC (`ebi.ac.uk/europepmc/webservices/rest`) with concurrency throttling (`asyncio.Semaphore(5)`) to avoid rate limits.
   - Apply a deterministic Pre-Synthesis Clinical Gatekeeper BEFORE calling Gemini: discard purely preclinical/in-vitro/animal papers lacking human clinical outcomes, biomarkers, or clinical practice guidelines.
3. **Medical-Grade Clinical Determinism & Enrichment:**
   - Whenever an `NCTxxxxxxxx` trial ID appears in the title or abstract, enrich the record via `https://clinicaltrials.gov/api/v2/studies/{nctId}` before synthesis.
   - All `google-genai` calls MUST use `temperature=0.0` and structured Pydantic `response_schema`.
   - Prompts must strictly forbid extrapolating dosages, Gy/fractionation, hazard ratios, PFS/OS, or toxicities not explicitly stated in the source text. Missing metrics MUST be recorded as `"Not reported in source"`.
   - Every generated brief MUST store `model_name`, `prompt_version`, `ingested_at`, `source_doi`, and entity arrays (`tumor_sites`, `biomarkers`, `drugs_or_techniques`).
4. **Security & Zero-Cost Invariants:**
   - Never hardcode API keys or Firebase secrets; read strictly from environment variables (`os.environ`).
   - Never trigger LLM generation on unauthenticated public HTTP requests.
   - Protect write endpoints (India-Relevance notes, clinician verification, ingestion trigger) with Firebase ID token verification (plus `DEV_BYPASS_AUTH=true` strictly for local offline UAT).
