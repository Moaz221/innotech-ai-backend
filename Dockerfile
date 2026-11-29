FROM python:3.11-slim
RUN useradd -m -u 1000 user
ENV PATH="/home/user/.local/bin:$PATH" \
    FASTEMBED_CACHE_PATH=/home/user/.fastembed \
    PORT=7860
WORKDIR /home/user/app
COPY --chown=user requirements.txt requirements-rag.txt ./
USER user
RUN pip install --no-cache-dir -r requirements-rag.txt
# Download the small embedding model at build time so the first start is fast
RUN python -c "from fastembed import TextEmbedding; TextEmbedding(model_name='sentence-transformers/all-MiniLM-L6-v2')"
COPY --chown=user . .
EXPOSE 7860
CMD ["sh", "-c", "uvicorn app:app --host 0.0.0.0 --port ${PORT}"]
