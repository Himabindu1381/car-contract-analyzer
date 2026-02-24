from fastapi import FastAPI, UploadFile, File, HTTPException, WebSocket
from fastapi.middleware.cors import CORSMiddleware
import json
import uuid
from datetime import datetime
import asyncio

app = FastAPI()

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

# Simple in-memory storage
chats_db = {}
users_db = {
    "test@test.com": {
        "id": "test_user_123",
        "username": "Test User",
        "email": "test@test.com",
        "password": "test123",
        "contract_history": []
    }
}

@app.websocket("/ws/{user_id}/{dealer_id}")
async def websocket_endpoint(websocket: WebSocket, user_id: str, dealer_id: str):
    await websocket.accept()
    
    try:
        while True:
            data = await websocket.receive_text()
            message_data = json.loads(data)
            
            # Send immediate acknowledgement
            await websocket.send_text(json.dumps({
                "type": "ack",
                "message": "Message received"
            }))
            
            # Simulate dealer response after 1 second
            await asyncio.sleep(1)
            
            dealer_response = {
                "id": str(uuid.uuid4()),
                "sender": "dealer",
                "text": f"Thanks for your message: '{message_data.get('text', '')}'. I'll review your contract.",
                "timestamp": datetime.now().isoformat(),
                "is_read": False
            }
            
            await websocket.send_text(json.dumps({
                "type": "message",
                "data": dealer_response
            }))
            
    except Exception as e:
        print(f"WebSocket error: {e}")

@app.post("/extract-sla")
async def extract_sla(file: UploadFile = File(...)):
    """Mock SLA extraction for testing"""
    return {
        "status": "success",
        "sla_data": {
            "monthly_payment": "₹25,000",
            "lease_term_duration": "36 months",
            "interest_rate_or_apr": "9.5%",
            "down_payment": "₹1,00,000",
            "mileage_allowance": "15,000 km/year"
        },
        "fairness_score": 85,
        "fairness_level": "Good",
        "red_flags": ["High interest rate compared to market average"],
        "vin": "1HGCM82633A004352",
        "vehicle_details": {
            "make": "Toyota",
            "model": "Camry",
            "year": "2023"
        },
        "dealer_info": {
            "dealer_name": "Auto Dealership",
            "dealer_email": "sales@autodealership.com",
            "dealer_phone": "+91 98765 43210",
            "dealer_address": "123 Car Street, Auto City",
            "dealer_id": "DEALER_001"
        }
    }

@app.post("/login")
async def login_user(credentials: dict):
    email = credentials.get("email", "").strip()
    password = credentials.get("password", "").strip()
    
    if email in users_db and users_db[email]["password"] == password:
        return {
            "status": "success",
            "user_id": users_db[email]["id"],
            "username": users_db[email]["username"],
            "email": email
        }
    
    return {"status": "error", "message": "Invalid credentials"}

@app.get("/")
async def root():
    return {"status": "running", "message": "Car Contract Analyzer API"}

if __name__ == "__main__":
    import uvicorn
    uvicorn.run(app, host="127.0.0.1", port=8000)