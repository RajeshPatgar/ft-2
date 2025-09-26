import oracledb
import numpy as np
from sentence_transformers import SentenceTransformer

# ---------------------------
# Load embedding model
# ---------------------------
print("Loading embedding model...")
model = SentenceTransformer('all-MiniLM-L6-v2')
print("Model loaded!")

# ---------------------------
# Connect to Oracle DB
# ---------------------------
conn = oracledb.connect("Rajesh/Rajesh@localhost:1521/orcl")
cursor = conn.cursor()

# ---------------------------
# Loop to ask for query until user exits
# ---------------------------
while True:
    query = input("Enter your question about PL/SQL procedures (or type 'exit' to quit): ")
    if query.lower() == "exit":
        print("Exiting...")
        break

    # ---------------------------
    # Generate embedding for query
    # ---------------------------
    query_embedding = model.encode(query)

    # ---------------------------
    # Fetch all procedure embeddings from Oracle
    # ---------------------------
    cursor.execute("SELECT file_name, code, embedding FROM plsql_code_embeddings")
    rows = cursor.fetchall()

    procedure_names = []
    procedure_codes = []
    embeddings = []

    for row in rows:
        procedure_names.append(row[0])
        code_text = row[1].read() if hasattr(row[1], "read") else str(row[1])
        procedure_codes.append(code_text)
        blob_data = row[2].read() if hasattr(row[2], 'read') else row[2]
        embeddings.append(np.frombuffer(blob_data, dtype=np.float32))

    embeddings = np.array(embeddings)

    # ---------------------------
    # Compute cosine similarity
    # ---------------------------
    def cosine_similarity(a, b):
        return np.dot(a, b) / (np.linalg.norm(a) * np.linalg.norm(b))

    similarities = [cosine_similarity(query_embedding, emb) for emb in embeddings]

    # ---------------------------
    # Get top N most relevant procedures
    # ---------------------------
    top_n = 3
    top_indices = np.argsort(similarities)[-top_n:][::-1]

    # ---------------------------
    # Display top relevant procedures (snippet only)
    # ---------------------------
    snippet_lines = 20  # number of lines to show per procedure
    print("\nTop relevant procedures (snippet):\n")
    for idx in top_indices:
        print(f"File: {procedure_names[idx]} (Score: {similarities[idx]:.4f})")
        print("-" * 80)
        code_lines = procedure_codes[idx].splitlines()
        for line in code_lines[:snippet_lines]:
            print(line)
        if len(code_lines) > snippet_lines:
            print("... (output truncated)")
        print("\n" + "=" * 80 + "\n")
