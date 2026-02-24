from fastapi import APIRouter
from pydantic import BaseModel
from db import chats

router = APIRouter()

class ChatMessage(BaseModel):
    contract_id: str
    sender: str  # "user" or "dealer"
    message: str

@router.post("/chat/send")
def send_message(data: ChatMessage):
    if data.contract_id not in chats:
        chats[data.contract_id] = []

    chats[data.contract_id].append({
        "sender": data.sender,
        "message": data.message
    })

    return {"status": "sent"}

@router.get("/chat/{contract_id}")
def get_chat(contract_id: str):
    return {
        "contract_id": contract_id,
        "messages": chats.get(contract_id, [])
    }
