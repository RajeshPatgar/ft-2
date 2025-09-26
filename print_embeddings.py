import oracledb
import numpy as np
import os

# ---------------------------
# Connect to Oracle DB
# ---------------------------
conn = oracledb.connect("Rajesh/Rajesh@localhost:1521/orcl")
cursor = conn.cursor()

# ---------------------------
# Fetch all embeddings
# ---------------------------
cursor.execute("SELECT file_name, embedding FROM plsql_code_embeddings")
rows = cursor.fetchall()

# ---------------------------
# Prepare output file path
# ---------------------------
output_file = os.path.join(os.getcwd(), "see_embeddings.txt")

with open(output_file, "w", encoding="utf-8") as f:
    for row in rows:
        file_name = row[0]
        blob_data = row[1].read() if hasattr(row[1], 'read') else row[1]
        embedding_array = np.frombuffer(blob_data, dtype=np.float32)

        # Convert first 20 dimensions to string for readability
        preview_dims = 20
        embedding_preview = ', '.join(map(lambda x: f"{x:.4f}", embedding_array[:preview_dims]))

        # Write to file
        f.write(f"File: {file_name}\n")
        f.write(f"Embedding (first {preview_dims} dims): [{embedding_preview} ...]\n")
        f.write("="*80 + "\n")

print(f"Embeddings preview saved to {output_file}")
