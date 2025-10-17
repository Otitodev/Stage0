from fastapi import FastAPI
from datetime import datetime, timezone
import requests
from mangum import Mangum

app = FastAPI()

@app.get("/")
def read_root():
    return {
        "message": "Welcome to the HNG Stage 0 API!",
        "endpoints": {
            "/me": "Get user profile with a random cat fact"
        },
        "documentation": "/docs"
    }


@app.get("/me")
def get_profile():
    try:
        # Fetch random cat fact
        response = requests.get("https://catfact.ninja/fact", timeout=5)
        response.raise_for_status()
        cat_fact = response.json().get("fact", "Cats are mysterious creatures.")
    except Exception:
        cat_fact = "Could not fetch cat fact at this time."

    data = {
        "status": "success",
        "user": {
            "email": "otitodrichukwu@gmail.com",
            "name": "Otito Ogene",
            "stack": "Python/FastAPI"
        },
        "timestamp": datetime.now(timezone.utc).isoformat(),
        "fact": cat_fact
    }

    return data


# For AWS Lambda
handler = Mangum(app)


#For local testing
if __name__ == "__main__":
    import uvicorn
    uvicorn.run(app, host="0.0.0.0", port=8000)