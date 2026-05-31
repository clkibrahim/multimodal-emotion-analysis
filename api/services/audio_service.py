import os
import tempfile
import shutil
from fastapi import UploadFile

def save_upload_file_tmp(upload_file: UploadFile) -> str:
    """
    Saves the uploaded file to a temporary location and returns the file path.
    """
    try:
        suffix = os.path.splitext(upload_file.filename)[1]
        fd, path = tempfile.mkstemp(suffix=suffix)
        with os.fdopen(fd, 'wb') as f:
            shutil.copyfileobj(upload_file.file, f)
        return path
    finally:
        upload_file.file.close()
