from fastapi import APIRouter
from pydantic import BaseModel
import uuid

router = APIRouter(prefix="/dealer", tags=["Dealer Chat"])

# In-memory store (for assignment/demo)
dealer_chats = {}

class StartChatRequest(BaseModel):
    contract_id: str

@router.post("/start-chat")
def start_chat(req: StartChatRequest):
    chat_id = str(uuid.uuid4())
    dealer_chats[chat_id] = {
        "messages": [
            {"from": "system", "text": "You are now connected to dealer support."}
        ]
    }
    return {
        "chat_id": chat_id,
        "message": "Chat started with dealer"
    }

class SendMessageRequest(BaseModel):
    chat_id: str
    message: str

@router.post("/send")
def send_message(req: SendMessageRequest):
    if req.chat_id not in dealer_chats:
        return {"error": "Chat not found"}

    dealer_chats[req.chat_id]["messages"].append({
        "from": "user",
        "text": req.message
    })

    # Simulated dealer reply
    dealer_chats[req.chat_id]["messages"].append({
        "from": "dealer",
        "text": "Thanks for reaching out. We will review your contract terms."
    })

    return dealer_chats[req.chat_id]
