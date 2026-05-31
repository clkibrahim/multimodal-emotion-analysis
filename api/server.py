"""
Ses Duygu Analizi - FastAPI Backend
===================================
XLSR-Wav2Vec2 modelini kullanarak ses dosyalarından duygu tahmini yapar.
Flutter mobil uygulaması bu API'ye ses gönderir ve sonuç alır.

Başlatma:
    cd /home/ibrahim/Documents/bitirmeönemli
    source venv/bin/activate
    uvicorn api.server:app --host 0.0.0.0 --port 8000 --reload
"""

import os
import time
import tempfile
import numpy as np
import librosa
import torch
import torch.nn.functional as F
from fastapi import FastAPI, UploadFile, File, HTTPException
from fastapi.middleware.cors import CORSMiddleware
from transformers import Wav2Vec2ForSequenceClassification, AutoFeatureExtractor, AutoTokenizer, AutoModelForSequenceClassification
import whisper
import warnings

warnings.filterwarnings("ignore")

# ============================================================
# Sabit Değerler
# ============================================================
AUDIO_MODEL_DIR = os.path.join(os.path.dirname(os.path.dirname(__file__)), "model")
TEXT_MODEL_DIR = os.path.join(os.path.dirname(os.path.dirname(__file__)), "bert_emotion_model_ready")
ORNEKLEME_ORANI = 16000  # 16 kHz (Wav2Vec2 bunu bekler)
MAX_SURE_SN = 5          # Maksimum ses süresi (saniye)
MIN_SURE_SN = 0.5        # Minimum ses süresi (saniye)

# Duygu etiketleri (Türkçe karşılıkları)
ID2LABEL = {0: "ANG", 1: "HAP", 2: "NEU", 3: "SAD"}
LABEL_TR = {
    "ANG": "Öfkeli",
    "HAP": "Mutlu",
    "NEU": "Nötr",
    "SAD": "Üzgün",
}
LABEL_EMOJI = {
    "ANG": "😠",
    "HAP": "😊",
    "NEU": "😐",
    "SAD": "😢",
}

# ============================================================
# FastAPI Uygulaması
# ============================================================
app = FastAPI(
    title="Ses Duygu Analizi API",
    description="XLSR-Wav2Vec2 tabanlı ses duygu analizi servisi",
    version="1.0.0",
)

# CORS - Mobil uygulamanın erişebilmesi için tüm kaynaklara izin ver
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

# ============================================================
# Model Yükleme (Dinamik - 8GB RAM Koruması)
# ============================================================
print("⏳ API Başlatılıyor... Modeller RAM tasarrufu için istek geldiğinde yüklenecek.")
device = torch.device("cuda" if torch.cuda.is_available() else "cpu")
print(f"✅ Sunucu Hazır! (Cihaz: {device})")


# ============================================================
# Ses Ön-İşleme Fonksiyonu
# ============================================================
def preprocess_audio(audio_path: str) -> tuple[np.ndarray, float]:
    """
    Ses dosyasını modelin beklediği formata dönüştürür.
    
    Adımlar:
        1. Sesi 16kHz mono olarak yükle
        2. Sessizlikleri kırp (trim)
        3. Max 5 saniyeye sınırla
        4. Minimum süre kontrolü
    
    Returns:
        (ses_dizisi, süre_saniye)
    """
    # 1. Sesi yükle (her format desteklenir: wav, mp3, m4a, ogg...)
    ses, sr = librosa.load(audio_path, sr=ORNEKLEME_ORANI, mono=True)
    
    # 2. Sessizlikleri kırp (konuşmanın başı/sonu boşlukları at)
    ses_kirpilmis, _ = librosa.effects.trim(ses, top_db=25)
    
    # 3. Minimum süre kontrolü
    sure_sn = len(ses_kirpilmis) / ORNEKLEME_ORANI
    if sure_sn < MIN_SURE_SN:
        raise ValueError(
            f"Ses çok kısa ({sure_sn:.1f}sn). Lütfen en az {MIN_SURE_SN}sn konuşun."
        )
    
    # 4. Maksimum süreye sınırla
    max_ornek = int(MAX_SURE_SN * ORNEKLEME_ORANI)
    if len(ses_kirpilmis) > max_ornek:
        ses_kirpilmis = ses_kirpilmis[:max_ornek]
    
    sure_sn = len(ses_kirpilmis) / ORNEKLEME_ORANI
    return ses_kirpilmis, sure_sn


