def calculate_fairness(sla_data: dict):
    # If no data was extracted, return default values
    if not sla_data:
        return {
            "fairness_score": 0,
            "fairness_level": "No Data",
            "red_flags": ["No contract data could be extracted. Please ensure the PDF contains readable text."]
        }
    
    score = 100
    red_flags = []
    recommendations = []

    # Check monthly payment
    monthly_payment = sla_data.get("monthly_payment", "")
    if monthly_payment:
        payment_num = extract_number(monthly_payment)
        if payment_num:
            if payment_num > 30000:
                score -= 15
                red_flags.append("Monthly payment is above ₹30,000 - higher than average")
            elif payment_num < 15000:
                score += 5
    else:
        score -= 10
        red_flags.append("Monthly payment not specified in contract")
    
    # Check interest rate
    interest = sla_data.get("interest_rate_or_apr", "")
    if interest:
        interest_num = extract_number(interest)
        if interest_num:
            if interest_num > 10:
                score -= 20
                red_flags.append(f"High interest rate ({interest_num}%) - above market average")
            elif interest_num > 8:
                score -= 10
                red_flags.append(f"Interest rate ({interest_num}%) is slightly above average")
            elif interest_num < 6:
                score += 10
    else:
        score -= 15
        red_flags.append("Interest rate/APR not specified in contract")
    
    # Check lease term
    term = sla_data.get("lease_term_duration", "")
    if term:
        term_num = extract_number(term)
        if term_num:
            if term_num > 48:
                score -= 15
                red_flags.append(f"Long lease term ({term_num} months) - may be out of warranty")
            elif term_num < 24:
                score -= 5
    else:
        score -= 10
        red_flags.append("Lease term duration not specified")
    
    # Check down payment
    down_payment = sla_data.get("down_payment", "")
    if not down_payment:
        score -= 5
        red_flags.append("Down payment amount not clearly specified")
    
    # Check mileage allowance
    mileage = sla_data.get("mileage_allowance", "")
    if not mileage:
        score -= 10
        red_flags.append("Mileage allowance not specified - potential for overage charges")
    
    # Check grace period
    grace = sla_data.get("grace_period", "")
    if not grace:
        score -= 10
        red_flags.append("No grace period mentioned in contract")
    
    # Clamp score between 0 and 100
    score = max(0, min(100, score))

    # Determine fairness level
    if score >= 80:
        level = "Fair"
    elif score >= 60:
        level = "Moderate Risk"
    elif score >= 40:
        level = "High Risk"
    else:
        level = "Unfair"

    return {
        "fairness_score": score,
        "fairness_level": level,
        "red_flags": red_flags,
        "recommendations": recommendations
    }

def extract_number(text):
    """Extract numeric value from string"""
    if not text:
        return None
    import re
    numbers = re.findall(r'[\d,]+', text)
    if numbers:
        # Remove commas and convert to int
        return int(numbers[0].replace(',', ''))
    return None