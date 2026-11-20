# 1. Ensure storage directory exists
if (!(Test-Path "src\storage")) { mkdir "src\storage" }

# 2. Write src/storage/db.py
@'
import os
import sqlite3
import json
from datetime import datetime
from typing import List, Dict, Optional, Any
from google.cloud import firestore

STORAGE_BACKEND = os.getenv("STORAGE_BACKEND", "sqlite")
SQLITE_DB_PATH = os.getenv("SQLITE_DB_PATH", "oncofeed.db")

class StorageRepository:
    def __init__(self):
        self.backend = STORAGE_BACKEND.lower()
        if self.backend == "firestore":
            self.db = firestore.Client()
        else:
            self._init_sqlite()

    def _init_sqlite(self):
        conn = sqlite3.connect(SQLITE_DB_PATH)
        cursor = conn.cursor()
        
        # Evidence Briefs Table
        cursor.execute("""
            CREATE TABLE IF NOT EXISTS evidence_briefs (
                id TEXT PRIMARY KEY,
                doi TEXT UNIQUE,
                title TEXT,
                journal TEXT,
                publication_date TEXT,
                source_url TEXT,
                evidence_type TEXT,
                specialty_track TEXT,
                practice_tier TEXT,
                practice_rationale TEXT,
                structured_data TEXT,
                tumor_sites TEXT,
                biomarkers TEXT,
                drugs_or_techniques TEXT,
                nct_id TEXT,
                india_relevance TEXT,
                clinician_verified INTEGER DEFAULT 0,
                verified_by TEXT,
                verified_at TEXT,
                ingested_at TEXT
            )
        """)
        
        # Ingestion Audit Log Table
        cursor.execute("""
            CREATE TABLE IF NOT EXISTS audit_logs (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                timestamp TEXT,
                action TEXT,
                status TEXT,
                details TEXT
            )
        """)
        conn.commit()
        conn.close()

    def save_brief(self, brief: Dict[str, Any]) -> str:
        brief_id = brief.get("id") or f"brief_{int(datetime.utcnow().timestamp())}"
        brief["id"] = brief_id
        brief["ingested_at"] = brief.get("ingested_at") or datetime.utcnow().isoformat()

        if self.backend == "firestore":
            doc_ref = self.db.collection("evidence_briefs").document(brief_id)
            doc_ref.set(brief)
        else:
            conn = sqlite3.connect(SQLITE_DB_PATH)
            cursor = conn.cursor()
            cursor.execute("""
                INSERT OR REPLACE INTO evidence_briefs (
                    id, doi, title, journal, publication_date, source_url, evidence_type,
                    specialty_track, practice_tier, practice_rationale, structured_data,
                    tumor_sites, biomarkers, drugs_or_techniques, nct_id, india_relevance,
                    clinician_verified, verified_by, verified_at, ingested_at
                ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
            """, (
                brief_id,
                brief.get("doi"),
                brief.get("title"),
                brief.get("journal"),
                brief.get("publication_date"),
                brief.get("source_url"),
                brief.get("evidence_type"),
                brief.get("specialty_track"),
                brief.get("practice_tier"),
                brief.get("practice_rationale"),
                json.dumps(brief.get("structured_data", {})),
                json.dumps(brief.get("tumor_sites", [])),
                json.dumps(brief.get("biomarkers", [])),
                json.dumps(brief.get("drugs_or_techniques", [])),
                brief.get("nct_id"),
                json.dumps(brief.get("india_relevance", {})),
                1 if brief.get("clinician_verified") else 0,
                brief.get("verified_by"),
                brief.get("verified_at"),
                brief["ingested_at"]
            ))
            conn.commit()
            conn.close()
        return brief_id

    def get_briefs(self, specialty_track: Optional[str] = None, practice_tier: Optional[str] = None, limit: int = 50) -> List[Dict[str, Any]]:
        briefs = []
        if self.backend == "firestore":
            query = self.db.collection("evidence_briefs").order_by("ingested_at", direction=firestore.Query.DESCENDING)
            if specialty_track:
                query = query.where("specialty_track", "==", specialty_track)
            if practice_tier:
                query = query.where("practice_tier", "==", practice_tier)
            docs = query.limit(limit).stream()
            for doc in docs:
                briefs.append(doc.to_dict())
        else:
            conn = sqlite3.connect(SQLITE_DB_PATH)
            conn.row_factory = sqlite3.Row
            cursor = conn.cursor()
            
            query = "SELECT * FROM evidence_briefs WHERE 1=1"
            params = []
            if specialty_track:
                query += " AND specialty_track = ?"
                params.append(specialty_track)
            if practice_tier:
                query += " AND practice_tier = ?"
                params.append(practice_tier)
                
            query += " ORDER BY ingested_at DESC LIMIT ?"
            params.append(limit)
            
            cursor.execute(query, params)
            rows = cursor.fetchall()
            for row in rows:
                d = dict(row)
                d["structured_data"] = json.loads(d["structured_data"] or "{}")
                d["tumor_sites"] = json.loads(d["tumor_sites"] or "[]")
                d["biomarkers"] = json.loads(d["biomarkers"] or "[]")
                d["drugs_or_techniques"] = json.loads(d["drugs_or_techniques"] or "[]")
                d["india_relevance"] = json.loads(d["india_relevance"] or "{}")
                d["clinician_verified"] = bool(d["clinician_verified"])
                briefs.append(d)
            conn.close()
        return briefs

    def update_india_relevance(self, brief_id: str, india_notes: Dict[str, Any], clinician_email: str) -> bool:
        timestamp = datetime.utcnow().isoformat()
        if self.backend == "firestore":
            doc_ref = self.db.collection("evidence_briefs").document(brief_id)
            doc_ref.update({
                "india_relevance": india_notes,
                "clinician_verified": True,
                "verified_by": clinician_email,
                "verified_at": timestamp
            })
        else:
            conn = sqlite3.connect(SQLITE_DB_PATH)
            cursor = conn.cursor()
            cursor.execute("""
                UPDATE evidence_briefs SET
                    india_relevance = ?,
                    clinician_verified = 1,
                    verified_by = ?,
                    verified_at = ?
                WHERE id = ?
            """, (json.dumps(india_notes), clinician_email, timestamp, brief_id))
            conn.commit()
            conn.close()
        return True

repo = StorageRepository()
'@ | Set-Content -Path "src\storage\db.py" -Encoding UTF8

Write-Host "Step 4 complete: src/storage/db.py created successfully!" -ForegroundColor Green