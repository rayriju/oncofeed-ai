# 1. Ensure ai_engine directory exists
if (!(Test-Path "src\ai_engine")) { mkdir "src\ai_engine" }

# 2. Write src/ai_engine/synthesizer.py
@'
import os
import re
import httpx
from typing import Optional, Dict, Any, List
from pydantic import BaseModel, Field
from google import genai
from google.genai import types

# Initialize Google GenAI client (picks up GEMINI_API_KEY from environment/.env)
client = genai.Client()

# ==========================================
# 1. Pydantic Clinical Extraction Schemas
# ==========================================

class RadOncBrief(BaseModel):
    tumor_site: str = Field(description="Specific anatomical tumor site, e.g., Head and Neck Squamous Cell Carcinoma")
    patient_cohort: str = Field(description="Brief summary of patient population, stage, and sample size")
    fractionation_regimen: str = Field(description="Radiation dose and fractionation, e.g., 70 Gy in 35 fractions over 7 weeks")
    target_volumes: str = Field(description="Target volume definitions or CTV/PTV details if reported")
    radiation_technique: str = Field(description="Technique used, e.g., IMRT, VMAT, SBRT, Protons")
    oar_toxicities: str = Field(description="Organ at risk toxicities and Grade 3+ adverse events")
    overall_survival: str = Field(description="OS or progression/local control endpoints with exact metrics")
    limitations: str = Field(description="Key study caveats, biases, or trial limitations")

class MedOncBrief(BaseModel):
    tumor_site: str = Field(description="Specific tumor type and disease setting")
    molecular_markers: str = Field(description="Biomarkers tested or required, e.g., EGFR mutation, PD-L1 TPS >= 50%, MSI-H")
    targeted_or_immunotherapy_agent: str = Field(description="Specific drugs, monoclonal antibodies, ADCs, or immunotherapies evaluated")
    comparator_arm: str = Field(description="Control or comparator treatment arm")
    pfs_result: str = Field(description="Progression-Free Survival results (HR, CI, median PFS)")
    os_result: str = Field(description="Overall Survival results (HR, CI, median OS)")
    grade3_plus_toxicities: str = Field(description="Key Grade 3 or higher treatment-related adverse events")
    limitations: str = Field(description="Key study caveats or trial limitations")

class ClinicalEvidenceExtraction(BaseModel):
    is_human_clinical_study: bool = Field(description="True if the study evaluates human patients in clinical trials, clinical cohorts, or guidelines. False if purely in-vitro, animal model, or basic cell line research.")
    evidence_type: str = Field(description="Must be one of: PEER_REVIEWED, CONFERENCE_ABSTRACT, PREPRINT, GUIDELINE_UPDATE")
    specialty_track: str = Field(description="Primary clinical focus: RAD_ONC, MED_ONC, or COMBINED")
    practice_tier: str = Field(description="Must be one of: PRACTICE_CHANGING, INCREMENTAL_UPDATE, HYPOTHESIS_GENERATING")
    practice_rationale: str = Field(description="Clinical justification for the practice tier classification")
    tumor_sites: List[str] = Field(description="List of tumor sites addressed")
    biomarkers: List[str] = Field(description="List of biomarkers or molecular targets evaluated")
    drugs_or_techniques: List[str] = Field(description="List of specific radiation techniques or drug agents evaluated")
    nct_id: Optional[str] = Field(description="ClinicalTrials.gov NCT identifier if mentioned (e.g., NCT01234567), otherwise null")
    rad_onc_data: Optional[RadOncBrief] = Field(description="Populated if specialty_track includes RAD_ONC, otherwise null")
    med_onc_data: Optional[MedOncBrief] = Field(description="Populated if specialty_track includes MED_ONC, otherwise null")

# ==========================================
# 2. ClinicalTrials.gov API v2 Enrichment
# ==========================================

async def fetch_clinical_trial_metadata(nct_id: str) -> Dict[str, Any]:
    """Enriches the brief with official trial registry data from ClinicalTrials.gov v2 API."""
    if not nct_id:
        return {}
    url = f"https://clinicaltrials.gov/api/v2/studies/{nct_id}"
    try:
        async with httpx.AsyncClient(timeout=5.0) as client_http:
            resp = await client_http.get(url)
            if resp.status_code == 200:
                data = resp.json()
                protocol = data.get("protocolSection", {})
                status_mod = protocol.get("statusModule", {})
                design_mod = protocol.get("designModule", {})
                sponsor_mod = protocol.get("sponsorCollaboratorsModule", {})
                
                return {
                    "official_title": protocol.get("identificationModule", {}).get("officialTitle"),
                    "overall_status": status_mod.get("overallStatus"),
                    "phase": design_mod.get("phases", []),
                    "study_type": design_mod.get("studyType"),
                    "lead_sponsor": sponsor_mod.get("leadSponsor", {}).get("name"),
                    "enrollment": design_mod.get("enrollmentInfo", {}).get("count")
                }
    except Exception:
        pass
    return {}

