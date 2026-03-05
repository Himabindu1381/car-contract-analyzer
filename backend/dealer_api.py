from fastapi import APIRouter, HTTPException
from pydantic import BaseModel
import uuid
from datetime import datetime
from db import dealers, chat_sessions, notifications, users, contracts

router = APIRouter(prefix="/dealer", tags=["Dealer"])

class DealerLoginRequest(BaseModel):
    email: str
    password: str

@router.post("/login")
async def dealer_login(request: DealerLoginRequest):
    """Dealer login"""
    for dealer_id, dealer in dealers.items():
        if dealer["email"] == request.email and dealer["password_hash"] == request.password:
            dealer["is_online"] = True
            return {
                "status": "success",
                "dealer_id": dealer_id,
                "name": dealer["name"],
                "dealership": dealer["dealership_name"],
                "email": dealer["email"]
            }
    raise HTTPException(status_code=401, detail="Invalid credentials")

@router.get("/dashboard/{dealer_id}")
async def get_dealer_dashboard(dealer_id: str):
    """Get dealer dashboard with notifications and active chats"""
    if dealer_id not in dealers:
        raise HTTPException(status_code=404, detail="Dealer not found")
    
    dealer = dealers[dealer_id]
    
    # Get pending notifications
    pending = []
    for notif_id, notif in notifications.items():
        if notif.get("dealer_id") == dealer_id and not notif.get("is_read", False):
            user = users.get(notif.get("user_id", ""), {})
            contract = contracts.get(notif.get("contract_id", ""), {})
            
            pending.append({
                "notification_id": notif_id,
                "user_name": user.get("name", "Unknown"),
                "contract_id": notif.get("contract_id"),
                "vehicle": f"{contract.get('vehicle_make', '')} {contract.get('vehicle_model', '')}",
                "message": notif.get("message", ""),
                "time": notif.get("created_at", "")
            })
    
    # Get active chats
    active_chats = []
    for chat_id, session in chat_sessions.items():
        if session.get("dealer_id") == dealer_id and session.get("status") == "active":
            user = users.get(session.get("user_id", ""), {})
            contract = contracts.get(session.get("contract_id", ""), {})
            
            # Get unread count
            unread = 0
            for msg in session.get("messages", []):
                if msg.get("sender") == "user" and not msg.get("is_read", False):
                    unread += 1
            
            active_chats.append({
                "chat_id": chat_id,
                "user_name": user.get("name", "Unknown"),
                "vehicle": f"{contract.get('vehicle_make', '')} {contract.get('vehicle_model', '')}",
                "last_message": session.get("messages", [{}])[-1].get("message", "") if session.get("messages") else "",
                "last_message_time": session.get("last_message_at", ""),
                "unread_count": unread
            })
    
    return {
        "dealer_id": dealer_id,
        "dealer_name": dealer["name"],
        "dealership": dealer["dealership_name"],
        "is_online": dealer["is_online"],
        "pending_requests": pending,
        "active_chats": active_chats,
        "total_unread": sum(chat["unread_count"] for chat in active_chats)
    }

@router.post("/accept-chat")
async def accept_chat(notification_id: str, dealer_id: str):
    """Dealer accepts a chat request"""
    if notification_id not in notifications:
        raise HTTPException(status_code=404, detail="Notification not found")
    
    notif = notifications[notification_id]
    
    # Create chat session
    chat_id = f"chat_{str(uuid.uuid4())[:8]}"
    chat_sessions[chat_id] = {
        "chat_id": chat_id,
        "contract_id": notif["contract_id"],
        "user_id": notif["user_id"],
        "dealer_id": dealer_id,
        "status": "active",
        "started_at": datetime.now().isoformat(),
        "last_message_at": datetime.now().isoformat(),
        "messages": [
            {
                "id": str(uuid.uuid4()),
                "sender": "system",
                "message": "Chat started. Dealer has accepted your request.",
                "timestamp": datetime.now().isoformat(),
                "is_read": True
            }
        ]
    }
    
    # Mark notification as read
    notif["is_read"] = True
    
    return {
        "status": "success",
        "chat_id": chat_id,
        "message": "Chat request accepted"
    }