from pydantic import BaseModel
from typing import Dict

class PredictionResponse(BaseModel):
    transcription: str
    acousticProbs: Dict[str, float]
    semanticProbs: Dict[str, float]
