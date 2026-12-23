from datetime import datetime

from fastapi import APIRouter
from fastapi.responses import JSONResponse
from sqlalchemy import text
from sqlalchemy.exc import SQLAlchemyError

from ..config import settings
from ..database import engine

router = APIRouter(tags=["health"])


@router.get("/health")
def health():
    """Status API sekaligus koneksi database (503 bila database mati)."""
    waktu = datetime.now().isoformat(timespec="seconds")
    is_sqlite = settings.database_url.startswith("sqlite")
    query_versi = "SELECT sqlite_version()" if is_sqlite else "SELECT VERSION()"
    try:
        with engine.connect() as conn:
            versi = conn.execute(text(query_versi)).scalar_one()
    except SQLAlchemyError as e:
        return JSONResponse(
            status_code=503,
            content={
                "status": "error",
                "waktu_server": waktu,
                "database": "error",
                "detail": str(e.__cause__ or e).splitlines()[0],
            },
        )
    label_versi = f"SQLite {versi}" if is_sqlite else str(versi)
    return {
        "status": "ok",
        "waktu_server": waktu,
        "database": "ok",
        "mysql_version": label_versi,
    }
