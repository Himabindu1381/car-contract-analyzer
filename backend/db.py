from datetime import datetime

# Chat messages storage (for chat_api.py)
chats = {}

# Dealer store (for dealer_api.py)
dealer_store = {}

# Users collection
users = {
    "user_001": {
        "user_id": "user_001",
        "name": "John Doe",
        "email": "john@example.com",
        "phone": "+91 98765 43210",
        "password_hash": "test123",
        "created_at": datetime.now().isoformat(),
        "contract_history": []
    },
    "user_002": {
        "user_id": "user_002",
        "name": "Jane Smith",
        "email": "jane@example.com",
        "phone": "+91 98765 43211",
        "password_hash": "test123",
        "created_at": datetime.now().isoformat(),
        "contract_history": []
    }
}

# Dealers collection
dealers = {
    "dealer_001": {
        "dealer_id": "dealer_001",
        "name": "City Motors",
        "email": "dealer@citymotors.com",
        "phone": "+91 98765 43212",
        "dealership_name": "City Motors Dealership",
        "specialization": ["Toyota", "Honda"],
        "is_online": False,
        "password_hash": "test123",
        "created_at": datetime.now().isoformat()
    },
    "dealer_002": {
        "dealer_id": "dealer_002",
        "name": "Auto World",
        "email": "dealer@autoworld.com",
        "phone": "+91 98765 43213",
        "dealership_name": "Auto World Dealership",
        "specialization": ["Hyundai", "Kia"],
        "is_online": False,
        "password_hash": "test123",
        "created_at": datetime.now().isoformat()
    }
}

# Contracts collection
contracts = {
    "contract_001": {
        "contract_id": "contract_001",
        "user_id": "user_001",
        "dealer_id": "dealer_001",
        "vin": "1HGCM82633A004352",
        "vehicle_make": "Toyota",
        "vehicle_model": "Camry",
        "vehicle_year": "2023",
        "contract_data": {
            "monthly_payment": "₹25,000",
            "interest_rate_or_apr": "9.5%",
            "lease_term_duration": "36 months",
            "down_payment": "₹1,00,000"
        },
        "fairness_score": 85,
        "fairness_level": "Good",
        "red_flags": ["High interest rate compared to market average"],
        "status": "active",
        "uploaded_at": datetime.now().isoformat()
    }
}

# Chat sessions collection
chat_sessions = {}

# Notifications collection
notifications = {}