# Two Streamlit Apps (8501 and 8502) + Nginx (reverse proxy)

This project contains two separate Streamlit apps designed to run on ports **8501** and **8502**, and be proxied by **Nginx** as `/app1/` and `/app2/`.

## Quick local run
```bash
python -m venv .venv
. .venv/bin/activate  # Windows: .\.venv\Scripts\activate
pip install -r requirements.txt

# Terminal 1
streamlit run app1.py --server.port 8501 --server.baseUrlPath /app1

# Terminal 2
streamlit run app2.py --server.port 8502 --server.baseUrlPath /app2
```

## Deploy on Ubuntu (GCP VM)
1. SSH to your VM.
2. Install Git and clone this repo into `~/streamlit-2apps`.
3. Run the deploy script:
   ```bash
   chmod +x deploy.sh
   ./deploy.sh
   ```
4. Open your browser to `http://YOUR_EXTERNAL_IP/app1/` and `/app2/`.

See the main ChatGPT message for complete, step-by-step instructions.