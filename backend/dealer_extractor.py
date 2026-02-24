import re
import pdfplumber

def extract_dealer_info_from_pdf(pdf_path):
    """
    Extract dealer contact information from car contract PDF
    """
    dealer_info = {
        "dealer_name": "Unknown Dealer",
        "dealer_email": "",
        "dealer_phone": "",
        "dealer_address": "",
        "dealer_id": "DEALER_UNKNOWN"
    }
    
    try:
        with pdfplumber.open(pdf_path) as pdf:
            text = ""
            for page in pdf.pages:
                text += page.extract_text() + "\n"
            
            # Extract dealer name (look for patterns)
            dealer_patterns = [
                r'(?:Dealer|Seller|Vendor)[:\s]+([A-Za-z0-9\s&.,]+(?:\s(?:Motors|Auto|Cars|Dealership)))',
                r'(?:THIS AGREEMENT is made between[^and]+and\s+([A-Za-z0-9\s&.,]+))',
                r'(?:DEALER INFORMATION[:\s]+([A-Za-z0-9\s&.,]+))',
            ]
            
            for pattern in dealer_patterns:
                match = re.search(pattern, text, re.IGNORECASE)
                if match:
                    dealer_info["dealer_name"] = match.group(1).strip()
                    dealer_info["dealer_id"] = f"DEALER_{hash(dealer_info['dealer_name']) % 10000}"
                    break
            
            # Extract email
            email_match = re.search(r'[\w\.-]+@[\w\.-]+\.\w+', text)
            if email_match:
                dealer_info["dealer_email"] = email_match.group(0)
            
            # Extract phone (Indian format)
            phone_patterns = [
                r'[\+]?[(]?[0-9]{3}[)]?[-\s\.]?[0-9]{3}[-\s\.]?[0-9]{4,6}',
                r'\b\d{10}\b',
                r'\b\d{3}[-.\s]?\d{3}[-.\s]?\d{4}\b',
            ]
            
            for pattern in phone_patterns:
                matches = re.findall(pattern, text)
                if matches:
                    dealer_info["dealer_phone"] = matches[0]
                    break
            
            # Extract address
            address_patterns = [
                r'(?:Address|Location)[:\s]+([A-Za-z0-9\s,.-]+(?:\s\d{6}))',
                r'([A-Za-z0-9\s,.-]+(?:\s(?:Road|Street|Avenue|Lane|Circle|Drive|Boulevard)[\s,]+[A-Za-z0-9\s,.-]+))',
            ]
            
            for pattern in address_patterns:
                match = re.search(pattern, text, re.IGNORECASE)
                if match:
                    dealer_info["dealer_address"] = match.group(1).strip()
                    break
    
    except Exception as e:
        print(f"Error extracting dealer info: {e}")
    
    return dealer_info