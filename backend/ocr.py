import pytesseract
from pdf2image import convert_from_path
import tempfile
import os
import re

# Tesseract path (correct for your system)
pytesseract.pytesseract.tesseract_cmd = r"C:\Program Files\Tesseract-OCR\tesseract.exe"

# Poppler path (fixed)
POPPLER_PATH = r"C:\poppler\Library\bin"

def extract_text(file_bytes: bytes):
    with tempfile.NamedTemporaryFile(delete=False, suffix=".pdf") as tmp:
        tmp.write(file_bytes)
        tmp_path = tmp.name

    try:
        # Convert PDF to images with higher DPI for better OCR
        pages = convert_from_path(tmp_path, poppler_path=POPPLER_PATH, dpi=300)
        text = ""
        
        if not pages:
            print("No pages found in PDF")
            os.remove(tmp_path)
            return ""
        
        for i, page in enumerate(pages):
            # OCR with specific config for better number recognition
            page_text = pytesseract.image_to_string(
                page, 
                config='--oem 3 --psm 6 -c tessedit_char_whitelist=0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz₹.,%/:-'
            )
            text += f"\n--- Page {i+1} ---\n"
            text += page_text + "\n"
        
        os.remove(tmp_path)
        
        # Clean up text
        text = re.sub(r'\n\s*\n', '\n\n', text)  # Remove excessive newlines
        
        # If no text was extracted, return empty string
        if not text.strip():
            print("No text extracted from PDF")
            return ""
            
        return text
        
    except Exception as e:
        print(f"Error extracting text: {e}")
        if os.path.exists(tmp_path):
            os.remove(tmp_path)
        # Return empty string instead of mock data
        return ""