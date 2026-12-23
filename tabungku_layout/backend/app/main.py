from contextlib import asynccontextmanager

from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware

from .config import settings
from .database import Base, engine
from .routers import auth, health, kegiatan, laporan


@asynccontextmanager
async def lifespan(_: FastAPI):
    # Jika dijalankan lokal memakai SQLite (tanpa Docker/Alembic), buat tabel otomatis.
    if settings.database_url.startswith("sqlite"):
        Base.metadata.create_all(bind=engine)
    yield


app = FastAPI(
    title="TabungKu Cloud API",
    description="REST API Berautentikasi JWT untuk Aplikasi TabungKu Mobile (Pertemuan 9 & 10)",
    version="1.0.0",
    lifespan=lifespan,
)

# Izinkan akses dari Flutter Web, Desktop, maupun Emulator saat pengembangan.
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
    expose_headers=["X-Total-Count"],
)

app.include_router(health.router)
app.include_router(auth.router)
app.include_router(kegiatan.router)
app.include_router(laporan.router)


@app.get("/", tags=["health"])
def beranda():
    return {"pesan": "Selamat datang di TabungKu Cloud API. Dokumentasi: /docs"}
