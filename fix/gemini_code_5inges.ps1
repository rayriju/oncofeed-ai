# 1. Ensure ingestion directory exists (already done, but good practice)
if (!(Test-Path "src\ingestion")) { mkdir "src\ingestion" }

# 2. Write src/ingestion/collector.py
@'
import os
import json
import asyncio
import httpx
import feedparser
from datetime import datetime
from typing import List, Dict, Any
from src.ai_engine.synthesizer import synthesizer
from src.storage.db import repo

JOURNAL_REGISTRY_PATH = "src/ingestion/journal_registry.json"

class OncoFeedCollector:
    def __init__(self):
        self.journals = self._load_registry()

    def _load_registry(self) -> List[Dict[str, Any]]:
        if os.path.exists(JOURNAL_REGISTRY_PATH):
            with open(JOURNAL_REGISTRY_PATH, "r", encoding="utf-8") as f:
                return json.load(f)
        return []

    async def fetch_rss_feed(self, client: httpx.AsyncClient, rss_url: str) -> List[Dict[str, str]]:
        items = []
        if not rss_url:
            return items
        try:
            resp = await client.get(rss_url, timeout=10.0, follow_redirects=True)
            if resp.status_code == 200:
                feed = feedparser.parse(resp.text)
                for entry in feed.entries[:5]: # Top 5 recent items per journal batch run
                    title = entry.get("title", "").strip()
                    summary = entry.get("summary", entry.get("description", "")).strip()
                    link = entry.get("link", "").strip()
                    doi = self._extract_doi_from_entry(entry)
                    pub_date = entry.get("published", datetime.utcnow().isoformat())
                    
                    if title and summary:
                        items.append({
                            "title": title,
                            "abstract": summary,
                            "source_url": link,
                            "doi": doi,
                            "publication_date": pub_date
                        })
        except Exception:
            pass
        return items

    async def fetch_crossref_fallback(self, client: httpx.AsyncClient, issn: str, journal_name: str) -> List[Dict[str, str]]:
        """Fallback via Crossref API using ISSN if RSS fails or is empty."""
        items = []
        url = f"https://api.crossref.org/journals/{issn}/works?rows=3&sort=published&order=desc"
        headers = {"User-Agent": "OncoFeedAI/1.0 (mailto:admin@ojasly.co.in)"}
        try:
            resp = await client.get(url, headers=headers, timeout=10.0)
            if resp.status_code == 200:
                data = resp.json()
                works = data.get("message", {}).get("items", [])
                for work in works:
                    title_list = work.get("title", [])
                    title = title_list[0] if title_list else ""
                    abstract = work.get("abstract", title) # Fallback to title if abstract omitted
                    doi = work.get("DOI")
                    link = work.get("URL", f"https://doi.org/{doi}" if doi else "")
                    
                    # Clean XML tags out of Crossref abstracts if present
                    import re
                    clean_abstract = re.sub('<[^<]+?>', '', abstract)
                    
                    if title:
                        items.append({
                            "title": title,
                            "abstract": clean_abstract,
                            "source_url": link,
                            "doi": doi,
                            "publication_date": datetime.utcnow().isoformat()
                        })
        except Exception:
            pass
        return items

    def _extract_doi_from_entry(self, entry: Any) -> Optional[str]:
        # Check standard link fields for DOI pattern
        link = entry.get("link", "")
        doi_match = re.search(r'10\.\d{4,9}/[-._;()/:A-Z0-9]+', link, re.IGNORECASE)
        if doi_match:
            return doi_match.group(0)
        return f"generated_{abs(hash(entry.get('title', '')))}"

    async def run_ingestion_pipeline(self, max_journals: int = 10) -> int:
        """
        Runs batch ingestion across journals. Limits to max_journals per run
        to keep free-tier API calls and runtime efficient.
        """
        processed_count = 0
        semaphore = asyncio.Semaphore(3) # Concurrency limit

        async with httpx.AsyncClient() as client:
            tasks = []
            for j in self.journals[:max_journals]:
                tasks.append(self._process_journal(client, j, semaphore))
            
            results = await asyncio.gather(*tasks)
            for res in results:
                processed_count += res
                
        return processed_count

    async def _process_journal(self, client: httpx.AsyncClient, journal: Dict[str, Any], semaphore: asyncio.Semaphore) -> int:
        async with semaphore:
            name = journal["name"]
            rss = journal.get("rss_url", "")
            issn = journal.get("issn", "")
            
            articles = []
            if rss:
                articles = await self.fetch_rss_feed(client, rss)
            
            if not articles and issn:
                articles = await self.fetch_crossref_fallback(client, issn, name)
                
            saved_in_journal = 0
            for art in articles:
                # Synthesize via Gemini 2.5 Flash
                brief = await synthesizer.synthesize_article(
                    title=art["title"],
                    abstract=art["abstract"],
                    journal_name=name
                )
                
                if brief:
                    # Attach metadata
                    brief["doi"] = art["doi"]
                    brief["source_url"] = art["source_url"]
                    brief["publication_date"] = art["publication_date"]
                    
                    # Save to storage (SQLite or Firestore)
                    repo.save_brief(brief)
                    saved_in_journal += 1
                    
            return saved_in_journal

collector = OncoFeedCollector()
'@ | Set-Content -Path "src\ingestion\collector.py" -Encoding UTF8

Write-Host "Step 6 complete: src/ingestion/collector.py created successfully!" -ForegroundColor Green