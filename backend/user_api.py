from fastapi import APIRouter, HTTPException, WebSocket, WebSocketDisconnect
from pydantic import BaseModel
from typing import Dict, List
import uuid
import json
import asyncio
from datetime import datetime
from db import users, contracts, chat_sessions, notifications, dealers

router = APIRouter(prefix="/user", tags=["User"])

# WebSocket connection manager for users
class UserConnectionManager:
    def __init__(self):
        self.active_connections: Dict[str, List[WebSocket]] = {}
        self.user_status: Dict[str, bool] = {}

    async def connect(self, websocket: WebSocket, user_id: str):
        await websocket.accept()
        if user_id not in self.active_connections:
            self.active_connections[user_id] = []
        self.active_connections[user_id].append(websocket)
        self.user_status[user_id] = True
        print(f"User {user_id} connected")

    def disconnect(self, websocket: WebSocket, user_id: str):
        if user_id in self.active_connections:
            self.active_connections[user_id].remove(websocket)
            if not self.active_connections[user_id]:
                del self.active_connections[user_id]
                self.user_status[user_id] = False
        print(f"User {user_id} disconnected")

    async def send_personal_message(self, message: dict, user_id: str):
        if user_id in self.active_connections:
            for connection in self.active_connections[user_id]:
                try:
                    await connection.send_json(message)
                except:
                    pass

user_manager = UserConnectionManager()

# Request/Response Models
class UserLoginRequest(BaseModel):
    email: str
    password: str

class UserRegisterRequest(BaseModel):
    name: str
    email: str
    phone: str
    password: str

class ChatStartRequest(BaseModel):
    contract_id: str
    user_id: str

class SendMessageRequest(BaseModel):
    chat_id: str
    user_id: str
    message: str

# ============================================
# Authentication Endpoints
# ============================================

@router.post("/register")
async def user_register(request: UserRegisterRequest):
    """Register a new user"""
    # Check if email already exists
    for user_id, user in users.items():
        if user["email"] == request.email:
            raise HTTPException(status_code=400, detail="Email already registered")
    
    # Create new user
    user_id = f"user_{str(uuid.uuid4())[:8]}"
    users[user_id] = {
        "user_id": user_id,
        "name": request.name,
        "email": request.email,
        "phone": request.phone,
        "password_hash": request.password,  # In production, hash this!
        "created_at": datetime.now().isoformat(),
        "contract_history": []
    }
    
    return {
        "status": "success",
        "user_id": user_id,
        "name": request.name,
        "email": request.email,
        "message": "Registration successful"
    }

@router.post("/login")
async def user_login(request: UserLoginRequest):
    """Login for existing users"""
    for user_id, user in users.items():
        if user["email"] == request.email:
            # In production, verify password hash
            if user["password_hash"] == request.password:
                return {
                    "status": "success",
                    "user_id": user_id,
                    "name": user["name"],
                    "email": user["email"],
                    "phone": user.get("phone", ""),
                    "message": "Login successful"
                }
    
    raise HTTPException(status_code=401, detail="Invalid email or password")

@router.get("/profile/{user_id}")
async def get_user_profile(user_id: str):
    """Get user profile information"""
    if user_id not in users:
        raise HTTPException(status_code=404, detail="User not found")
    
    user = users[user_id]
    return {
        "user_id": user_id,
        "name": user["name"],
        "email": user["email"],
        "phone": user.get("phone", ""),
        "created_at": user.get("created_at", ""),
        "contract_count": len(user.get("contract_history", []))
    }

# ============================================
# Contract Management Endpoints
# ============================================

