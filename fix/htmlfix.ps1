python -c "
path = 'src/api/templates/dashboard.html'
html = '''<!DOCTYPE html>
<html lang=\"en\">
<head>
    <meta charset=\"UTF-8\">
    <meta name=\"viewport\" content=\"width=device-width, initial-scale=1.0\">
    <title>OncoFeed-AI | Oncology Literature Intelligence</title>
    <script src=\"https://cdn.tailwindcss.com\"></script>
    <script src=\"https://unpkg.com/htmx.org@1.9.10\"></script>
</head>
<body class=\"bg-slate-50 text-slate-800 font-sans antialiased min-h-screen flex flex-col\">
    <div class=\"bg-amber-50 border-b border-amber-200 px-4 py-2 text-center text-xs text-amber-800 font-medium\">
        &#9888;&#65039; <strong>Clinical Decision Support Tool:</strong> Evidence briefs are synthesized via AI from high-impact literature. Verify all protocols against primary publications before clinical application.
    </div>
    <header class=\"bg-slate-900 text-white shadow-md\">
        <div class=\"max-w-7xl mx-auto px-4 py-4 flex flex-col md:flex-row justify-between items-center\">
            <div class=\"flex items-center space-x-3\">
                <span class=\"bg-teal-500 text-slate-900 font-bold px-2.5 py-1 rounded text-sm\">AI</span>
                <div>
                    <h1 class=\"text-xl font-bold tracking-tight\">OncoFeed-AI</h1>
                    <p class=\"text-xs text-slate-400\">Radiation and Medical Oncology Evidence Workflow (AROICON 2026 PoC)</p>
                </div>
            </div>
            <div class=\"mt-3 md:mt-0 flex items-center space-x-3\">
                <span class=\"text-xs bg-slate-800 text-slate-300 px-3 py-1.5 rounded-full border border-slate-700\">
                    User: Dr. Animesh Saha (Apollo Kolkata)
                </span>
                <button onclick=\"triggerIngestion()\" class=\"bg-teal-600 hover:bg-teal-500 text-white text-xs font-semibold px-3 py-2 rounded shadow transition\">
                    &#8635; Run Ingestion Batch
                </button>
            </div>
        </div>
    </header>
    <main class=\"max-w-7xl mx-auto px-4 py-6 flex-grow w-full\">
        <div class=\"bg-white p-4 rounded-xl shadow-sm border border-slate-200 mb-6 flex flex-wrap gap-4 items-center justify-between\">
            <div class=\"flex flex-wrap gap-2 items-center\">
                <span class=\"text-xs font-bold uppercase tracking-wider text-slate-500 mr-2\">Specialty Track:</span>
                <a href=\"/\" class=\"px-3 py-1 text-xs font-semibold rounded-lg bg-slate-900 text-white\">All Tracks</a>
                <a href=\"/?track=RAD_ONC\" class=\"px-3 py-1 text-xs font-semibold rounded-lg bg-slate-100 text-slate-600 hover:bg-slate-200\">Radiation Oncology</a>
                <a href=\"/?track=MED_ONC\" class=\"px-3 py-1 text-xs font-semibold rounded-lg bg-slate-100 text-slate-600 hover:bg-slate-200\">Medical Oncology</a>
            </div>
            <div class=\"flex flex-wrap gap-2 items-center\">
                <span class=\"text-xs font-bold uppercase tracking-wider text-slate-500 mr-2\">Practice Tier:</span>
                <a href=\"/\" class=\"px-3 py-1 text-xs font-semibold rounded-lg bg-teal-600 text-white\">All Tiers</a>
                <a href=\"/?tier=PRACTICE_CHANGING\" class=\"px-3 py-1 text-xs font-semibold rounded-lg bg-slate-100 text-slate-600 hover:bg-slate-200\">Practice-Changing</a>
            </div>
        </div>

        {% if briefs and briefs|length > 0 %}
            <div class=\"grid grid-cols-1 gap-6\">
                {% for brief in briefs %}
                <div class=\"bg-white rounded-xl shadow-sm border border-slate-200 p-6 hover:shadow-md transition\">
                    <div class=\"flex justify-between items-start mb-3\">
                        <div>
                            <span class=\"inline-block px-2.5 py-0.5 rounded text-xs font-semibold {% if brief.specialty_track == 'RAD_ONC' %}bg-purple-100 text-purple-800{% else %}bg-blue-100 text-blue-800{% endif %} mr-2\">
                                {{ brief.specialty_track }}
                            </span>
                            <span class=\"inline-block px-2.5 py-0.5 rounded text-xs font-semibold bg-emerald-100 text-emerald-800\">
                                {{ brief.practice_tier }}
                            </span>
                        </div>
                        <span class=\"text-xs text-slate-400 font-medium\">Journal: {{ brief.journal }}</span>
                    </div>
                    <h3 class=\"text-lg font-bold text-slate-900 mb-2\">{{ brief.title }}</h3>
                    
                    <div class=\"grid grid-cols-1 md:grid-cols-3 gap-4 my-4 p-4 bg-slate-50 rounded-lg border border-slate-100 text-xs\">
                        <div>
                            <span class=\"font-semibold text-slate-500 block mb-1\">Tumor Sites:</span>
                            <span class=\"text-slate-800\">{{ brief.tumor_sites | join(', ') }}</span>
                        </div>
                        <div>
                            <span class=\"font-semibold text-slate-500 block mb-1\">Biomarkers &amp; Techniques:</span>
                            <span class=\"text-slate-800\">{{ brief.biomarkers | join(', ') }} | {{ brief.drugs_or_techniques | join(', ') }}</span>
                        </div>
                        <div>
                            <span class=\"font-semibold text-slate-500 block mb-1\">India Relevance:</span>
                            <span class=\"text-slate-700\">{{ brief.india_relevance.indian_regulatory_status }}</span>
                        </div>
                    </div>

                    <div class=\"mt-4 pt-3 border-t border-slate-100 flex justify-between items-center text-xs\">
                        <span class=\"text-slate-500\">Access Note: {{ brief.india_relevance.accessibility_and_affordability_notes }}</span>
                        <span class=\"text-teal-600 font-semibold\">Synthesized via Gemini-3.5-Flash-Lite</span>
                    </div>
                </div>
                {% endfor %}
            </div>
        {% else %}
            <div class=\"bg-white rounded-xl shadow-sm border border-slate-200 p-12 text-center\">
                <div class=\"text-4xl mb-3\">&#128200;</div>
                <h3 class=\"text-lg font-bold text-slate-800 mb-1\">OncoFeed-AI Engine Ready</h3>
                <p class=\"text-sm text-slate-500 mb-6\">Click below to ingest and synthesize your first batch of papers from the 100 high-impact oncology journals.</p>
                <button onclick=\"triggerIngestion()\" class=\"bg-teal-600 hover:bg-teal-500 text-white text-sm font-semibold px-5 py-2.5 rounded-lg shadow transition\">
                    &#128640; Run Ingestion Batch Now
                </button>
            </div>
        {% endif %}
    </main>
    <footer class=\"bg-white border-t border-slate-200 py-4 mt-12 text-center text-xs text-slate-400\">
        OncoFeed-AI Intelligence &bull; Built for AROICON 2026 Shark Tank &bull; Powered by Gemini and GCP
    </footer>
    <script>
        async function triggerIngestion() {
            if(!confirm(\"Trigger batch ingestion across high-impact journals?\")) return;
            const btn = event.target;
            btn.innerText = \"Ingesting and Synthesizing...\";
            btn.disabled = true;
            try {
                const res = await fetch('/api/ingest?max_journals=3', { method: 'POST' });
                const data = await res.json();
                alert(data.message || \"Ingestion complete!\");
                window.location.reload();
            } catch (err) {
                alert(\"Ingestion failed: \" + err);
                btn.innerText = \"Run Ingestion Batch Now\";
                btn.disabled = false;
            }
        }
    </script>
</body>
</html>'''
with open(path, 'w', encoding='utf-8') as f:
    f.write(html)
print('Dashboard template fixed and updated successfully!')
"