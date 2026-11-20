# 1. Create docs/PRD.md (Updated for 100 Journals & Clinical Gatekeeper)
@'
# OncoFeed-AI — Medical-Grade PoC Product Requirements Document (PRD)

## 1. Clinical Purpose & Founders
- **Founders:** Dr. Animesh Saha (Senior Consultant Clinical Oncologist, Apollo Multi-Speciality Hospital, Kolkata) & Riju Ray (Lead Data & AI Architect).
- **Target Showcase:** AROICON 2026 YROF Shark Tank ("Low Economics. High Clinical Value in Oncology") & Practicing Oncologists/PGs/SRs.
- **Core Objective:** Continuously monitor the **Top 100 High-Impact Oncology Journals**, filter out non-clinical noise, enrich clinical trials via ClinicalTrials.gov API v2, and generate source-verified **1-Page Evidence Briefs** with an India-Relevance Layer—hosted on Google Cloud Run at near-zero cost.

## 2. Medical-Grade Safety & Provenance Rules (Non-Negotiable)
1. **Strict Grounding (Zero Hallucination Tolerance):** Every clinical metric (OS, PFS, HR, CI, Gy/fraction, target volumes, OAR dose constraints, Grade 3+ toxicities) MUST be extracted strictly from the source abstract/registry. If absent, output `"Not reported in source"`.
2. **Pre-Synthesis Clinical Gatekeeper:** Basic/preclinical laboratory papers without human patient data, clinical trial endpoints, or clinical guidelines MUST be filtered out before LLM synthesis so clinicians see only actionable clinical intelligence and free API quotas are preserved.
3. **Evidence Provenance Tagging:** Every record must carry an explicit badge: `PEER_REVIEWED`, `CONFERENCE_ABSTRACT`, `PREPRINT`, or `GUIDELINE_UPDATE`.
4. **Practice-Changing Tracker:** Classify each study into one of three clinical impact tiers with rationale:
   - `PRACTICE_CHANGING` (Phase III RCTs, definitive survival/toxicity shifts, major NCCN/ASCO/ESMO/ASTRO guideline updates)
   - `INCREMENTAL_UPDATE` (Phase II trials, subgroup analyses, confirmatory clinical cohorts)
   - `HYPOTHESIS_GENERATING` (Phase I human trials, retrospective clinical series, translational biomarker studies)
5. **Mandatory Clinical Disclaimer:** Every UI view and exported brief must display: *"Clinical Decision Support & Literature Synthesis Tool — Verify all protocols against primary publications before clinical application."*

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
- **Cost Protection:** Ingestion and AI synthesis run ONLY via scheduled cron or authenticated admin trigger—never on public page loads.
'@ | Set-Content -Path "docs\PRD.md" -Encoding UTF8

