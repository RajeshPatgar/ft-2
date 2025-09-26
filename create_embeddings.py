import os
import oracledb
import numpy as np
from sentence_transformers import SentenceTransformer
import time
from oci.exceptions import ServiceError
from oci_api.api import generate_summary

# -----------------------------
# Oracle DB connection
# -----------------------------
conn = oracledb.connect("Rajesh/Rajesh@localhost:1521/orcl")
cursor = conn.cursor()

# -----------------------------
# Embedding model
# -----------------------------
print("Loading embedding model...")
model = SentenceTransformer('all-MiniLM-L6-v2')
print("Model loaded!")

# -----------------------------
# Retry-safe summary generation
# -----------------------------
def safe_generate_summary(code_text):
    max_retries = 5
    wait_time = 5  # seconds
    for attempt in range(max_retries):
        try:
            return generate_summary(code_text)
        except ServiceError as e:
            if e.status == 429:
                print(f"429 Throttled. Waiting {wait_time}s before retry... (attempt {attempt+1})")
                time.sleep(wait_time)
                wait_time *= 2  # exponential backoff
            else:
                raise e
    raise Exception("Max retries exceeded for generate_summary")

# -----------------------------
# Directory containing .prc files
# -----------------------------
prc_dir = os.path.join(os.getcwd(), "PRC")
prc_files = [f for f in os.listdir(prc_dir) if f.endswith(".prc")]

# -----------------------------
# Process each file
# -----------------------------
for file_name in prc_files:
    file_path = os.path.join(prc_dir, file_name)
    
    # Read code safely (ignore encoding errors)
    with open(file_path, 'r', encoding='utf-8', errors='ignore') as f:
        code_text = f.read()
    
    # Generate summary with retry handling
    code_summary = safe_generate_summary(code_text)
    
    # Generate embedding from summary
    embedding = model.encode(code_summary, show_progress_bar=False)
    embedding_blob = embedding.tobytes()
    
    # Insert into Oracle
    cursor.execute("""
        INSERT INTO plsql_code_embeddings (file_name, code, code_summary, embedding)
        VALUES (:1, :2, :3, :4)
    """, (file_name, code_text, code_summary, embedding_blob))
    
    print(f"Inserted: {file_name}")
    conn.commit()

print("All embeddings generated and stored successfully.")
cursor.close()
conn.close()