@router.get("/contracts/{user_id}")
async def get_user_contracts(user_id: str):
    """Get all contracts uploaded by user"""
    if user_id not in users:
        raise HTTPException(status_code=404, detail="User not found")
    
    user_contracts = []
    for contract_id, contract in contracts.items():
        if contract.get("user_id") == user_id:
            # Get associated dealer info
            dealer = dealers.get(contract.get("dealer_id", ""), {})
            
            # Check if there's an active chat
            has_active_chat = any(
                session.get("contract_id") == contract_id and session.get("status") == "active"
                for session in chat_sessions.values()
            )
            
            user_contracts.append({
                "contract_id": contract_id,
                "vin": contract.get("vin", ""),
                "vehicle_make": contract.get("vehicle_make", ""),
                "vehicle_model": contract.get("vehicle_model", ""),
                "vehicle_year": contract.get("vehicle_year", ""),
                "dealer_name": dealer.get("name", "Unknown Dealer"),
                "dealer_id": contract.get("dealer_id", ""),
                "uploaded_at": contract.get("uploaded_at", ""),
                "has_active_chat": has_active_chat,
                "fairness_score": contract.get("fairness_score", 0),
                "status": contract.get("status", "pending")
            })
    
    return {"contracts": user_contracts}

@router.get("/contract/{contract_id}")
async def get_contract_details(contract_id: str):
    """Get detailed information about a specific contract"""
    if contract_id not in contracts:
        raise HTTPException(status_code=404, detail="Contract not found")
    
    contract = contracts[contract_id]
    dealer = dealers.get(contract.get("dealer_id", ""), {})
    
    return {
        "contract_id": contract_id,
        "user_id": contract.get("user_id", ""),
        "dealer": {
            "dealer_id": contract.get("dealer_id", ""),
            "name": dealer.get("name", "Unknown"),
            "dealership": dealer.get("dealership_name", ""),
            "email": dealer.get("email", ""),
            "phone": dealer.get("phone", ""),
            "is_online": dealer.get("is_online", False)
        },
        "vehicle": {
            "vin": contract.get("vin", ""),
            "make": contract.get("vehicle_make", ""),
            "model": contract.get("vehicle_model", ""),
            "year": contract.get("vehicle_year", "")
        },
        "contract_data": contract.get("contract_data", {}),
        "fairness_score": contract.get("fairness_score", 0),
        "fairness_level": contract.get("fairness_level", ""),
        "red_flags": contract.get("red_flags", []),
        "uploaded_at": contract.get("uploaded_at", ""),
        "status": contract.get("status", "pending")
    }

# ============================================
# Chat Management Endpoints
# ============================================

@router.get("/chats/{user_id}")
async def get_user_chats(user_id: str):
    """Get all active chats for a user"""
    if user_id not in users:
        raise HTTPException(status_code=404, detail="User not found")
    
    user_chats = []
    for chat_id, session in chat_sessions.items():
        if session.get("user_id") == user_id:
            contract = contracts.get(session.get("contract_id", ""), {})
            dealer = dealers.get(session.get("dealer_id", ""), {})
            
            # Get unread count
            unread_count = 0
            last_message = None
            last_message_time = None
            
            if "messages" in session:
                for msg in session["messages"]:
                    if msg.get("sender_type") == "dealer" and not msg.get("is_read", False):
                        unread_count += 1
                    last_message = msg.get("content", "")
                    last_message_time = msg.get("timestamp", "")
            
            user_chats.append({
                "chat_id": chat_id,
                "contract_id": session.get("contract_id", ""),
                "dealer_id": session.get("dealer_id", ""),
                "dealer_name": dealer.get("name", "Unknown Dealer"),
                "dealership": dealer.get("dealership_name", ""),
                "dealer_online": dealer.get("is_online", False),
                "vehicle": f"{contract.get('vehicle_make', '')} {contract.get('vehicle_model', '')} ({contract.get('vehicle_year', '')})",
                "last_message": last_message,
                "last_message_time": last_message_time,
                "unread_count": unread_count,
                "status": session.get("status", "active"),
                "started_at": session.get("started_at", "")
            })
    
    # Sort by last message time (most recent first)
    user_chats.sort(key=lambda x: x.get("last_message_time", ""), reverse=True)
    
    return {"chats": user_chats}

