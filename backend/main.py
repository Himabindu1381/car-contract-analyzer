from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware
import logging

# Import routers - make sure these files exist
from dealer_api import router as dealer_router
from user_api import router as user_router
from chat_api import router as chat_router

# Set up logging
logging.basicConfig(level=logging.INFO)
logger = logging.getLogger(__name__)

app = FastAPI(title="Car Contract Analyzer")

# CORS configuration
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

# Include routers
app.include_router(dealer_router)
app.include_router(user_router)
app.include_router(chat_router)

@app.get("/")
async def root():
    return {
        "status": "running",
        "message": "Car Contract Analyzer API",
        "endpoints": {
            "health": "/health",
            "docs": "/docs",
            "login": "POST /api/login (add this endpoint separately)"
        }
    }

@app.get("/health")
async def health_check():
    return {"status": "healthy"}

if __name__ == "__main__":
    import uvicorn
    uvicorn.run(app, host="0.0.0.0", port=8000)