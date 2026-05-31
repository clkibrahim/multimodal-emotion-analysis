import gc
import torch
import librosa
import warnings
import torch.nn.functional as F

warnings.filterwarnings("ignore")

# Modellerin bulunduğu klasörler
AUDIO_MODEL_DIR = "./model/akustik"
TEXT_MODEL_DIR = "./model/semantik"
STT_MODEL_PATH = "./model/stt/medium.pt"

# Sınıf eşleşmeleri (Eğitim sırasındaki etiketler)
# Her iki modelden de dönen index'i ortak Mutlu, Nötr, Öfkeli, Üzgün yapılarına çeviriyoruz.
audio_id2label = {0: "Öfkeli", 1: "Mutlu", 2: "Nötr", 3: "Üzgün"}
text_id2label = {0: "Mutlu", 1: "Nötr", 2: "Öfkeli", 3: "Üzgün"}

def analyze_audio_channel(audio_path: str) -> dict:
    print("\n--- [AKUSTİK] XLSR Modeli Yükleniyor ---")
    from transformers import Wav2Vec2ForSequenceClassification, AutoFeatureExtractor
    
    model = Wav2Vec2ForSequenceClassification.from_pretrained(AUDIO_MODEL_DIR)
    extractor = AutoFeatureExtractor.from_pretrained("facebook/wav2vec2-large-xlsr-53")
    
    # 8GB RAM'i aşmamak ve stabilite için CPU tercih ediyoruz
    device = torch.device("cpu")
    model.to(device)
    model.eval()
    
    # Sesi İşle
    audio_data, _ = librosa.load(audio_path, sr=16000)
    inputs = extractor(audio_data, sampling_rate=16000, return_tensors="pt", padding=True)
    inputs = {k: v.to(device) for k, v in inputs.items()}
    
    # Tahmin Et (Softmax ile 4 duygunun yüzdesini al)
    with torch.no_grad():
        logits = model(**inputs).logits
        
    probs = F.softmax(logits, dim=-1)[0].tolist()
    
    result_probs = {
        audio_id2label[0]: round(probs[0] * 100, 2),
        audio_id2label[1]: round(probs[1] * 100, 2),
        audio_id2label[2]: round(probs[2] * 100, 2),
        audio_id2label[3]: round(probs[3] * 100, 2),
    }
    
    print("📊 Akustik Kanal Sonuçları:")
    for k, v in result_probs.items():
        print(f"   - {k}: %{v}")
    
    # Belleği Temizle (RAM'den at)
    print("🧹 XLSR modeli RAM'den siliniyor...")
    del model
    del extractor
    del inputs
    gc.collect()
    
    return result_probs


def analyze_text_channel(audio_path: str):
    print("\n--- [SEMANTİK] Whisper (STT) Modeli Yükleniyor ---")
    import whisper
    stt_model = whisper.load_model(STT_MODEL_PATH)
    
    # Sesi Metne Çevir
    result = stt_model.transcribe(audio_path, language="tr")
    transcription = result["text"].strip()
    
    # Belleği Temizle
    print("🧹 Whisper modeli RAM'den siliniyor...")
    del stt_model
    gc.collect()
    
    if not transcription:
        # Metin yoksa hepsi %0
        return "[Metin algılanamadı]", {"Mutlu": 0.0, "Nötr": 0.0, "Öfkeli": 0.0, "Üzgün": 0.0}

    print(f"📝 Transkript: \"{transcription}\"")

    # BERTurk Modelini Yükle
    print("\n--- [SEMANTİK] BERTurk Modeli Yükleniyor ---")
    from transformers import AutoTokenizer, AutoModelForSequenceClassification
    
    bert_tokenizer = AutoTokenizer.from_pretrained(TEXT_MODEL_DIR)
    bert_model = AutoModelForSequenceClassification.from_pretrained(TEXT_MODEL_DIR)
    
    device = torch.device("cpu")
    bert_model.to(device)
    bert_model.eval()
    
    # Metin Duygusunu Analiz Et
    inputs = bert_tokenizer(transcription, return_tensors="pt", padding=True, truncation=True, max_length=64)
    inputs = {k: v.to(device) for k, v in inputs.items()}
    
    with torch.no_grad():
        logits = bert_model(**inputs).logits
        
    probs = F.softmax(logits, dim=-1)[0].tolist()
    
    result_probs = {
        text_id2label[0]: round(probs[0] * 100, 2),
        text_id2label[1]: round(probs[1] * 100, 2),
        text_id2label[2]: round(probs[2] * 100, 2),
        text_id2label[3]: round(probs[3] * 100, 2),
    }
    
    print("📊 Semantik Kanal Sonuçları:")
    for k, v in result_probs.items():
        print(f"   - {k}: %{v}")
    
    # Belleği Temizle
    print("🧹 BERTurk modeli RAM'den siliniyor...")
    del bert_model
    del bert_tokenizer
    del inputs
    gc.collect()
    
    return transcription, result_probs