@router.get("/chat/{chat_id}")
async def get_chat_messages(chat_id: str, user_id: str):
    """Get all messages in a specific chat"""
    if chat_id not in chat_sessions:
        raise HTTPException(status_code=404, detail="Chat not found")
    
    session = chat_sessions[chat_id]
    
    # Verify user has access to this chat
    if session.get("user_id") != user_id:
        raise HTTPException(status_code=403, detail="Access denied")
    
    contract = contracts.get(session.get("contract_id", ""), {})
    dealer = dealers.get(session.get("dealer_id", ""), {})
    
    return {
        "chat_id": chat_id,
        "contract_id": session.get("contract_id"),
        "dealer": {
            "dealer_id": session.get("dealer_id"),
            "name": dealer.get("name", "Unknown"),
            "dealership": dealer.get("dealership_name", ""),
            "is_online": dealer.get("is_online", False)
        },
        "vehicle": f"{contract.get('vehicle_make', '')} {contract.get('vehicle_model', '')}",
        "messages": session.get("messages", []),
        "status": session.get("status", "active"),
        "started_at": session.get("started_at", "")
    }

@router.post("/chats/start")
async def start_chat_with_dealer(request: ChatStartRequest):
    """User initiates chat with dealer after contract upload"""
    contract_id = request.contract_id
    user_id = request.user_id
    
    if contract_id not in contracts:
        raise HTTPException(status_code=404, detail="Contract not found")
    
    contract = contracts[contract_id]
    
    # Verify user owns this contract
    if contract.get("user_id") != user_id:
        raise HTTPException(status_code=403, detail="You don't have permission to start chat for this contract")
    
    dealer_id = contract.get("dealer_id")
    if not dealer_id:
        raise HTTPException(status_code=400, detail="No dealer associated with this contract")
    
    # Check if chat already exists
    existing_chat = None
    for chat_id, session in chat_sessions.items():
        if session.get("contract_id") == contract_id and session.get("status") == "active":
            existing_chat = chat_id
            break
    
    if existing_chat:
        return {
            "status": "success",
            "chat_id": existing_chat,
            "message": "Chat already exists"
        }
    
    # Create new chat session
    chat_id = str(uuid.uuid4())
    chat_sessions[chat_id] = {
        "chat_id": chat_id,
        "contract_id": contract_id,
        "user_id": user_id,
        "dealer_id": dealer_id,
        "status": "pending",  # pending dealer acceptance
        "started_at": datetime.now().isoformat(),
        "last_message_at": datetime.now().isoformat(),
        "messages": [
            {
                "message_id": str(uuid.uuid4()),
                "sender_type": "system",
                "sender_id": "system",
                "content": f"Chat request sent to dealer. Waiting for acceptance...",
                "timestamp": datetime.now().isoformat(),
                "is_read": True
            }
        ]
    }
    
    # Create notification for dealer
    notif_id = str(uuid.uuid4())
    notifications[notif_id] = {
        "notification_id": notif_id,
        "dealer_id": dealer_id,
        "user_id": user_id,
        "user_name": users.get(user_id, {}).get("name", "Unknown User"),
        "contract_id": contract_id,
        "type": "chat_request",
        "message": f"New chat request for {contract.get('vehicle_make', '')} {contract.get('vehicle_model', '')}",
        "created_at": datetime.now().isoformat(),
        "is_read": False
    }
    
    return {
        "status": "success",
        "chat_id": chat_id,
        "message": "Chat request sent to dealer"
    }

