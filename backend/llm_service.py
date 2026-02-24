import json
import os
import re
from google import genai

# =========================
# Gemini Config
# =========================
API_KEY = os.getenv("GEMINI_API_KEY") or "AIzaSyAIiwif-JYTKc0W-bhcvtGJpjPAaGTyoQY"  # Your actual key

FREE_MODELS = [
    "models/gemini-flash-latest",
    "models/gemini-2.0-flash-lite"
]

client = genai.Client(api_key=API_KEY)

# =========================
# SLA Extraction
# =========================
def extract_sla_llm(text: str):
    # If text is empty, return empty dict (no mock data)
    if not text or len(text.strip()) < 50:
        print("Text too short or empty, returning empty SLA data")
        return {}
    
    # First try regex extraction for common patterns
    extracted = extract_with_regex(text)
    
    # If regex found enough data, use it as base
    if len(extracted) < 3:  # If regex didn't find much, try Gemini
        try:
            # Limit text size
            MAX_CHARS = 8000
            text = text[:MAX_CHARS]

            prompt = f"""
Extract the following fields from this car lease/loan contract. Return ONLY valid JSON.

Fields to extract:
- interest_rate_or_apr (e.g., "9.5%", "5.9% APR")
- lease_term_duration (e.g., "36 months", "48 months")
- monthly_payment (e.g., "₹25,000", "$450")
- down_payment (e.g., "₹50,000", "$2,500")
- residual_value (e.g., "₹8,00,000", "$15,000")
- mileage_allowance (e.g., "12,000 miles/year", "15,000 km/year")
- overage_charges (e.g., "₹5 per mile", "$0.25 per mile")
- early_termination_clause (e.g., "3 months penalty", "$500 fee")
- purchase_option_buyout_price (e.g., "₹10,00,000", "$20,000")
- maintenance_responsibilities (e.g., "Lessee responsible", "Covered by warranty")
- warranty_coverage (e.g., "3 years/36,000 miles", "Bumper to bumper")
- insurance_coverage (e.g., "Full coverage required", "Minimum liability")
- penalties_or_late_fee_clauses (e.g., "₹500 late fee", "5% penalty")
- grace_period (e.g., "10 days", "15 days grace period")

Use null if not found. Format all monetary values with ₹ symbol for Indian currency.

CONTRACT TEXT:
{text}

Return ONLY the JSON object, no other text.
"""

            for model in FREE_MODELS:
                try:
                    response = client.models.generate_content(
                        model=model,
                        contents=prompt
                    )

                    raw = response.text.strip()
                    
                    # Clean markdown if present
                    if raw.startswith("```"):
                        raw = raw.replace("```json", "").replace("```", "").strip()

                    result = json.loads(raw)
                    # Merge with regex results (prefer Gemini results)
                    extracted.update(result)
                    break

                except Exception as e:
                    print(f"Model {model} failed: {e}")
                    continue

        except Exception as e:
            print(f"LLM extraction failed: {e}")
    
    return extracted

def extract_with_regex(text):
    """Extract contract data using regex patterns"""
    result = {}
    
    # Monthly Payment patterns
    payment_patterns = [
        r'monthly\s*(?:lease\s*)?(?:rental|payment|rent)[:\s]*[₹]?\s*([0-9,]+)',
        r'[₹]\s*([0-9,]+)\s*(?:per|/)?\s*month',
        r'pay(?:ing)?\s*[₹]\s*([0-9,]+)\s*(?:monthly|per month)'
    ]
    for pattern in payment_patterns:
        match = re.search(pattern, text, re.IGNORECASE)
        if match:
            result['monthly_payment'] = f"₹{match.group(1)}"
            break
    
    # Lease Term patterns
    term_patterns = [
        r'(\d+)\s*(?:-|\s)?\s*(?:months?|year)',
        r'period of\s*(\d+)\s*(?:-|\s)?\s*(?:months?|year)',
        r'duration[:\s]*(\d+)\s*(?:months?|year)'
    ]
    for pattern in term_patterns:
        match = re.search(pattern, text, re.IGNORECASE)
        if match:
            num = match.group(1)
            if int(num) <= 60:  # Reasonable lease term
                result['lease_term_duration'] = f"{num} months"
                break
    
    # Interest Rate patterns
    interest_patterns = [
        r'(\d+(?:\.\d+)?)\s*%\s*(?:APR|interest|rate)',
        r'interest\s*(?:rate)?[:\s]*(\d+(?:\.\d+)?)\s*%',
        r'APR[:\s]*(\d+(?:\.\d+)?)\s*%'
    ]
    for pattern in interest_patterns:
        match = re.search(pattern, text, re.IGNORECASE)
        if match:
            result['interest_rate_or_apr'] = f"{match.group(1)}%"
            break
    
    # Down Payment patterns
    down_payment_patterns = [
        r'down\s*(?:payment)?[:\s]*[₹]?\s*([0-9,]+)',
        r'initial\s*(?:payment)?[:\s]*[₹]?\s*([0-9,]+)'
    ]
    for pattern in down_payment_patterns:
        match = re.search(pattern, text, re.IGNORECASE)
        if match:
            result['down_payment'] = f"₹{match.group(1)}"
            break
    
    # Mileage patterns
    mileage_patterns = [
        r'(\d+(?:,\d+)?)\s*(?:miles|km)\s*(?:per|/)?\s*(?:year|annum)',
        r'mileage\s*(?:allowance)?[:\s]*(\d+(?:,\d+)?)\s*(?:miles|km)'
    ]
    for pattern in mileage_patterns:
        match = re.search(pattern, text, re.IGNORECASE)
        if match:
            result['mileage_allowance'] = f"{match.group(1)} miles/year"
            break
    
    # Grace Period patterns
    grace_patterns = [
        r'grace\s*period[:\s]*(\d+)\s*(?:days?|business days?)',
        r'(\d+)\s*(?:days?)\s*grace'
    ]
    for pattern in grace_patterns:
        match = re.search(pattern, text, re.IGNORECASE)
        if match:
            result['grace_period'] = f"{match.group(1)} days"
            break
    
    # Late Fee patterns
    late_fee_patterns = [
        r'late\s*(?:fee|penalty|charge)[:\s]*[₹]?\s*([0-9,]+)',
        r'penalt(?:y|ies)[:\s]*[₹]?\s*([0-9,]+)'
    ]
    for pattern in late_fee_patterns:
        match = re.search(pattern, text, re.IGNORECASE)
        if match:
            result['penalties_or_late_fee_clauses'] = f"₹{match.group(1)} late fee"
            break
    
    return result