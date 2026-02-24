from google.genai import Client

client = Client(api_key="AIzaSyB_ge9dHHaouYz0Vhnhgh2xyJrs4SC0Fg0")

resp = client.models.generate_content(
    model="models/gemini-flash-latest",
    contents="Reply with OK"
)

print(resp.text)