# ============================================================
# Tahmin Fonksiyonları (Dinamik Yükleme ile)
# ============================================================
import gc

def predict_audio_emotion(ses_dizisi: np.ndarray) -> tuple[str, dict]:
    """Wav2Vec2 modelini yükler, tahmini yapar ve RAM'den siler."""
    print("⏳ Wav2Vec2 Modeli yükleniyor...")
    model = Wav2Vec2ForSequenceClassification.from_pretrained(AUDIO_MODEL_DIR).to(device)
    model.eval()
    extractor = AutoFeatureExtractor.from_pretrained("facebook/wav2vec2-large-xlsr-53")
    
    inputs = extractor(ses_dizisi, sampling_rate=ORNEKLEME_ORANI, return_tensors="pt", padding=True)
    inputs = {k: v.to(device) for k, v in inputs.items()}
    
    with torch.no_grad():
        logits = model(**inputs).logits
    
    probs = F.softmax(logits, dim=-1).squeeze().cpu().numpy()
    
    probabilities = {}
    for idx, prob in enumerate(probs):
        code = ID2LABEL[idx]
        probabilities[code] = float(prob)
        
    predicted_code = max(probabilities, key=probabilities.get)
    
    # RAM'i temizle
    print("🧹 Wav2Vec2 RAM'den siliniyor...")
    del model
    del extractor
    del inputs
    gc.collect()
    
    return predicted_code, probabilities


def transcribe_audio(audio_path: str) -> str:
    """Whisper modelini yükler, sesi metne çevirir ve RAM'den siler."""
    print("⏳ Whisper Modeli yükleniyor...")
    w_model = whisper.load_model("small").to(device)
    
    result = w_model.transcribe(audio_path, language="tr")
    text = result["text"].strip()
    
    # RAM'i temizle
    print("🧹 Whisper RAM'den siliniyor...")
    del w_model
    gc.collect()
    
    return text


def predict_text_emotion(text: str) -> tuple[str, dict]:
    """BERTurk modelini yükler, duygu tahmini yapar ve RAM'den siler."""
    if not text or len(text.split()) < 2:
        return "NEU", {"ANG": 0.0, "HAP": 0.0, "NEU": 1.0, "SAD": 0.0}

    print("⏳ BERTurk Modeli yükleniyor...")
    tokenizer = AutoTokenizer.from_pretrained(TEXT_MODEL_DIR)
    model = AutoModelForSequenceClassification.from_pretrained(TEXT_MODEL_DIR).to(device)
    model.eval()

    inputs = tokenizer(text, return_tensors="pt", padding=True, truncation=True, max_length=64)
    inputs = {k: v.to(device) for k, v in inputs.items()}
    
    with torch.no_grad():
        logits = model(**inputs).logits
        
    probs = F.softmax(logits, dim=-1).squeeze().cpu().numpy()
    
    text_id_to_code = {0: "HAP", 1: "NEU", 2: "ANG", 3: "SAD"}
    
    probabilities = {}
    for idx, prob in enumerate(probs):
        code = text_id_to_code[idx]
        probabilities[code] = float(prob)
        
    predicted_code = max(probabilities, key=probabilities.get)
    
    # RAM'i temizle
    print("🧹 BERTurk RAM'den siliniyor...")
    del model
    del tokenizer
    del inputs
    gc.collect()
    
    return predicted_code, probabilities


