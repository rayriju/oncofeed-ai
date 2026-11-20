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
