"""
OneCall Model 1: Multi-Modal Ensemble Triage Inference Engine
Combines XLM-RoBERTa (70% weight) with Structured XGBoost (30% weight) in probability space.
"""

import os
import re
import json
import logging
from pathlib import Path
from typing import Dict, Any, Optional, Union
import numpy as np
import pandas as pd
import joblib
import torch
from transformers import AutoTokenizer, AutoModelForSequenceClassification

logger = logging.getLogger("onecall_ensemble_triage")
logging.basicConfig(level=logging.INFO, format="%(asctime)s [%(levelname)s] %(message)s")


class OneCallEnsembleTriageEngine:
    """
    Multi-Modal Ensemble Inference Engine.
    Fuses XLM-RoBERTa (text modality, 70%) and XGBoost (structured modality, 30%).
    """

    ID2LABEL = {0: "low", 1: "medium", 2: "high"}
    LABEL2ID = {"low": 0, "medium": 1, "high": 2}
    MODEL_NAME = "xlm-roberta-base"

    def __init__(
        self,
        model_dir: Optional[Union[str, Path]] = None,
        weight_xlmr: float = 0.70,
        weight_xgb: float = 0.30,
        device: Optional[str] = None
    ):
        if model_dir:
            self.model_dir = Path(model_dir)
        else:
            local_dir = Path("./content/onecall_model1_outputs")
            colab_dir = Path("/content/onecall_model1_outputs")
            self.model_dir = local_dir if local_dir.exists() else (colab_dir if colab_dir.exists() else local_dir)

        self.w_xlmr = weight_xlmr
        self.w_xgb = weight_xgb
        self.device = torch.device(device) if device else torch.device("cuda" if torch.cuda.is_available() else "cpu")

        self.tokenizer = None
        self.xlmr_model = None
        self.xgb_model = None
        self.preprocessor = None
        self.imputation = {"train_median_age": 42.0, "train_median_duration": 21.0}

        self.load_artifacts()

    def load_artifacts(self):
        """Loads both XLM-RoBERTa and XGBoost + Preprocessor artifacts."""
        # 1. Load XLM-RoBERTa
        weights_path = self.model_dir / "best_xlmr_weights.pt"
        if weights_path.exists():
            logger.info(f"Loading XLM-RoBERTa Tokenizer & Model ({self.MODEL_NAME})...")
            self.tokenizer = AutoTokenizer.from_pretrained(self.MODEL_NAME)
            self.xlmr_model = AutoModelForSequenceClassification.from_pretrained(self.MODEL_NAME, num_labels=3)
            state_dict = torch.load(weights_path, map_location=self.device)
            self.xlmr_model.load_state_dict(state_dict)
            self.xlmr_model.to(self.device)
            self.xlmr_model.eval()
            logger.info("Loaded XLM-RoBERTa deep text weights.")
        else:
            logger.warning(f"Could not find XLM-R weights at {weights_path}")

        # 2. Load XGBoost & Structured Preprocessor
        xgb_path = self.model_dir / "best_xgboost_model.joblib"
        prep_path = self.model_dir / "preprocessor.joblib"
        if xgb_path.exists() and prep_path.exists():
            try:
                self.xgb_model = joblib.load(xgb_path)
                self.preprocessor = joblib.load(prep_path)
                logger.info("Loaded XGBoost model and structured preprocessor.")
            except Exception as e:
                logger.error(f"Error loading XGBoost: {e}")
        else:
            logger.warning(f"Missing XGBoost artifacts in {self.model_dir}")

    @staticmethod
    def _clean_str(val: Any) -> str:
        if val is None or pd.isna(val):
            return ""
        s = str(val).strip()
        return "" if s.lower() in ["none", "nan", "null"] else s

    @classmethod
    def build_combined_text(
        cls,
        patient_query: str = "",
        symptoms: str = "",
        duration: str = "",
        comorbidities: str = "",
        description: str = ""
    ) -> str:
        sym = cls._clean_str(symptoms)
        dur = cls._clean_str(duration)
        desc = cls._clean_str(description)
        comorb = cls._clean_str(comorbidities)
        query = cls._clean_str(patient_query)

        parts = []
        if sym:
            parts.append(f"Symptoms: {sym}")
        if dur:
            parts.append(f"Duration: {dur}")
        if desc:
            parts.append(f"Description: {desc}")
        if comorb:
            parts.append(f"Comorbidities: {comorb}")
        if query:
            parts.append(f"Patient query: {query}")

        return " | ".join(parts) if parts else (query or "No symptom information provided.")

    @staticmethod
    def parse_duration_to_days(val: Any) -> float:
        if val is None or pd.isna(val):
            return np.nan
        s = str(val).lower().strip()
        if not s or s in ["none", "nan", "null"]:
            return np.nan
        match = re.search(r"(\d+(?:\.\d+)?)", s)
        num = float(match.group(1)) if match else 1.0
        if "minute" in s or "min" in s:
            return num / (24.0 * 60.0)
        elif "hour" in s or "hr" in s:
            return num / 24.0
        elif "day" in s:
            return num
        elif "week" in s:
            return num * 7.0
        elif "month" in s:
            return num * 30.0
        elif "year" in s:
            return num * 365.0
        return num

    @staticmethod
    def extract_duration_unit(val: Any) -> str:
        if val is None or pd.isna(val):
            return "missing"
        s = str(val).lower().strip()
        for unit in ["minute", "min", "hour", "hr", "day", "week", "month", "year"]:
            if unit in s:
                return unit + "s" if not unit.endswith("s") else unit
        return "other"

    @staticmethod
    def clean_gender(val: Any) -> str:
        if val is None or pd.isna(val):
            return "unknown"
        s = str(val).lower().strip()
        if s in ["m", "male", "man"]:
            return "male"
        elif s in ["f", "female", "woman"]:
            return "female"
        return "unknown"

    @staticmethod
    def count_items(val: Any) -> int:
        if val is None or pd.isna(val):
            return 0
        s = str(val).strip()
        if not s or s.lower() in ["none", "nan", "null"]:
            return 0
        for d in [";", "\n", "•"]:
            s = s.replace(d, ",")
        items = [x.strip() for x in s.split(",") if x.strip()]
        return len(items) if items else 1

    def prepare_structured_features(self, patient_data: Dict[str, Any], combined_text: str) -> pd.DataFrame:
        """Transforms input dict into exact tabular DataFrame for XGBoost preprocessor."""
        duration = self._clean_str(patient_data.get("duration", ""))
        duration_days = self.parse_duration_to_days(duration)
        duration_unit = self.extract_duration_unit(duration)
        duration_is_missing = 1 if pd.isna(duration_days) else 0

        age_raw = patient_data.get("age", None)
        age_numeric = pd.to_numeric(age_raw, errors="coerce")
        age_is_missing = 1 if pd.isna(age_numeric) else 0

        median_age = self.imputation.get("train_median_age", 42.0)
        median_dur = self.imputation.get("train_median_duration", 21.0)

        age_imputed = median_age if pd.isna(age_numeric) else float(age_numeric)
        duration_days_imputed = median_dur if pd.isna(duration_days) else float(duration_days)

        gender_clean = self.clean_gender(patient_data.get("gender", ""))
        symptoms = self._clean_str(patient_data.get("symptoms", ""))
        query = self._clean_str(patient_data.get("patient_query", ""))
        comorbidities = self._clean_str(patient_data.get("comorbidities", ""))

        symptom_count = self.count_items(symptoms if symptoms else query)
        comorbidity_count = self.count_items(comorbidities)
        has_comorbidity = 1 if comorbidity_count > 0 else 0
        text_length = len(combined_text.split())

        df_row = pd.DataFrame([{
            "combined_text": combined_text,
            "age_imputed": age_imputed,
            "age_is_missing": age_is_missing,
            "duration_days_imputed": duration_days_imputed,
            "duration_is_missing": duration_is_missing,
            "symptom_count": symptom_count,
            "comorbidity_count": comorbidity_count,
            "has_comorbidity": has_comorbidity,
            "text_length": text_length,
            "gender_clean": gender_clean,
            "duration_unit": duration_unit
        }])
        return df_row

    def predict(self, patient_data: Dict[str, Any]) -> Dict[str, Any]:
        """
        Executes multi-modal ensemble prediction (70% XLM-RoBERTa + 30% XGBoost).
        """
        query = self._clean_str(patient_data.get("patient_query", ""))
        symptoms = self._clean_str(patient_data.get("symptoms", ""))
        duration = self._clean_str(patient_data.get("duration", ""))
        description = self._clean_str(patient_data.get("description", ""))
        comorbidities = self._clean_str(patient_data.get("comorbidities", ""))

        combined_text = self.build_combined_text(
            patient_query=query,
            symptoms=symptoms,
            duration=duration,
            comorbidities=comorbidities,
            description=description
        )

        prob_xlmr = None
        prob_xgb = None

        # 1. XLM-RoBERTa Prediction
        if self.xlmr_model is not None and self.tokenizer is not None:
            try:
                inputs = self.tokenizer(
                    combined_text,
                    max_length=128,
                    padding="max_length",
                    truncation=True,
                    return_tensors="pt"
                )
                input_ids = inputs["input_ids"].to(self.device)
                attention_mask = inputs["attention_mask"].to(self.device)
                with torch.no_grad():
                    outputs = self.xlmr_model(input_ids=input_ids, attention_mask=attention_mask)
                    prob_xlmr = torch.softmax(outputs.logits, dim=1).cpu().numpy()[0]
            except Exception as e:
                logger.warning(f"XLM-RoBERTa inference failed: {e}")

        # 2. XGBoost Prediction
        if self.xgb_model is not None and self.preprocessor is not None:
            try:
                features_df = self.prepare_structured_features(patient_data, combined_text)
                X_struct = self.preprocessor.transform(features_df)
                prob_xgb = self.xgb_model.predict_proba(X_struct)[0]
            except Exception as e:
                logger.warning(f"XGBoost inference failed: {e}")

        # 3. Soft-Voting Probability Fusion
        if prob_xlmr is not None and prob_xgb is not None:
            total_w = self.w_xlmr + self.w_xgb
            final_probs = ((self.w_xlmr * prob_xlmr) + (self.w_xgb * prob_xgb)) / total_w
            active_model = f"Multi-Modal Ensemble ({int(self.w_xlmr*100)}% XLM-R + {int(self.w_xgb*100)}% XGBoost)"
        elif prob_xlmr is not None:
            final_probs = prob_xlmr
            active_model = "XLM-RoBERTa (Single Modality Fallback)"
        elif prob_xgb is not None:
            final_probs = prob_xgb
            active_model = "XGBoost (Single Modality Fallback)"
        else:
            raise RuntimeError("Neither XLM-RoBERTa nor XGBoost could be loaded.")

        pred_idx = int(np.argmax(final_probs))
        urgency = self.ID2LABEL.get(pred_idx, "medium")
        confidence = float(final_probs[pred_idx])

        # Clinical Red Flag Safety Override
        red_flags = self._check_red_flags(combined_text)
        if red_flags and urgency != "high":
            urgency = "high"
            active_model += " [Safety Override: Red Flag Detected]"

        advisory_map = {
            "high": "Immediate medical attention / emergency evaluation required. Do not delay care.",
            "medium": "Prompt medical evaluation recommended. Contact outpatient clinic or urgent care.",
            "low": "Routine care or self-monitoring appropriate. Seek care if symptoms worsen."
        }

        response = {
            "urgency": urgency.upper(),
            "urgency_level": urgency.lower(),
            "confidence": round(confidence, 4),
            "probabilities": {
                "low": round(float(final_probs[0]), 4),
                "medium": round(float(final_probs[1]), 4),
                "high": round(float(final_probs[2]), 4)
            },
            "active_model": active_model,
            "clinical_advisory": advisory_map.get(urgency.lower(), "Consult a healthcare professional."),
            "detected_red_flags": red_flags,
            "modality_breakdown": {}
        }

        if prob_xlmr is not None:
            response["modality_breakdown"]["xlmr_probabilities"] = {
                "low": round(float(prob_xlmr[0]), 4),
                "medium": round(float(prob_xlmr[1]), 4),
                "high": round(float(prob_xlmr[2]), 4)
            }
        if prob_xgb is not None:
            response["modality_breakdown"]["xgboost_probabilities"] = {
                "low": round(float(prob_xgb[0]), 4),
                "medium": round(float(prob_xgb[1]), 4),
                "high": round(float(prob_xgb[2]), 4)
            }

        response["clinical_notice"] = "EXPERIMENTAL ML MODEL. NOT CLINICALLY VALIDATED. For demonstration & decision support only."
        return response

    @staticmethod
    def _check_red_flags(text: str) -> list:
        flags = []
        lowered = text.lower()
        patterns = {
            "Severe chest pain / pressure": r"\b(chest pain|pressure in chest|radiating to (?:left )?arm|crushing chest)\b",
            "Acute shortness of breath": r"\b(can't breathe|unable to breathe|severe shortness of breath|gasping|cyanosis|blue lips)\b",
            "Signs of stroke": r"\b(facial droop|slurred speech|sudden numbness|one side weakness|loss of vision)\b",
            "Severe trauma or uncontrolled bleeding": r"\b(uncontrolled bleeding|coughing blood|vomiting blood|massive hemorrhage)\b",
            "Altered mental status": r"\b(unresponsive|unconscious|fainting|blacked out|seizure)\b"
        }
        for name, pat in patterns.items():
            if re.search(pat, lowered):
                flags.append(name)
        return flags


if __name__ == "__main__":
    engine = OneCallEnsembleTriageEngine()
    test_case = {
        "patient_query": "I have sudden crushing chest pain radiating to my left arm and jaw with severe shortness of breath",
        "duration": "20 minutes",
        "age": 62,
        "gender": "male",
        "comorbidities": "hypertension, CAD"
    }
    result = engine.predict(test_case)
    print("\n--- SAMPLE MULTI-MODAL ENSEMBLE (70:30) TRIAGE PREDICTION ---")
    print(json.dumps(result, indent=2))
