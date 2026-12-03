from fastapi import FastAPI, HTTPException
from pydantic import BaseModel
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from model2_src.predict import MedicalSpecialtyPredictor

app = FastAPI(
    title="OneCall Model 2 (Cleaned Notes) Specialty Prediction API",
    description="Microservice for medical specialty classification on cleaned clinical notes.",
    version="2.0.0"
)

try:
    predictor = MedicalSpecialtyPredictor()
except Exception as e:
    print(f"Warning: Model failed to load: {e}")
    predictor = None

class PredictionRequest(BaseModel):
    text: str

@app.get("/health")
def health_check():
    return {"status": "ok", "model_loaded": predictor is not None}

@app.post("/predict-specialty")
def predict_specialty(request: PredictionRequest):
    if predictor is None:
        raise HTTPException(status_code=503, detail="Model is not loaded.")
    if not request.text or not request.text.strip():
        raise HTTPException(status_code=400, detail="Input text cannot be empty.")
    try:
        return predictor.predict(request.text)
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))
