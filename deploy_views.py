import os
import glob
from google.cloud import bigquery

os.environ["GOOGLE_APPLICATION_CREDENTIALS"] = "gcp-key.json"

def deploy_sql_views():
    # Initialize the BigQuery Client
    client = bigquery.Client()
    
    # Path to your SQL folder
    sql_folder = "./Queries/*.sql"
    sql_files = glob.glob(sql_folder)
    
    if not sql_files:
        print("❌ No SQL files found in ./sql_queries/")
        return

    print(f"🚀 Found {len(sql_files)} SQL files. Starting deployment to BigQuery...")
    
    for file_path in sql_files:
        view_name = os.path.basename(file_path).replace(".sql", "")
        print(f"⏳ Deploying view: {view_name}...")
        
        # Read the local SQL code
        with open(file_path, "r") as file:
            query_text = file.read()
            
        try:
            # Run the CREATE OR REPLACE VIEW query in BigQuery
            query_job = client.query(query_text)
            query_job.result()  
            print(f"✅ Successfully updated view: {view_name}")
        except Exception as e:
            print(f"❌ Failed to deploy {view_name}. Error: {e}")

if __name__ == "__main__":
    deploy_sql_views()