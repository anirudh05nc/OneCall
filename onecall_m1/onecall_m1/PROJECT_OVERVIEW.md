# OneCall Model 1: Clinical Urgency Triage System

**OneCall Model 1** is an end-to-end machine learning clinical triage system that classifies incoming patient cases into three urgency tiers—**Low** (routine/self-care), **Medium** (prompt outpatient/urgent care), and **High** (immediate emergency evaluation)—using both **unstructured clinical text** and **structured patient demographics**.

---

## 1. Dataset & Leakage-Free Pipeline

* **Data Sources:** 1,653 clinical cases merged from `syntech-ai/medical-triage-500` (500 rows) and `sweatSmile/medical-symptom-triage-csv` (1,153 rows) into `content/onecall_model1_combined_no_severity.csv`.
* **Class Distribution ($N = 1,653$):**
  * **Low Urgency:** 702 (42.47%)
  * **Medium Urgency:** 684 (41.38%)
  * **High Urgency:** 267 (16.15%)
* **Zero-Leakage Safeguards:**
  * The `severity` column is completely excluded to prevent target leakage.
  * Split via `StratifiedGroupKFold` grouped on `patient_query`: **1,181 Train** (71.4%), **236 Validation** (14.3%), and **236 Test** (14.3%) with **0 query overlap**.
  * Imputation medians and feature scalers/encoders (`preprocessor.joblib`) are fitted strictly on the training split.

---

## 2. Inputs & Feature Engineering

### Unstructured Text Modality (XLM-RoBERTa)
* Combines `symptoms`, `duration`, `description`, `comorbidities`, and `patient_query` into a standardized clinical narrative (`combined_text`) tokenized to a max sequence length of 128 tokens (`xlm-roberta-base`).

### Structured Tabular Modality (XGBoost)
* Extracts tabular risk features including `age_imputed`, `age_is_missing`, `duration_days_imputed` (natural language duration converted to decimal days), `duration_is_missing`, `duration_unit`, `symptom_count`, `comorbidity_count`, `has_comorbidity`, `text_length`, and `gender_clean`.

---

## 3. Model Architecture & Test Benchmark ($N = 236$)

The final architecture combines **70% XLM-RoBERTa** (text probability distribution) and **30% XGBoost** (structured probability distribution) via weighted soft-voting, followed by a **Deterministic Red-Flag Safety Interceptor** in production that escalates life-threatening symptom keywords (e.g., crushing chest pain, stroke signs, acute dyspnea, uncontrolled bleeding) to `HIGH` urgency.

| Model | Modality | Accuracy | Macro F1 | Weighted F1 | High Precision | High Recall | High F1 |
|---|---|:---:|:---:|:---:|:---:|:---:|:---:|
| Majority Baseline | Naive floor | 41.95% | 0.1970 | 0.2479 | 0.00% | 0.00% | 0.0000 |
| XGBoost (Structured) | Tabular demographics | 77.97% | 0.7661 | 0.7801 | 68.09% | 74.42% | 0.7111 |
| TF-IDF + LinearSVC | Classical n-gram NLP | 90.25% | 0.8876 | 0.9016 | 87.18% | 79.07% | 0.8293 |
| XLM-RoBERTa (Deep Text) | Transformer (`xlm-roberta-base`) | 83.90% | 0.8234 | 0.8366 | 69.81% | 86.05% | 0.7708 |
| **Final Ensemble (70:30)** | **70% XLM-R + 30% XGBoost** | **85.59%** | **0.8452** | **0.8537** | **77.08%** | **86.05%** | **0.8132** |

### High-Urgency One-vs-Rest Binary Analysis (Final 70:30 Ensemble)
* **True Positives (TP):** 37 | **True Negatives (TN):** 182 | **False Positives (FP):** 11 | **False Negatives (FN):** 6
* **Sensitivity (Recall):** 86.05% | **Specificity:** 94.30%
* **Precision (PPV):** 77.08% | **NPV:** 96.81% | **Binary Accuracy:** 92.80%

### McNemar's Paired Statistical Tests
* **Ensemble vs. XGBoost (Structured):** 23 corrected vs. 5 missed ($p = 0.000912$, significant at $\alpha = 0.05$).
* **Ensemble vs. TF-IDF + LinearSVC:** 6 vs. 17 ($p = 0.034690$, significant at $\alpha = 0.05$).
* **Ensemble vs. XLM-RoBERTa (Deep Text):** 4 cases corrected by XGBoost, 0 cases broken ($p = 0.125$).

---

## 4. Repository Structure

```text
onecall_m1/
├── MOdel_1.ipynb                    # Master training, benchmarking & evaluation notebook
├── MOdel_1_DeepText_Final.ipynb     # Standalone Deep Text (XLM-RoBERTa) notebook variant
├── result.py                        # Generates paper tables, McNemar's tests & 300 DPI plots
├── triage_inference_ensemble.py     # Multi-modal 70% XLM-R + 30% XGBoost inference engine
├── triage_inference_xlmr.py         # Standalone XLM-RoBERTa inference engine
├── triage_inference.py              # Lightweight CPU inference engine used by app.py
├── app.py                           # FastAPI REST service (/api/triage) + interactive Web UI
├── INTEGRATION_GUIDE.md             # Client integration guide (Python, JS, Flutter, cURL)
├── PROJECT_OVERVIEW.md              # This project overview document
├── content/
│   ├── onecall_syntech_clean.csv
│   ├── onecall_medical_symptom_triage_clean.csv
│   ├── onecall_model1_combined.csv
│   ├── onecall_model1_combined_no_severity.csv
│   └── onecall_model1_outputs/
│       ├── best_xlmr_weights.pt
│       ├── best_xgboost_model.joblib
│       ├── preprocessor.joblib
│       ├── final_metrics.csv
│       └── test_predictions.csv
└── model1_paper_results/            # Generated paper CSVs, evaluation_summary.json & PNG figures
```

---

## 5. Quick Usage

* **Run Multi-Modal Ensemble Inference (70% XLM-R + 30% XGBoost):**
  ```bash
  python triage_inference_ensemble.py
  ```
* **Run Standalone XLM-RoBERTa Inference:**
  ```bash
  python triage_inference_xlmr.py
  ```
* **Start the FastAPI Backend & Web Dashboard (`http://localhost:8000`):**
  ```bash
  python app.py
  ```
* **Regenerate Paper Tables & Figures (`model1_paper_results/`):**
  ```bash
  python result.py
  ```

> **Clinical Notice:** *Experimental ML model. Not clinically validated. Intended for research, demonstration, and decision-support only.*
