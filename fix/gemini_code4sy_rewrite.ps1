python -c "
code = '''import os
import json
import re
from typing import Optional, Dict, Any, List
from pydantic import BaseModel, Field
from google import genai
from google.genai import types

_env_path = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..', '.env'))
if os.path.exists(_env_path):
    with open(_env_path, 'r', encoding='utf-8') as _f:
        for _line in _f:
            _line = _line.strip()
            if _line and not _line.startswith('#') and '=' in _line:
                _k, _v = _line.split('=', 1)
                os.environ.setdefault(_k.strip(), _v.strip())

class RadOncExtraction(BaseModel):
    tumor_site: str = Field(description=\"Primary tumor site\")
    patient_cohort: str = Field(description=\"Patient staging and cohort details\")
    fractionation_regimen: str = Field(description=\"Dose and fractionation details\")
    radiation_technique: str = Field(description=\"IMRT, VMAT, SBRT, Protons, etc.\")
    oar_toxicities: str = Field(description=\"Organ at risk toxicities\")
    overall_survival: str = Field(description=\"OS and PFS outcomes\")

class MedOncExtraction(BaseModel):
    tumor_site: str = Field(description=\"Primary tumor site\")
    molecular_markers: str = Field(description=\"Biomarkers or mutations\")
    targeted_or_immunotherapy_agent: str = Field(description=\"Drugs utilized\")
    pfs_result: str = Field(description=\"Progression Free Survival\")
    os_result: str = Field(description=\"Overall Survival\")
    grade3_plus_toxicities: str = Field(description=\"Severe adverse events\")

class StructuredClinicalData(BaseModel):
    rad_onc: Optional[RadOncExtraction] = None
    med_onc: Optional[MedOncExtraction] = None

class OncoFeedSynthesizer:
    def __init__(self, model_name: str = \"gemini-2.5-flash\"):
        self.model_name = model_name
        self.client = genai.Client()

    async def synthesize_article(self, title: str, abstract: str, journal_name: str) -> Optional[Dict[str, Any]]:
        prompt = f\"\"\"
You are an expert Oncology Evidence Synthesis AI. Analyze the following article and extract key clinical trial metrics.
Journal: {journal_name}
Title: {title}
Abstract: {abstract}

Provide a JSON response with the following keys:
- specialty_track: either \"RAD_ONC\" or \"MED_ONC\"
- practice_tier: either \"PRACTICE_CHANGING\" or \"STANDARD_UPDATE\"
- tumor_sites: list of strings
- biomarkers: list of strings
- drugs_or_techniques: list of strings
- structured_data: object containing rad_onc or med_onc details
- india_relevance: {{ \"indian_regulatory_status\": \"CDSCO status / approval summary\", \"accessibility_and_affordability_notes\": \"Cost / access constraints in India\" }}
\"\"\"
        try:
            response = self.client.models.generate_content(
                model=self.model_name,
                contents=prompt,
                config=types.GenerateContentConfig(
                    response_mime_type=\"application/json\",
                    temperature=0.1
                )
            )
            data = json.loads(response.text)
            data[\"title\"] = title
            data[\"journal\"] = journal_name
            data[\"id\"] = f\"brief_{abs(hash(title))}\"
            data[\"clinician_verified\"] = False
            data[\"verified_by\"] = \"\"
            return data
        except Exception as e:
            print(f\"Error during AI synthesis for '{title}': {e}\")
            return None

synthesizer = OncoFeedSynthesizer()
'''
with open('src/ai_engine/synthesizer.py', 'w', encoding='utf-8') as f:
    f.write(code)
print('Synthesizer created cleanly via Python!')
"