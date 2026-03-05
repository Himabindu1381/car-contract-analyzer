from fastapi import APIRouter, HTTPException
from pydantic import BaseModel
from db import chats, chat_sessions, users, dealers
from datetime import datetime
import uuid

router = APIRouter(prefix="/chat", tags=["Chat"])

class ChatMessage(BaseModel):
    contract_id: str
    sender: str  # "user" or "dealer"
    message: str
    sender_id: str = None

@router.post("/send")
def send_message(data: ChatMessage):
    """Send a message in a chat"""
    if data.contract_id not in chats:
        chats[data.contract_id] = []
    
    message_id = str(uuid.uuid4())
    message = {
        "message_id": message_id,
        "sender": data.sender,
        "sender_id": data.sender_id,
        "message": data.message,
        "timestamp": datetime.now().isoformat(),
        "is_read": False
    }
    
    chats[data.contract_id].append(message)
    
    # Also update in chat_sessions if exists
    for chat_id, session in chat_sessions.items():
        if session.get("contract_id") == data.contract_id:
            if "messages" not in session:
                session["messages"] = []
            session["messages"].append(message)
            session["last_message_at"] = message["timestamp"]
            break
    
    return {
        "status": "success",
        "message_id": message_id,
        "timestamp": message["timestamp"]
    }

@router.get("/{contract_id}")
def get_chat(contract_id: str):
    """Get all messages for a contract"""
    # Check in chats first
    if contract_id in chats:
        return {
            "contract_id": contract_id,
            "messages": chats.get(contract_id, [])
        }
    
    # Then check in chat_sessions
    for chat_id, session in chat_sessions.items():
        if session.get("contract_id") == contract_id:
            return {
                "contract_id": contract_id,
                "chat_id": chat_id,
                "messages": session.get("messages", [])
            }
    
    return {
        "contract_id": contract_id,
        "messages": []
    }

@router.get("/history/{user_id}")
def get_user_chat_history(user_id: str):
    """Get all chats for a user"""
    user_chats = []
    for contract_id, messages in chats.items():
        # You might want to add logic to find which contracts belong to user
        user_chats.append({
            "contract_id": contract_id,
            "messages": messages
        })
    
    return {"user_id": user_id, "chats": user_chats}