@router.post("/chats/send")
async def send_message(request: SendMessageRequest):
    """Send a message in an existing chat"""
    chat_id = request.chat_id
    user_id = request.user_id
    content = request.message
    
    if chat_id not in chat_sessions:
        raise HTTPException(status_code=404, detail="Chat not found")
    
    session = chat_sessions[chat_id]
    
    # Verify user is part of this chat
    if session.get("user_id") != user_id:
        raise HTTPException(status_code=403, detail="Access denied")
    
    # Check if chat is active
    if session.get("status") != "active" and session.get("status") != "pending":
        raise HTTPException(status_code=400, detail="Chat is not active")
    
    # Create message
    message_id = str(uuid.uuid4())
    message = {
        "message_id": message_id,
        "sender_type": "user",
        "sender_id": user_id,
        "content": content,
        "timestamp": datetime.now().isoformat(),
        "is_read": False
    }
    
    session["messages"].append(message)
    session["last_message_at"] = message["timestamp"]
    
    # If chat was pending, it becomes active after first message
    if session.get("status") == "pending":
        session["status"] = "active"
    
    # Try to send real-time notification to dealer if online
    try:
        await user_manager.send_personal_message({
            "type": "new_message",
            "chat_id": chat_id,
            "message": message
        }, session.get("dealer_id"))
    except:
        # Dealer might be offline, just store notification
        notif_id = str(uuid.uuid4())
        notifications[notif_id] = {
            "notification_id": notif_id,
            "dealer_id": session.get("dealer_id"),
            "user_id": user_id,
            "type": "new_message",
            "message": f"New message from {users.get(user_id, {}).get('name', 'User')}",
            "chat_id": chat_id,
            "created_at": datetime.now().isoformat(),
            "is_read": False
        }
    
    return {
        "status": "success",
        "message_id": message_id,
        "timestamp": message["timestamp"]
    }

@router.post("/chats/mark-read/{chat_id}")
async def mark_messages_read(chat_id: str, user_id: str):
    """Mark all messages in a chat as read"""
    if chat_id not in chat_sessions:
        raise HTTPException(status_code=404, detail="Chat not found")
    
    session = chat_sessions[chat_id]
    
    # Verify user is part of this chat
    if session.get("user_id") != user_id:
        raise HTTPException(status_code=403, detail="Access denied")
    
    # Mark all dealer messages as read
    marked_messages = []
    for message in session.get("messages", []):
        if message.get("sender_type") == "dealer" and not message.get("is_read", False):
            message["is_read"] = True
            marked_messages.append(message.get("message_id"))
    
    return {
        "status": "success",
        "marked_count": len(marked_messages),
        "message_ids": marked_messages
    }

# ============================================
# Notification Endpoints
# ============================================

@router.get("/notifications/{user_id}")
async def get_user_notifications(user_id: str):
    """Get all notifications for a user"""
    user_notifications = []
    for notif_id, notif in notifications.items():
        if notif.get("user_id") == user_id:
            user_notifications.append({
                "notification_id": notif_id,
                **notif
            })
    
    # Sort by created_at (most recent first)
    user_notifications.sort(key=lambda x: x.get("created_at", ""), reverse=True)
    
    return {"notifications": user_notifications}

@router.post("/notifications/mark-read/{notification_id}")
async def mark_notification_read(notification_id: str):
    """Mark a notification as read"""
    if notification_id not in notifications:
        raise HTTPException(status_code=404, detail="Notification not found")
    
    notifications[notification_id]["is_read"] = True
    
    return {"status": "success"}

@router.post("/notifications/mark-all-read/{user_id}")
async def mark_all_notifications_read(user_id: str):
    """Mark all notifications for a user as read"""
    marked_count = 0
    for notif_id, notif in notifications.items():
        if notif.get("user_id") == user_id and not notif.get("is_read", False):
            notif["is_read"] = True
            marked_count += 1
    
    return {
        "status": "success",
        "marked_count": marked_count
    }

# ============================================
# WebSocket for Real-Time Chat
# ============================================