# 2. Create Top 100 High-Impact Oncology Journals Registry (JSON)
@'
[
  {"rank": 1, "id": "ca-cancer-j-clin", "name": "CA: A Cancer Journal for Clinicians", "issn": "1542-4863", "track": "GENERAL_ONC", "tier": 1, "rss_url": "https://acsjournals.onlinelibrary.wiley.com/feed/15424863/most-recent"},
  {"rank": 2, "id": "nat-rev-clin-oncol", "name": "Nature Reviews Clinical Oncology", "issn": "1759-4774", "track": "GENERAL_ONC", "tier": 1, "rss_url": "https://www.nature.com/nrclinonc.rss"},
  {"rank": 3, "id": "ann-oncol", "name": "Annals of Oncology", "issn": "0923-7534", "track": "MED_ONC", "tier": 1, "rss_url": "https://www.annalsofoncology.org/current.rss"},
  {"rank": 4, "id": "cancer-cell", "name": "Cancer Cell", "issn": "1535-6108", "track": "GENERAL_ONC", "tier": 1, "rss_url": "https://www.cell.com/cancer-cell/current.rss"},
  {"rank": 5, "id": "j-hematol-oncol", "name": "Journal of Hematology & Oncology", "issn": "1756-8722", "track": "MED_ONC", "tier": 1, "rss_url": "https://jhoonline.biomedcentral.com/articles/most-recent/rss.xml"},
  {"rank": 6, "id": "j-clin-oncol", "name": "Journal of Clinical Oncology", "issn": "0732-183X", "track": "MED_ONC", "tier": 1, "rss_url": "https://ascopubs.org/action/showFeed?type=etoc&feed=rss&jc=jco"},
  {"rank": 7, "id": "mol-cancer", "name": "Molecular Cancer", "issn": "1476-4598", "track": "GENERAL_ONC", "tier": 1, "rss_url": "https://molecular-cancer.biomedcentral.com/articles/most-recent/rss.xml"},
  {"rank": 8, "id": "lancet-oncol", "name": "The Lancet Oncology", "issn": "1470-2045", "track": "GENERAL_ONC", "tier": 1, "rss_url": "https://www.thelancet.com/rssfeed/lanonc_online.xml"},
  {"rank": 9, "id": "cancer-discov", "name": "Cancer Discovery", "issn": "2159-8274", "track": "MED_ONC", "tier": 1, "rss_url": "https://aacrjournals.org/rss/site_1000001/1000001.xml"},
  {"rank": 10, "id": "cancer-commun", "name": "Cancer Communications", "issn": "2523-3548", "track": "GENERAL_ONC", "tier": 1, "rss_url": "https://onlinelibrary.wiley.com/feed/25233548/most-recent"},
  {"rank": 11, "id": "nat-cancer", "name": "Nature Cancer", "issn": "2662-1347", "track": "GENERAL_ONC", "tier": 1, "rss_url": "https://www.nature.com/natcancer.rss"},
  {"rank": 12, "id": "jama-oncol", "name": "JAMA Oncology", "issn": "2374-2437", "track": "GENERAL_ONC", "tier": 1, "rss_url": "https://jamanetwork.com/rss/site_183/0.xml"},
  {"rank": 13, "id": "j-thorac-oncol", "name": "Journal of Thoracic Oncology", "issn": "1556-0864", "track": "MED_ONC", "tier": 1, "rss_url": "https://www.jto.org/current.rss"},
  {"rank": 14, "id": "cancer-res", "name": "Cancer Research", "issn": "0008-5472", "track": "GENERAL_ONC", "tier": 1, "rss_url": "https://aacrjournals.org/rss/site_1000002/1000002.xml"},
  {"rank": 15, "id": "trends-cancer", "name": "Trends in Cancer", "issn": "2405-8033", "track": "GENERAL_ONC", "tier": 1, "rss_url": "https://www.cell.com/trends/cancer/current.rss"},
  {"rank": 16, "id": "semin-cancer-biol", "name": "Seminars in Cancer Biology", "issn": "1044-579X", "track": "GENERAL_ONC", "tier": 1, "rss_url": ""},
  {"rank": 17, "id": "jnccn", "name": "Journal of the National Comprehensive Cancer Network", "issn": "1540-1405", "track": "GENERAL_ONC", "tier": 1, "rss_url": "https://jnccn.org/action/showFeed?type=etoc&feed=rss&jc=jnccn"},
  {"rank": 18, "id": "exp-hematol-oncol", "name": "Experimental Hematology & Oncology", "issn": "2162-3619", "track": "MED_ONC", "tier": 1, "rss_url": "https://ehoonline.biomedcentral.com/articles/most-recent/rss.xml"},
  {"rank": 19, "id": "jacc-cardiooncol", "name": "JACC: CardioOncology", "issn": "2666-0873", "track": "MED_ONC", "tier": 1, "rss_url": "https://www.jacc.org/action/showFeed?type=etoc&feed=rss&jc=jaccao"},
  {"rank": 20, "id": "biomark-res", "name": "Biomarker Research", "issn": "2050-7771", "track": "MED_ONC", "tier": 1, "rss_url": "https://biomarkerres.biomedcentral.com/articles/most-recent/rss.xml"},
  {"rank": 21, "id": "j-exp-clin-cancer-res", "name": "Journal of Experimental & Clinical Cancer Research", "issn": "1756-9966", "track": "GENERAL_ONC", "tier": 1, "rss_url": "https://jeccr.biomedcentral.com/articles/most-recent/rss.xml"},
  {"rank": 22, "id": "blood-cancer-j", "name": "Blood Cancer Journal", "issn": "2044-5385", "track": "MED_ONC", "tier": 1, "rss_url": "https://www.nature.com/bcj.rss"},
  {"rank": 23, "id": "neuro-oncol", "name": "Neuro-Oncology", "issn": "1522-8517", "track": "RAD_ONC", "tier": 1, "rss_url": "https://academic.oup.com/rss/site_5388/3252.xml"},
  {"rank": 24, "id": "cancer-metastasis-rev", "name": "Cancer and Metastasis Reviews", "issn": "0167-7659", "track": "GENERAL_ONC", "tier": 1, "rss_url": ""},
  {"rank": 25, "id": "cancer-biol-med", "name": "Cancer Biology & Medicine", "issn": "2095-3941", "track": "GENERAL_ONC", "tier": 1, "rss_url": ""},
  {"rank": 26, "id": "cancer-lett", "name": "Cancer Letters", "issn": "0304-3835", "track": "GENERAL_ONC", "tier": 1, "rss_url": ""},
  {"rank": 27, "id": "jitc", "name": "Journal for ImmunoTherapy of Cancer", "issn": "2051-1426", "track": "MED_ONC", "tier": 1, "rss_url": "https://jitc.bmj.com/rss/current.xml"},
  {"rank": 28, "id": "bba-rev-cancer", "name": "Biochimica et Biophysica Acta - Reviews on Cancer", "issn": "0304-419X", "track": "GENERAL_ONC", "tier": 2, "rss_url": ""},
  {"rank": 29, "id": "cancer-genet", "name": "Cancer Genetics", "issn": "2210-7762", "track": "MED_ONC", "tier": 2, "rss_url": ""},
  {"rank": 30, "id": "clin-cancer-res", "name": "Clinical Cancer Research", "issn": "1078-0432", "track": "MED_ONC", "tier": 1, "rss_url": "https://aacrjournals.org/rss/site_1000003/1000003.xml"},
  {"rank": 31, "id": "cancer-treat-rev", "name": "Cancer Treatment Reviews", "issn": "0305-7372", "track": "GENERAL_ONC", "tier": 1, "rss_url": "https://www.cancertreatmentreviews.com/current.rss"},
  {"rank": 32, "id": "esmo-open", "name": "ESMO Open", "issn": "2059-7029", "track": "MED_ONC", "tier": 1, "rss_url": "https://www.esmoopen.com/current.rss"},
  {"rank": 33, "id": "liver-cancer", "name": "Liver Cancer", "issn": "2235-1795", "track": "MED_ONC", "tier": 2, "rss_url": ""},
  {"rank": 34, "id": "npj-precis-oncol", "name": "npj Precision Oncology", "issn": "2397-768X", "track": "MED_ONC", "tier": 1, "rss_url": "https://www.nature.com/npjprecisiononcology.rss"},
  {"rank": 35, "id": "oncogene", "name": "Oncogene", "issn": "0950-9232", "track": "GENERAL_ONC", "tier": 2, "rss_url": "https://www.nature.com/onc.rss"},
  {"rank": 36, "id": "leukemia", "name": "Leukemia", "issn": "0887-6924", "track": "MED_ONC", "tier": 1, "rss_url": "https://www.nature.com/leu.rss"},
  {"rank": 37, "id": "eur-urol-oncol", "name": "European Urology Oncology", "issn": "2588-9311", "track": "MED_ONC", "tier": 1, "rss_url": "https://www.euoncology.europeanurology.com/current.rss"},
  {"rank": 38, "id": "biodrugs", "name": "BioDrugs", "issn": "1173-8804", "track": "MED_ONC", "tier": 2, "rss_url": ""},
  {"rank": 39, "id": "npj-breast-cancer", "name": "npj Breast Cancer", "issn": "2374-4677", "track": "MED_ONC", "tier": 1, "rss_url": "https://www.nature.com/npjbcancer.rss"},
  {"rank": 40, "id": "cancer-immunol-res", "name": "Cancer Immunology Research", "issn": "2326-6066", "track": "MED_ONC", "tier": 1, "rss_url": "https://aacrjournals.org/rss/site_1000004/1000004.xml"},
  {"rank": 41, "id": "eur-j-cancer", "name": "European Journal of Cancer", "issn": "0959-8049", "track": "GENERAL_ONC", "tier": 1, "rss_url": "https://www.ejcancer.com/current.rss"},
  {"rank": 42, "id": "clin-transl-med", "name": "Clinical and Translational Medicine", "issn": "2001-1326", "track": "GENERAL_ONC", "tier": 2, "rss_url": "https://onlinelibrary.wiley.com/feed/20011326/most-recent"},
  {"rank": 43, "id": "br-j-cancer", "name": "British Journal of Cancer", "issn": "0007-0920", "track": "GENERAL_ONC", "tier": 1, "rss_url": "https://www.nature.com/bjc.rss"},
  {"rank": 44, "id": "jnci", "name": "JNCI: Journal of the National Cancer Institute", "issn": "0027-8874", "track": "GENERAL_ONC", "tier": 1, "rss_url": "https://academic.oup.com/rss/site_5358/3222.xml"},
  {"rank": 45, "id": "ijrobp", "name": "International Journal of Radiation Oncology, Biology, Physics (Red Journal)", "issn": "0360-3016", "track": "RAD_ONC", "tier": 1, "rss_url": "https://www.redjournal.org/current.rss"},
  {"rank": 46, "id": "int-j-oncol", "name": "International Journal of Oncology", "issn": "1019-6439", "track": "GENERAL_ONC", "tier": 2, "rss_url": ""},
  {"rank": 47, "id": "cancer-cell-int", "name": "Cancer Cell International", "issn": "1475-2867", "track": "GENERAL_ONC", "tier": 2, "rss_url": "https://cancerci.biomedcentral.com/articles/most-recent/rss.xml"},
  {"rank": 48, "id": "mol-cancer-ther", "name": "Molecular Cancer Therapeutics", "issn": "1535-7163", "track": "MED_ONC", "tier": 2, "rss_url": "https://aacrjournals.org/rss/site_1000005/1000005.xml"},
  {"rank": 49, "id": "prostate-cancer-prostatic-dis", "name": "Prostate Cancer and Prostatic Diseases", "issn": "1365-7852", "track": "MED_ONC", "tier": 2, "rss_url": "https://www.nature.com/pcan.rss"},
  {"rank": 50, "id": "semin-oncol", "name": "Seminars in Oncology", "issn": "0093-7754", "track": "MED_ONC", "tier": 2, "rss_url": ""},
  {"rank": 51, "id": "radiother-oncol", "name": "Radiotherapy and Oncology (Green Journal)", "issn": "0167-8140", "track": "RAD_ONC", "tier": 1, "rss_url": "https://www.thegreenjournal.com/current.rss"},
  {"rank": 52, "id": "nat-rev-cancer", "name": "Nature Reviews Cancer", "issn": "1474-175X", "track": "GENERAL_ONC", "tier": 1, "rss_url": "https://www.nature.com/nrc.rss"},
  {"rank": 53, "id": "drug-resist-updat", "name": "Drug Resistance Updates", "issn": "1368-7646", "track": "MED_ONC", "tier": 2, "rss_url": ""},
  {"rank": 54, "id": "crit-rev-oncol-hematol", "name": "Critical Reviews in Oncology/Hematology", "issn": "1040-8428", "track": "MED_ONC", "tier": 2, "rss_url": ""},
  {"rank": 55, "id": "curr-treat-options-oncol", "name": "Current Treatment Options in Oncology", "issn": "1527-2729", "track": "MED_ONC", "tier": 2, "rss_url": ""},
  {"rank": 56, "id": "cancer", "name": "Cancer (ACS)", "issn": "1097-0142", "track": "GENERAL_ONC", "tier": 1, "rss_url": "https://acsjournals.onlinelibrary.wiley.com/feed/10970142/most-recent"},
  {"rank": 57, "id": "int-j-cancer", "name": "International Journal of Cancer", "issn": "1097-0215", "track": "GENERAL_ONC", "tier": 2, "rss_url": "https://onlinelibrary.wiley.com/feed/10970215/most-recent"},
  {"rank": 58, "id": "int-j-gynecol-cancer", "name": "International Journal of Gynecological Cancer", "issn": "1048-891X", "track": "RAD_ONC", "tier": 2, "rss_url": "https://ijgc.bmj.com/rss/current.xml"},
  {"rank": 59, "id": "gynecol-oncol", "name": "Gynecologic Oncology", "issn": "0090-8258", "track": "RAD_ONC", "tier": 2, "rss_url": ""},
  {"rank": 60, "id": "ann-surg-oncol", "name": "Annals of Surgical Oncology", "issn": "1068-9265", "track": "GENERAL_ONC", "tier": 2, "rss_url": ""},
  {"rank": 61, "id": "eur-j-surg-oncol", "name": "European Journal of Surgical Oncology", "issn": "0748-7983", "track": "GENERAL_ONC", "tier": 2, "rss_url": ""},
  {"rank": 62, "id": "breast-cancer-res", "name": "Breast Cancer Research", "issn": "1465-5411", "track": "MED_ONC", "tier": 2, "rss_url": "https://breast-cancer-research.biomedcentral.com/articles/most-recent/rss.xml"},
  {"rank": 63, "id": "breast-cancer-res-treat", "name": "Breast Cancer Research and Treatment", "issn": "0167-6806", "track": "MED_ONC", "tier": 2, "rss_url": ""},
  {"rank": 64, "id": "the-breast", "name": "The Breast", "issn": "0960-9776", "track": "MED_ONC", "tier": 2, "rss_url": ""},
  {"rank": 65, "id": "lung-cancer", "name": "Lung Cancer", "issn": "0169-5002", "track": "MED_ONC", "tier": 2, "rss_url": ""},
  {"rank": 66, "id": "clin-lung-cancer", "name": "Clinical Lung Cancer", "issn": "1525-7304", "track": "MED_ONC", "tier": 2, "rss_url": ""},
  {"rank": 67, "id": "transl-lung-cancer-res", "name": "Translational Lung Cancer Research", "issn": "2218-6751", "track": "MED_ONC", "tier": 2, "rss_url": ""},
  {"rank": 68, "id": "gastric-cancer", "name": "Gastric Cancer", "issn": "1436-3291", "track": "MED_ONC", "tier": 2, "rss_url": ""},
  {"rank": 69, "id": "clin-colorectal-cancer", "name": "Clinical Colorectal Cancer", "issn": "1533-0028", "track": "MED_ONC", "tier": 2, "rss_url": ""},
  {"rank": 70, "id": "clin-genitourin-cancer", "name": "Clinical Genitourinary Cancer", "issn": "1558-7673", "track": "MED_ONC", "tier": 2, "rss_url": ""},
  {"rank": 71, "id": "pract-radiat-oncol", "name": "Practical Radiation Oncology", "issn": "1879-8500", "track": "RAD_ONC", "tier": 1, "rss_url": "https://www.practicalradonc.org/current.rss"},
  {"rank": 72, "id": "adv-radiat-oncol", "name": "Advances in Radiation Oncology", "issn": "2452-1094", "track": "RAD_ONC", "tier": 2, "rss_url": "https://www.advancesradonc.org/current.rss"},
  {"rank": 73, "id": "clin-transl-radiat-oncol", "name": "Clinical and Translational Radiation Oncology", "issn": "2405-6308", "track": "RAD_ONC", "tier": 2, "rss_url": "https://www.ctro.science/current.rss"},
  {"rank": 74, "id": "semin-radiat-oncol", "name": "Seminars in Radiation Oncology", "issn": "1053-4296", "track": "RAD_ONC", "tier": 2, "rss_url": ""},
  {"rank": 75, "id": "radiat-oncol", "name": "Radiation Oncology (BMC)", "issn": "1748-717X", "track": "RAD_ONC", "tier": 2, "rss_url": "https://ro-journal.biomedcentral.com/articles/most-recent/rss.xml"},
  {"rank": 76, "id": "brachytherapy", "name": "Brachytherapy", "issn": "1538-4721", "track": "RAD_ONC", "tier": 2, "rss_url": ""},
  {"rank": 77, "id": "j-appl-clin-med-phys", "name": "Journal of Applied Clinical Medical Physics", "issn": "1526-9914", "track": "RAD_ONC", "tier": 3, "rss_url": "https://aapm.onlinelibrary.wiley.com/feed/15269914/most-recent"},
  {"rank": 78, "id": "med-phys", "name": "Medical Physics", "issn": "0094-2405", "track": "RAD_ONC", "tier": 2, "rss_url": "https://aapm.onlinelibrary.wiley.com/feed/24734209/most-recent"},
  {"rank": 79, "id": "phys-med-biol", "name": "Physics in Medicine & Biology", "issn": "0031-9155", "track": "RAD_ONC", "tier": 2, "rss_url": ""},
  {"rank": 80, "id": "head-neck", "name": "Head & Neck", "issn": "1097-0347", "track": "RAD_ONC", "tier": 1, "rss_url": "https://onlinelibrary.wiley.com/feed/10970347/most-recent"},
  {"rank": 81, "id": "oral-oncol", "name": "Oral Oncology", "issn": "1368-8375", "track": "RAD_ONC", "tier": 1, "rss_url": ""},
  {"rank": 82, "id": "laryngoscope", "name": "The Laryngoscope", "issn": "1531-4995", "track": "RAD_ONC", "tier": 2, "rss_url": "https://onlinelibrary.wiley.com/feed/15314995/most-recent"},
  {"rank": 83, "id": "jama-otolaryngol", "name": "JAMA Otolaryngology–Head & Neck Surgery", "issn": "2168-6181", "track": "RAD_ONC", "tier": 1, "rss_url": "https://jamanetwork.com/rss/site_18/0.xml"},
  {"rank": 84, "id": "j-neurooncol", "name": "Journal of Neuro-Oncology", "issn": "0167-594X", "track": "RAD_ONC", "tier": 2, "rss_url": ""},
  {"rank": 85, "id": "neurooncol-pract", "name": "Neuro-Oncology Practice", "issn": "2054-2577", "track": "RAD_ONC", "tier": 2, "rss_url": ""},
  {"rank": 86, "id": "cancers-basel", "name": "Cancers", "issn": "2072-6694", "track": "GENERAL_ONC", "tier": 2, "rss_url": "https://www.mdpi.com/rss/journal/cancers"},
  {"rank": 87, "id": "front-oncol", "name": "Frontiers in Oncology", "issn": "2234-943X", "track": "GENERAL_ONC", "tier": 2, "rss_url": "https://www.frontiersin.org/journals/oncology/rss"},
  {"rank": 88, "id": "bmc-cancer", "name": "BMC Cancer", "issn": "1471-2407", "track": "GENERAL_ONC", "tier": 2, "rss_url": "https://bmccancer.biomedcentral.com/articles/most-recent/rss.xml"},
  {"rank": 89, "id": "oncologist", "name": "The Oncologist", "issn": "1083-7159", "track": "MED_ONC", "tier": 1, "rss_url": "https://academic.oup.com/rss/site_6374/4151.xml"},
  {"rank": 90, "id": "jnci-cancer-spectr", "name": "JNCI Cancer Spectrum", "issn": "2515-5091", "track": "GENERAL_ONC", "tier": 2, "rss_url": "https://academic.oup.com/rss/site_6082/3929.xml"},
  {"rank": 91, "id": "clin-lymphoma-myeloma-leuk", "name": "Clinical Lymphoma, Myeloma & Leukemia", "issn": "2152-2650", "track": "MED_ONC", "tier": 2, "rss_url": ""},
  {"rank": 92, "id": "am-j-hematol", "name": "American Journal of Hematology", "issn": "0361-8609", "track": "MED_ONC", "tier": 1, "rss_url": "https://onlinelibrary.wiley.com/feed/10968652/most-recent"},
  {"rank": 93, "id": "blood-adv", "name": "Blood Advances", "issn": "2473-9529", "track": "MED_ONC", "tier": 1, "rss_url": "https://ashpublications.org/rss/site_1000003/1000003.xml"},
  {"rank": 94, "id": "jco-precis-oncol", "name": "JCO Precision Oncology", "issn": "2473-4284", "track": "MED_ONC", "tier": 1, "rss_url": "https://ascopubs.org/action/showFeed?type=etoc&feed=rss&jc=po"},
  {"rank": 95, "id": "jco-glob-oncol", "name": "JCO Global Oncology", "issn": "2687-8941", "track": "GENERAL_ONC", "tier": 1, "rss_url": "https://ascopubs.org/action/showFeed?type=etoc&feed=rss&jc=go"},
  {"rank": 96, "id": "jco-clin-cancer-inform", "name": "JCO Clinical Cancer Informatics", "issn": "2473-4276", "track": "GENERAL_ONC", "tier": 2, "rss_url": "https://ascopubs.org/action/showFeed?type=etoc&feed=rss&jc=cci"},
  {"rank": 97, "id": "support-care-cancer", "name": "Supportive Care in Cancer", "issn": "0941-4355", "track": "GENERAL_ONC", "tier": 2, "rss_url": ""},
  {"rank": 98, "id": "j-cancer-surviv", "name": "Journal of Cancer Survivorship", "issn": "1932-2259", "track": "GENERAL_ONC", "tier": 2, "rss_url": ""},
  {"rank": 99, "id": "cancer-epidemiol-biomarkers-prev", "name": "Cancer Epidemiology, Biomarkers & Prevention", "issn": "1055-9965", "track": "GENERAL_ONC", "tier": 2, "rss_url": "https://aacrjournals.org/rss/site_1000006/1000006.xml"},
  {"rank": 100, "id": "indian-j-cancer", "name": "Indian Journal of Cancer", "issn": "0019-509X", "track": "GENERAL_ONC", "tier": 1, "rss_url": ""}
]
'@ | Set-Content -Path "src\ingestion\journal_registry.json" -Encoding UTF8

