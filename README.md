# InnoTech AI Backend (fixed fork)

FastAPI backend for the LungCare AI app: `/chat` (Groq LLM + optional FAISS RAG with sources) and `/predict` (forwards the X-ray to the model server in `PREDICT_URL`).

## Settings (host secrets, never commit them)
| Name | Needed | Meaning |
|---|---|---|
| GROQ_API_KEY | yes | Groq key for /chat |
| PREDICT_URL | for /predict | public URL of the Colab/ngrok model server |
| APP_API_KEY | no | if set, requests need header `X-API-Key` |
| RATE_LIMIT_PER_MIN | no | default 30 per IP |
| FAISS_INDEX_DIR | no | folder with index.faiss + index.pkl; each document's metadata may hold `title` and `url` for sources |

Run locally: `pip install -r requirements.txt && uvicorn app:app --port 8000`. Tests: `pip install pytest && pytest -q`.
Deploy on Hugging Face Spaces (Docker): `python tools/deploy_space.py <user/space>` with `HF_TOKEN` set.

## Dependencies
`requirements.txt` is the slim set (chat and X-ray proxy only, fits serverless hosts). `requirements-rag.txt` adds FAISS and fastembed for report search; the Dockerfile uses it.
