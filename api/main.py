from fastapi import FastAPI, UploadFile, File, HTTPException
from fastapi.middleware.cors import CORSMiddleware
import os

from api.schemas import PredictionResponse
from api.services.audio_service import save_upload_file_tmp
from api.services.ml_pipeline import analyze_audio_channel, analyze_text_channel

app = FastAPI(title="Emotion Analysis API", version="1.0.0")

# CORS yapılandırması (Flutter'dan istek atabilmek için gerekli)
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

@app.get("/")
async def root():
    return {"message": "Ses Verisinden Duygu Analizi API Çalışıyor!"}

from fastapi.responses import StreamingResponse
import json
import asyncio

@app.post("/predict")
async def predict_emotion(audio_file: UploadFile = File(...)):
    """
    Kullanıcıdan gelen sesi alır, sırayla modelleri (XLSR -> Whisper -> BERTurk) 
    RAM'e yükleyip boşaltarak analiz eder ve sonucu 4 duygunun dağılımı olarak canlı yayınlar (SSE).
    """
    if not audio_file.filename:
        raise HTTPException(status_code=400, detail="Dosya gönderilmedi.")
        
    async def generate_steps():
        temp_path = None
        try:
            # Sesi geçici olarak diske kaydet
            temp_path = save_upload_file_tmp(audio_file)
            
            # 1. Aşama Sinyali — Ses alındı
            yield json.dumps({"step": 1, "message": "Ses alındı"}) + "\n"
            
            # 2. Aşama — Akustik Analiz (ayrı thread'de çalıştır ki yield bloklanmasın)
            yield json.dumps({"step": 2, "message": "Ses tonu analiz ediliyor..."}) + "\n"
            acoustic_probs = await asyncio.to_thread(analyze_audio_channel, temp_path)
            
            # 3. Aşama — Semantik Analiz (Whisper + BERTurk)
            yield json.dumps({"step": 3, "message": "Konuşma metne çevriliyor..."}) + "\n"
            transcription, semantic_probs = await asyncio.to_thread(analyze_text_channel, temp_path)
            
            # 4. Aşama — Final sonucu
            yield json.dumps({"step": 4, "message": "Sonuçlar birleştiriliyor..."}) + "\n"
            
            # Final Sonucu Yolla
            final_result = {
                "step": 5,
                "done": True,
                "transcription": transcription,
                "acousticProbs": acoustic_probs,
                "semanticProbs": semantic_probs
            }
            yield json.dumps(final_result) + "\n"
            
        except Exception as e:
            print(f"API Hatası: {str(e)}")
            yield json.dumps({"error": str(e)}) + "\n"
        finally:
            # Sunucuda gereksiz yer kaplamaması için geçici ses dosyasını sil
            if temp_path and os.path.exists(temp_path):
                os.remove(temp_path)

    return StreamingResponse(generate_steps(), media_type="application/x-ndjson")

if __name__ == "__main__":
    import uvicorn
    # Python ile doğrudan çalıştırılabilmesi için (python -m api.main)
    uvicorn.run("api.main:app", host="0.0.0.0", port=8000, reload=True)