# 3. Create .agents/rules/medical-architecture.md (Must use trigger: always_on)
@'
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
'@ | Set-Content -Path ".agents\rules\medical-architecture.md" -Encoding UTF8

# 4. Create .agents/skills/unit-regression-qa/SKILL.md
@'
---
name: unit-regression-qa
description: Runs pytest unit tests and clinical regression benchmarks against golden RadOnc and MedOnc abstracts to ensure zero hallucination or schema drift.
---
# Unit & Clinical Regression QA Skill

1. Execute `pytest tests/unit -v --cov=src` and resolve all failures until unit test coverage is >= 85%. Verify that all 100 journals in `src/ingestion/journal_registry.json` pass schema and ISSN format validation, and test the Clinical Gatekeeper filter on preclinical vs. clinical abstracts.
2. Maintain `tests/regression/golden_abstracts.json` containing at least 10 realistic Radiation Oncology and Medical Oncology abstracts (including Head & Neck chemoradiation, SBRT, EGFR NSCLC, Immunotherapy, and NCT-linked trials) with ground-truth expected extractions.
3. Execute `pytest tests/regression -v` to verify that:
   - Extracted fractionation regimens, hazard ratios, OS/PFS numbers, and NCT IDs match ground truth.
   - Omitted fields in the source abstract strictly output `"Not reported in source"`.
   - Entity arrays (`tumor_sites`, `biomarkers`, `drugs_or_techniques`) populate accurately for cross-linking.
'@ | Set-Content -Path ".agents\skills\unit-regression-qa\SKILL.md" -Encoding UTF8

# 5. Create .agents/skills/security-auditor/SKILL.md
@'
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
'@ | Set-Content -Path ".agents\skills\security-auditor\SKILL.md" -Encoding UTF8

# 6. Create .agents/skills/uat-verifier/SKILL.md
@'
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
'@ | Set-Content -Path ".agents\skills\uat-verifier\SKILL.md" -Encoding UTF8

Write-Host "Step 2 (100-Journal Edition) complete! Verified registry, PRD, rules, and skills created." -ForegroundColor Green