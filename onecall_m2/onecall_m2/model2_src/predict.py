import os
import sys
import json
import joblib
import numpy as np

class MedicalSpecialtyPredictor:
    def __init__(self, model_path=None):
        base_dir = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
        if model_path is None:
            model_path = os.path.join(base_dir, "models", "best_specialty_model.pkl")
        self.model = joblib.load(model_path)
        self.classes = list(self.model.classes_)

    def predict(self, text: str):
        if not text or not isinstance(text, str) or not text.strip():
            raise ValueError("Input clinical text cannot be empty.")
        clean_input = text.strip()
        if hasattr(self.model, "predict_proba"):
            probas = self.model.predict_proba([clean_input])[0]
        else:
            df = self.model.decision_function([clean_input])[0]
            exp_df = np.exp(df - np.max(df))
            probas = exp_df / np.sum(exp_df)
        s_idx = np.argsort(probas)[::-1]
        
        top1_spec, top1_prob = self.classes[s_idx[0]], probas[s_idx[0]]
        top2_spec, top2_prob = self.classes[s_idx[1]], probas[s_idx[1]]
        margin = float(top1_prob - top2_prob)
        
        tier = "High" if top1_prob >= 0.60 else ("Moderate" if top1_prob >= 0.35 else "Low")
        flag = "Tight Margin (< 0.10)" if margin < 0.10 else "Clear Margin (>= 0.10)"
        
        return {
            "predicted_specialty": str(top1_spec),
            "confidence": round(float(top1_prob), 4),
            "second_specialty": str(top2_spec),
            "second_probability": round(float(top2_prob), 4),
            "probability_margin": round(float(margin), 4),
            "confidence_tier": tier,
            "margin_flag": flag,
            "message": "AI-assisted clinical specialty triage prototype."
        }

if __name__ == "__main__":
    predictor = MedicalSpecialtyPredictor()
    sample = "Patient presents with chest tightness radiating to the jaw, shortness of breath, and diaphoresis on exertion."
    res = predictor.predict(sample)
    print("Inference Test:")
    print(json.dumps(res, indent=2))
