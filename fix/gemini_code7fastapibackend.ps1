# 1. Ensure api directory exists
if (!(Test-Path "src\api")) { mkdir "src\api" }

# 2. Write src/api/main.py
@'
import os
from fastapi import FastAPI, HTTPException, Depends, Header, Request, Form
from fastapi.responses import HTMLResponse, JSONResponse
from fastapi.staticfiles import StaticFiles
from fastapi.templating import Jinja2Templates
from pydantic import BaseModel
from typing import Optional, Dict, Any

from src.storage.db import repo
from src.ingestion.collector import collector

app = FastAPI(
    title="OncoFeed-AI",
    description="Medical-Grade Oncology Literature Intelligence & Evidence Workflow",
    version="1.0.0"
)

# Setup Templates & Static folders for single-container UI
os.makedirs("src/api/templates", exist_ok=True)
templates = Jinja2Templates(directory="src/api/templates")

DEV_BYPASS_AUTH = os.getenv("DEV_BYPASS_AUTH", "true").lower() == "true"

# ==========================================
# 1. Authentication Dependency
# ==========================================
async def verify_clinician_auth(authorization: Optional[str] = Header(None)) -> str:
    if DEV_BYPASS_AUTH:
        return "dr.animesh.saha@oncofeed.local"
    
    if not authorization or not authorization.startswith("Bearer "):
        raise HTTPException(status_code=401, detail="Missing or invalid authentication token.")
    
    token = authorization.split(" ")[1]
    # In production with Firebase, verify token via firebase_admin.auth
    if token != "mock-secure-token":
        raise HTTPException(status_code=403, detail="Unauthorized clinician access.")
    return "verified.clinician@hospital.local"

# ==========================================
# 2. Pydantic Models for API Requests
# ==========================================
class IndiaRelevanceUpdate(BaseModel):
    indian_regulatory_status: str
    accessibility_and_affordability_notes: str

# ==========================================
# 3. REST API Endpoints
# ==========================================
@app.get("/api/briefs", response_class=JSONResponse)
async def api_get_briefs(track: Optional[str] = None, tier: Optional[str] = None, limit: int = 30):
    briefs = repo.get_briefs(specialty_track=track, practice_tier=tier, limit=limit)
    return {"status": "success", "count": len(briefs), "data": briefs}

@app.post("/api/ingest", response_class=JSONResponse)
async def api_trigger_ingestion(max_journals: int = 5, clinician: str = Depends(verify_clinician_auth)):
    try:
        count = await collector.run_ingestion_pipeline(max_journals=max_journals)
        return {"status": "success", "message": f"Successfully ingested and synthesized {count} clinical briefs."}
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))

@app.post("/api/notes/{brief_id}", response_class=JSONResponse)
async def api_update_notes(brief_id: str, update: IndiaRelevanceUpdate, clinician: str = Depends(verify_clinician_auth)):
    notes = {
        "indian_regulatory_status": update.indian_regulatory_status,
        "accessibility_and_affordability_notes": update.accessibility_and_affordability_notes
    }
    repo.update_india_relevance(brief_id, notes, clinician)
    return {"status": "success", "message": "India-Relevance notes updated and clinician verified."}

# ==========================================
# 4. Web UI Dashboard (Jinja2 + Tailwind + HTMX)
# ==========================================
@app.get("/", response_class=HTMLResponse)
async def web_dashboard(request: Request, track: Optional[str] = None, tier: Optional[str] = None):
    briefs = repo.get_briefs(specialty_track=track, practice_tier=tier, limit=30)
    return templates.TemplateResponse("dashboard.html", {
        "request": request,
        "briefs": briefs,
        "current_track": track or "ALL",
        "current_tier": tier or "ALL"
    })

# Run via uvicorn if executed directly
if __name__ == "__main__":
    import uvicorn
    uvicorn.run("src.api.main:app", host="127.0.0.1", port=8080, reload=True)
'@ | Set-Content -Path "src\api\main.py" -Encoding UTF8

Write-Host "Step 7 complete: src/api/main.py created successfully!" -ForegroundColor Green