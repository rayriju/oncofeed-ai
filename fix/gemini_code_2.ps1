# 1. Upgrade pip and install all required packages
python -m pip install --upgrade pip
pip install fastapi uvicorn google-genai pydantic feedparser httpx firebase-admin google-cloud-firestore jinja2 pytest pytest-cov bandit pip-audit

# 2. Generate requirements.txt for Docker & Cloud Run container packaging
pip freeze > requirements.txt

# 3. Create a local development environment template (.env)
@'
# OncoFeed-AI Local Configuration
STORAGE_BACKEND=sqlite
DEV_BYPASS_AUTH=true
GEMINI_API_KEY=your_free_ai_studio_api_key_here
PORT=8080
HOST=127.0.0.1
'@ | Set-Content -Path ".env" -Encoding UTF8

Write-Host "Step 3 complete: Dependencies installed and .env template created!" -ForegroundColor Green