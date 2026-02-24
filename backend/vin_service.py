import requests

def get_vehicle_details(vin: str):
    if not vin:
        return {}

    url = f"https://vpic.nhtsa.dot.gov/api/vehicles/DecodeVin/{vin}?format=json"
    response = requests.get(url)
    data = response.json()

    result = {}
    for item in data["Results"]:
        if item["Value"]:
            result[item["Variable"]] = item["Value"]

    return {
        "vin": vin,
        "make": result.get("Make", ""),
        "model": result.get("Model", ""),
        "year": result.get("Model Year", ""),
        "vehicle_type": result.get("Vehicle Type", ""),
        "fuel_type": result.get("Fuel Type - Primary", ""),
        "manufacturer": result.get("Manufacturer Name", "")
    }