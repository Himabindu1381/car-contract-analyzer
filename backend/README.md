# LLM-Driven Car Lease & Loan Contract Review and Negotiation AI Assistant

This backend service extracts key terms from car lease/loan contracts (PDFs) using OCR and LLMs, evaluates contract fairness, and identifies risky clauses.

## ✅ Features

✔ OCR text extraction from scanned and digital PDFs (Tesseract + Poppler)  
✔ Structured SLA extraction using Google Gemini LLM  
✔ Contract Fairness Score with explainable deductions  
✔ Red flag detection with reasons  
✔ FastAPI REST API with Swagger UI  
✔ JSON structured output for easy frontend integration

---

## 🧠 Fairness Scoring

Contracts start with 100 points. Points are deducted for:

| Condition | Deduction |
| --------- | --------- |
| High penalty charges | -15 |
| High foreclosure fees | -15 |
| No grace period | -10 |
| Unclear interest rate | -10 |
| Missing EMI details | -10 |

Risk level categories:
- 80–100 → **Fair**
- 60–79 → **Moderate Risk**
- 40–59 → **High Risk**
- <40 → **Unfair**

---

## 📦 Tech Stack

| Technology | Purpose |
|------------|---------|
| Python | Core programming language |
| FastAPI | Backend REST API |
| Uvicorn | ASGI server |
| Tesseract OCR | Text extraction |
| Poppler | PDF to image conversion |
| Google Gemini LLM | SLA extraction |
| JSON | Structured output |

---

## 🚀 Installation

```bash
git clone https://github.com/Himabindu1381/LLM-driven-car-lease-contract-review-and-negotiation-AI-assistant.git
cd LLM-driven-car-lease-contract-review-and-negotiation-AI-assistant
python -m venv .venv
.venv/Scripts/activate
pip install -r requirements.txt

▶️ Running the Application

After installing dependencies, start the FastAPI server using:

python -m uvicorn main:app --port 9000


If the server starts successfully, you will see output similar to:

Uvicorn running on http://127.0.0.1:9000

🌐 API Access & Output
Swagger UI (API Documentation)

Open your browser and visit:

http://127.0.0.1:9000/docs


This provides an interactive UI to:

Upload contract PDFs

Test API endpoints

View request and response formats

📤 SLA Extraction Endpoint

Endpoint

POST /extract-sla


Input

PDF file (car lease or loan agreement)

Output

Structured JSON containing:

Extracted SLA terms

Fairness score

Red flags with reasons

Sample Response

{
  "status": "success",
  "sla_data": {
    "interest_rate_apr": "9.5%",
    "lease_term_duration": "36 months",
    "monthly_payment": "₹18,500",
    "penalties_or_late_fee_clauses": "₹500 per delayed payment"
  },
  "fairness_score": 75,
  "risk_category": "Moderate Risk",
  "red_flags": [
    "High penalty charges",
    "No grace period mentioned"
  ]
}