@router.websocket("/ws/{user_id}")
async def user_websocket(websocket: WebSocket, user_id: str):
    await user_manager.connect(websocket, user_id)
    try:
        while True:
            data = await websocket.receive_text()
            message_data = json.loads(data)
            
            message_type = message_data.get("type", "message")
            
            if message_type == "message":
                # Regular chat message
                chat_id = message_data.get("chat_id")
                content = message_data.get("content")
                
                # Store and process message
                if chat_id in chat_sessions:
                    session = chat_sessions[chat_id]
                    
                    message_id = str(uuid.uuid4())
                    message = {
                        "message_id": message_id,
                        "sender_type": "user",
                        "sender_id": user_id,
                        "content": content,
                        "timestamp": datetime.now().isoformat(),
                        "is_read": False
                    }
                    
                    session["messages"].append(message)
                    session["last_message_at"] = message["timestamp"]
                    
                    # Send to dealer via their websocket
                    try:
                        # You'll need a dealer manager similar to user_manager
                        await user_manager.send_personal_message({
                            "type": "new_message",
                            "chat_id": chat_id,
                            "user_id": user_id,
                            "message": message
                        }, session.get("dealer_id"))
                    except:
                        # Dealer offline - notification will be created
                        pass
                    
                    # Send confirmation back to user
                    await websocket.send_json({
                        "type": "message_sent",
                        "message_id": message_id,
                        "timestamp": message["timestamp"],
                        "content": content,
                        "status": "delivered"
                    })
            
            elif message_type == "typing":
                # Send typing indicator to dealer
                chat_id = message_data.get("chat_id")
                is_typing = message_data.get("is_typing")
                
                if chat_id in chat_sessions:
                    session = chat_sessions[chat_id]
                    try:
                        await user_manager.send_personal_message({
                            "type": "typing_indicator",
                            "chat_id": chat_id,
                            "user_id": user_id,
                            "is_typing": is_typing
                        }, session.get("dealer_id"))
                    except:
                        pass
            
            elif message_type == "mark_read":
                # Mark messages as read
                chat_id = message_data.get("chat_id")
                message_ids = message_data.get("message_ids", [])
                
                if chat_id in chat_sessions:
                    session = chat_sessions[chat_id]
                    for msg in session.get("messages", []):
                        if msg["message_id"] in message_ids:
                            msg["is_read"] = True
                    
                    # Notify dealer
                    try:
                        await user_manager.send_personal_message({
                            "type": "messages_read",
                            "chat_id": chat_id,
                            "user_id": user_id,
                            "message_ids": message_ids
                        }, session.get("dealer_id"))
                    except:
                        pass
                    
                    await websocket.send_json({
                        "type": "read_confirmed",
                        "message_ids": message_ids
                    })
            
            elif message_type == "ping":
                # Keep connection alive
                await websocket.send_json({"type": "pong", "timestamp": datetime.now().isoformat()})
    
    except WebSocketDisconnect:
        user_manager.disconnect(websocket, user_id)
    except Exception as e:
        print(f"WebSocket error for user {user_id}: {e}")
        user_manager.disconnect(websocket, user_id)

# ============================================
# Additional Helper Endpoints
# ============================================

@router.get("/dealers/online")
async def get_online_dealers():
    """Get list of online dealers (for future features)"""
    online_dealers = []
    for dealer_id, dealer in dealers.items():
        if dealer.get("is_online", False):
            online_dealers.append({
                "dealer_id": dealer_id,
                "name": dealer.get("name", ""),
                "dealership": dealer.get("dealership_name", ""),
                "specialization": dealer.get("specialization", [])
            })
    
    return {"online_dealers": online_dealers}

@router.get("/chat/status/{chat_id}")
async def get_chat_status(chat_id: str, user_id: str):
    """Get current status of a chat"""
    if chat_id not in chat_sessions:
        raise HTTPException(status_code=404, detail="Chat not found")
    
    session = chat_sessions[chat_id]
    
    # Verify user has access
    if session.get("user_id") != user_id:
        raise HTTPException(status_code=403, detail="Access denied")
    
    dealer = dealers.get(session.get("dealer_id", ""), {})
    
    return {
        "chat_id": chat_id,
        "status": session.get("status", "unknown"),
        "dealer_online": dealer.get("is_online", False),
        "last_message_at": session.get("last_message_at", ""),
        "unread_count": sum(1 for msg in session.get("messages", []) 
                           if msg.get("sender_type") == "dealer" and not msg.get("is_read"))
    }