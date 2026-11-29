"""Push this folder to a Hugging Face Space (Docker). Usage: HF_TOKEN=... python deploy_space.py user/space [KEY=VALUE secrets via env GROQ_API_KEY, PREDICT_URL, APP_API_KEY]"""
import os, sys, pathlib
from huggingface_hub import HfApi
repo = sys.argv[1]
api = HfApi(token=os.environ["HF_TOKEN"])
api.create_repo(repo, repo_type="space", space_sdk="docker", exist_ok=True)
root = pathlib.Path(__file__).resolve().parent.parent
readme = "---\ntitle: InnoTech AI Backend\nsdk: docker\napp_port: 7860\npinned: false\n---\n" + (root / "README.md").read_text()
api.upload_folder(folder_path=str(root), repo_id=repo, repo_type="space",
                  ignore_patterns=[".git/*", "__pycache__/*", "README.md", "tests/*"])
api.upload_file(path_or_fileobj=readme.encode(), path_in_repo="README.md", repo_id=repo, repo_type="space")
for k in ("GROQ_API_KEY", "PREDICT_URL", "APP_API_KEY"):
    if os.environ.get(k):
        api.add_space_secret(repo, k, os.environ[k])
print("deployed:", repo)
