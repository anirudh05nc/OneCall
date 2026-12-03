# OneCall Model 2 — Clinical Specialty Classification

An AI-assisted medical triage system that reads unstructured clinical transcription notes and predicts which of **26 medical specialties** (such as *Cardiovascular / Pulmonary*, *Orthopedic*, *Neurology*, or *Gastroenterology*) a case belongs to—along with confidence scores so uncertain cases can be flagged for human review.

---

## 1. The Problem & Goal (In Plain English)

When patients or clinics submit free-text medical notes in a telemedicine platform like **OneCall**, routing each case to the right specialist quickly is critical:
- **Wrong routing delays care** (e.g., sending a heart patient to the wrong department).
- **Manual triage is slow** and creates administrative workload for clinicians.

**OneCall Model 2** automates this first-pass routing by reading the clinical text and predicting the top specialty, a confidence score, and whether the prediction is clear enough to auto-route or should be reviewed by a nurse.

---

## 2. How the Dataset Was Prepared

To ensure the model learns from clean, trustworthy medical notes without any "cheating" (data leakage):

1. **Raw Dataset:** Started with **2,586** clinical transcription rows in `data/cleaned_medical_notes.csv`.
2. **Removing Conflicting Labels:** Some identical clinical notes appeared multiple times under *different* specialties (724 rows). These were separated into `data/conflicting_notes.csv` so the model isn't given contradictory answers.
3. **Clean Single-Label Dataset:** Left **1,862** unique, clean clinical notes across **26 medical specialties** (`data/cleaned_single_label_notes.csv`).
4. **Strict 80 / 10 / 10 Split:**
   - **Training Set (`data/train_data.csv`):** **1,486 notes** — used to teach the models.
   - **Validation Set (`data/val_data.csv`):** **188 notes** — used to tune settings and pick the best model.
   - **Test Set (`data/test_data.csv`):** **188 notes** — kept untouched until the very end to measure real-world performance across all 26 specialties.

---

## 3. Models Tested & Final Results

Four different model families were trained and compared on the exact same data splits in `OneCall_Model2_FINAL_PubMedBERT_Attention_Experiment.ipynb`:

| Model | What It Is (Simple Explanation) | Val Accuracy | Val Macro F1 | Test Accuracy | Test Macro F1 | Test Weighted F1 |
| :--- | :--- | :---: | :---: | :---: | :---: | :---: |
| **XGBoost (TF-IDF + SVD)** | Tree-based model on compressed word statistics (128 features) | 77.66% | 0.6012 | 75.00% | 0.4974 | 0.7225 |
| **Logistic Regression (TF-IDF)** | Linear model using word & two-word phrase frequencies | 85.11% | 0.7951 | 82.98% | 0.7020 | 0.8227 |
| **Linear SVM (TF-IDF)** | Margin-based linear classifier on word & phrase frequencies | 87.23% | 0.8247 | 86.17% | 0.7675 | 0.8537 |
| **Final PubMedBERT + Attention Pooling** *(Selected)* | Biomedical language model that reads full medical context + focuses on key clinical terms | **88.30%** | **0.8436** | **88.30%** | **0.8070** | **0.8820** |

### Why These Numbers Matter
- **Accuracy (`88.30%`):** Out of **188** unseen test notes, the final PubMedBERT model predicted **166 correctly**.
- **Zero Overfitting Gap:** Validation Accuracy (`88.30%`) and Test Accuracy (`88.30%`) match, showing the model generalizes reliably to new notes.
- **Macro F1 (`0.8070`):** Unlike accuracy (which can look high just by getting common specialties right), Macro F1 treats all 26 specialties equally. PubMedBERT beat the strongest classical baseline (Linear SVM) by **+3.95%** on Test Macro F1 (`0.8070` vs `0.7675`).

---

## 4. How the Final PubMedBERT Model Works

```text
Clinical Note Text
       │
       ▼
[1] PubMedBERT Tokenizer (up to 256 tokens)
       │
       ▼
[2] PubMedBERT Backbone (BiomedNLP-PubMedBERT)
    Reads medical terminology in context → 768-dim vector per word
       │
       ▼
[3] Learnable Attention Pooling
    Learns which clinical words matter most (e.g., "angina", "ECG", "arthroscopy")
    and ignores filler/padding words
       │
       ▼
[4] Classification Head
    Dropout(0.3) → Linear(256) → GELU → LayerNorm → Dropout(0.3) → Linear(26)
       │
       ▼
26 Specialty Probabilities
```

### Key Design Choices That Made It Work
1. **Biomedical Pretraining (`PubMedBERT`):** Pretrained on PubMed biomedical abstracts and full-text articles, so it already understands clinical abbreviations, anatomy, and symptoms.
2. **Class-Weighted Loss:** Rare specialties get higher penalty weights during training (`results/class_weights (1).json`), computed strictly from the 1,486 training samples.
3. **Differential Learning Rates:** The pretrained PubMedBERT body updates gently (`2e-5`), while the newly added attention and classification layers learn 10× faster (`2e-4`) with 10% warmup.
4. **Validation-Only Selection:** Five hyperparameter combinations were tested on the Validation Set (`results/validation_candidate_configurations (1).csv`), and **Config 3** was selected strictly by highest Validation Macro F1 before touching the Test Set.

---

## 5. Strengths & Limitations (Per-Specialty Performance)

From `results/final_per_specialty_classification_report (1).csv`:
- **Perfect 1.00 F1 Score on 11 Specialties:** Including *Obstetrics / Gynecology* (14/14), *Urology* (13/13), *ENT - Otolaryngology* (8/8), *Nephrology* (5/5), and *Pain Management* (5/5).
- **Strong Major Specialties:** *Gastroenterology* (0.973 F1), *Orthopedic* (0.930 F1), *Cardiovascular / Pulmonary* (0.875 F1), *Neurology* (0.846 F1).
- **Where Errors Happen:** Ultra-rare classes with only 1 test sample (*Physical Medicine - Rehab*, *Rheumatology*, *Chiropractic*) and broad, overlapping categories like *General Medicine* (0.70 F1).

---

## 6. Project Folder Guide

| Path | Purpose |
| :--- | :--- |
| `OneCall_Model2_FINAL_PubMedBERT_Attention_Experiment.ipynb` | End-to-end Colab notebook that trains all 4 models, selects the winner, and exports results |
| `data/` | Raw, conflict-separated, cleaned, and split (`train` / `val` / `test`) CSV datasets |
| `models/final_best_pubmedbert_attention_model (1).pt` | Saved PyTorch weights of the winning PubMedBERT model (~439 MB) |
| `results/` | Comparison tables, per-specialty scores, class weights, confusion matrix, learning curves, and test predictions |
| `api/main.py` | FastAPI web service (`GET /health`, `POST /predict-specialty`) |
| `model2_src/predict.py` | Prediction helper class (`MedicalSpecialtyPredictor`) with confidence tiers and margin flags |

---

## 7. Note on Running the API

`api/main.py` and `model2_src/predict.py` implement the FastAPI inference endpoints (`GET /health` and `POST /predict-specialty`). Currently, `model2_src/predict.py` is configured to load an older `models/best_specialty_model.pkl` file via `joblib`; to serve the final PubMedBERT model (`models/final_best_pubmedbert_attention_model (1).pt`), `MedicalSpecialtyPredictor` should be updated to load the PyTorch checkpoint and `AutoTokenizer`.
