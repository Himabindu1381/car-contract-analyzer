from fastapi import FastAPI, UploadFile, File
from fastapi.middleware.cors import CORSMiddleware
import traceback
import logging

from ocr import extract_text
from llm_service import extract_sla_llm
from fairness_service import calculate_fairness
from vin_extractor import extract_vin
from vin_service import get_vehicle_details

# Set up logging
logging.basicConfig(level=logging.INFO)
logger = logging.getLogger(__name__)

app = FastAPI()

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

@app.post("/extract-sla")
async def extract_sla(file: UploadFile = File(...)):
    try:
        logger.info(f"Processing file: {file.filename}")
        
        # Read file
        contents = await file.read()
        logger.info(f"File size: {len(contents)} bytes")
        
        # Extract text using OCR
        extracted_text = extract_text(contents)
        logger.info(f"Extracted text length: {len(extracted_text)} chars")
        
        # If no text extracted, return error
        if not extracted_text or len(extracted_text.strip()) < 50:
            return {
                "status": "error",
                "message": "Could not extract readable text from PDF. Please ensure the PDF contains text and try again.",
                "sla_data": {},
                "fairness_score": 0,
                "fairness_level": "No Data",
                "red_flags": ["No text could be extracted from the uploaded file"],
                "vin": "",
                "vehicle_details": {}
            }
        
        # Extract SLA data using LLM + regex
        sla_data = extract_sla_llm(extracted_text)
        logger.info(f"Extracted SLA data: {sla_data}")
        
        # Calculate fairness score
        fairness_result = calculate_fairness(sla_data)
        logger.info(f"Fairness score: {fairness_result['fairness_score']}")
        
        # Extract VIN
        vin = extract_vin(extracted_text)
        logger.info(f"Extracted VIN: {vin}")
        
        # Get vehicle details if valid VIN found
        vehicle_details = {}
        if vin and len(vin) == 17 and vin != "1HGCM82633A004352":
            vehicle_details = get_vehicle_details(vin)
            logger.info(f"Vehicle details: {vehicle_details}")
        
        return {
            "status": "success",
            "sla_data": sla_data,
            "fairness_score": fairness_result["fairness_score"],
            "fairness_level": fairness_result["fairness_level"],
            "red_flags": fairness_result["red_flags"],
            "recommendations": fairness_result.get("recommendations", []),
            "vin": vin,
            "vehicle_details": vehicle_details,
            "extracted_text_preview": extracted_text[:500] + "..." if len(extracted_text) > 500 else extracted_text
        }
        
    except Exception as e:
        logger.error(f"Error processing file: {e}")
        logger.error(traceback.format_exc())
        
        return {
            "status": "error",
            "message": str(e),
            "traceback": traceback.format_exc(),
            "sla_data": {},
            "fairness_score": 0,
            "fairness_level": "Error",
            "red_flags": [f"Error processing file: {str(e)}"],
            "vin": "",
            "vehicle_details": {}
        }

@app.get("/health")
async def health_check():
    return {"status": "healthy"}

if __name__ == "__main__":
    import uvicorn
    uvicorn.run(app, host="0.0.0.0", port=8000)