# ==========================================
# 3. Core AI Synthesizer Class
# ==========================================

class OncoFeedSynthesizer:
    def __init__(self, model_name: str = "gemini-2.5-flash"):
        self.model_name = model_name

    async def synthesize_article(self, title: str, abstract: str, journal_name: str) -> Optional[Dict[str, Any]]:
        """
        Ingests title & abstract, applies Pre-Synthesis Clinical Gatekeeper,
        queries ClinicalTrials.gov if NCT ID is found, and generates a structured Evidence Brief.
      
        Enforces temperature=0.0 and strict Pydantic grounding.
        """
        prompt = f"""
You are an expert clinical oncology evidence synthesizer working for OncoFeed-AI.
Analyze the following journal article metadata and abstract with absolute precision.

Journal: {journal_name}
Title: {title}
Abstract: {abstract}

STRICT MEDICAL-GRADE RULES:
1. Grounding: Every extracted metric (fractionation, OS, PFS, HR, CI, toxicities) MUST exist verbatim in the source text. If a metric is absent, output "Not reported in source". Do not extrapolate or guess.
2. Clinical Gatekeeper: If this paper is purely an in-vitro cell line study, animal model, or basic lab research with zero human patient clinical data or clinical guidelines, set `is_human_clinical_study` to false.
3. Practice-Changing Tier:
   - PRACTICE_CHANGING: Phase III RCTs, definitive survival/toxicity shifts, major guideline updates.
   - INCREMENTAL_UPDATE: Phase II trials, subgroup analyses, confirmatory clinical cohorts.
   - HYPOTHESIS_GENERATING: Phase I trials, retrospective case series, translational biomarker studies.
4. Extract all relevant metadata into the required Pydantic structure.
"""

        try:
            response = client.models.generate_content(
                model=self.model_name,
                contents=prompt,
                config=types.GenerateContentConfig(
                    temperature=0.0,
                    response_mime_type="application/json",
                    response_schema=ClinicalEvidenceExtraction,
                ),
            )
            
            # Parse structured output from Gemini
            import json
            extraction_dict = json.loads(response.text)

            # Gatekeeper check
            if not extraction_dict.get("is_human_clinical_study", True):
                return None  # Filtered out preclinical noise

            # Optional ClinicalTrials.gov v2 enrichment
            nct_id = extraction_dict.get("nct_id")
            trial_enrichment = {}
            if nct_id:
                trial_match = re.search(r'NCT\d{8}', nct_id, re.IGNORECASE)
                if trial_match:
                    clean_nct = trial_match.group(0).upper()
                    extraction_dict["nct_id"] = clean_nct
                    trial_enrichment = await fetch_clinical_trial_metadata(clean_nct)

            # Package final brief structure
            brief_record = {
                "title": title,
                "journal": journal_name,
                "evidence_type": extraction_dict.get("evidence_type", "PEER_REVIEWED"),
                "specialty_track": extraction_dict.get("specialty_track", "GENERAL_ONC"),
                "practice_tier": extraction_dict.get("practice_tier", "INCREMENTAL_UPDATE"),
                "practice_rationale": extraction_dict.get("practice_rationale", ""),
                "structured_data": {
                    "rad_onc": extraction_dict.get("rad_onc_data"),
                    "med_onc": extraction_dict.get("med_onc_data"),
                    "trial_registry": trial_enrichment
                },
                "tumor_sites": extraction_dict.get("tumor_sites", []),
                "biomarkers": extraction_dict.get("biomarkers", []),
                "drugs_or_techniques": extraction_dict.get("drugs_or_techniques", []),
                "nct_id": extraction_dict.get("nct_id"),
                "india_relevance": {
                    "indian_regulatory_status": "Pending clinician review",
                    "accessibility_and_affordability_notes": "No notes added yet."
                },
                "clinician_verified": False
            }

            return brief_record

        except Exception as e:
            print(f"Error during AI synthesis for '{title}': {str(e)}")
            return None

synthesizer = OncoFeedSynthesizer()
'@ | Set-Content -Path "src\ai_engine\synthesizer.py" -Encoding UTF8

Write-Host "Step 5 complete: src/ai_engine/synthesizer.py created successfully!" -ForegroundColor Green