def fuse_emotions(audio_probs: dict, text_probs: dict, text: str) -> dict:
    """Ses ve Metin olasılıklarını birleştirir (Late Fusion)."""
    # 1. Kural Tabanlı Fallback (Kısa veya anlamsız metin koruması)
    kelime_sayisi = len(text.split())
    if kelime_sayisi < 2:
        # Metin çok kısa, %100 sese güven
        final_probs = audio_probs.copy()
    else:
        # 2. Ağırlıklı Ortalama (%60 Ses, %40 Metin)
        alpha = 0.6
        final_probs = {}
        for code in ID2LABEL.values():
            final_probs[code] = (audio_probs.get(code, 0) * alpha) + (text_probs.get(code, 0) * (1 - alpha))
            
    # Normalize (toplamın 1 olması için)
    total = sum(final_probs.values())
    for code in final_probs:
        final_probs[code] /= total
        
    # En yüksek çıkanı bul
    final_emotion_code = max(final_probs, key=final_probs.get)
    
    # Frontend'in beklediği formata çevir
    formatted_probs = {}
    for code, prob in final_probs.items():
        tr_name = LABEL_TR[code]
        formatted_probs[tr_name] = round(prob * 100, 1)
        
    return {
        "emotion": final_emotion_code,
        "emotion_tr": LABEL_TR[final_emotion_code],
        "emoji": LABEL_EMOJI[final_emotion_code],
        "confidence": round(final_probs[final_emotion_code] * 100, 1),
        "probabilities": formatted_probs,
    }

# ============================================================
# API Endpoint'leri
# ============================================================
@app.get("/")
async def root():
    """Sunucu durumu kontrolü"""
    return {
        "status": "active",
        "message": "Ses Duygu Analizi API çalışıyor",
        "model": "XLSR-Wav2Vec2",
        "classes": list(LABEL_TR.values()),
    }


@app.post("/predict")
async def predict(file: UploadFile = File(...)):
    """
    Ses dosyasından duygu tahmini yapar.
    
    - **file**: Ses dosyası (wav, mp3, m4a, ogg, webm desteklenir)
    
    Dönen JSON:
    ```json
    {
        "emotion": "ANG",
        "emotion_tr": "Öfkeli",
        "emoji": "😠",
        "confidence": 82.3,
        "probabilities": {"Öfkeli": 82.3, "Mutlu": 8.1, "Nötr": 5.8, "Üzgün": 3.8},
        "audio_duration": 3.2,
        "processing_time": 1.4
    }
    ```
    """
    start_time = time.time()
    
    # Dosyayı geçici bir konuma kaydet
    suffix = os.path.splitext(file.filename or "audio.wav")[1] or ".wav"
    
    try:
        with tempfile.NamedTemporaryFile(delete=False, suffix=suffix) as tmp:
            content = await file.read()
            tmp.write(content)
            tmp_path = tmp.name
        
        # 1. Ses Ön-işleme
        ses_dizisi, audio_duration = preprocess_audio(tmp_path)
        
        # 2. Ses Duygusu (Kanal 1)
        audio_emotion_code, audio_probs = predict_audio_emotion(ses_dizisi)
        
        # 3. Sesten Metne Transkripsiyon
        transcription = transcribe_audio(tmp_path)
        
        # 4. Metin Duygusu (Kanal 2)
        text_emotion_code, text_probs = predict_text_emotion(transcription)
        
        # 5. Füzyon (Ağırlıklı Birleştirme)
        result = fuse_emotions(audio_probs, text_probs, transcription)
        
        # Ek detayları da JSON'a ekleyelim
        processing_time = round(time.time() - start_time, 2)
        result["audio_duration"] = round(audio_duration, 2)
        result["processing_time"] = processing_time
        result["transcription"] = transcription
        result["audio_emotion"] = audio_emotion_code
        result["text_emotion"] = text_emotion_code
        
        return result
        
    except ValueError as e:
        raise HTTPException(status_code=400, detail=str(e))
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Ses işlenirken hata oluştu: {str(e)}")
    finally:
        # Geçici dosyayı temizle
        if os.path.exists(tmp_path):
            os.unlink(tmp_path)


@app.get("/health")
async def health_check():
    """Sağlık kontrolü"""
    return {
        "status": "healthy",
        "message": "API çalışıyor, modeller istek geldikçe yüklenecek."
    }
