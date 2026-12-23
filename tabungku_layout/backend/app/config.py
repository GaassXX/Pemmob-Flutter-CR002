from pydantic_settings import BaseSettings


class Settings(BaseSettings):
    """Konfigurasi TabungKu Cloud API (Pertemuan 9 & 10)."""

    database_url: str = "mysql+pymysql://tabungku:rahasia_tabungku@localhost:3307/tabungku"
    jwt_secret: str = "tabungku_dev_secret_key_minimal_32_karakter_2026"
    jwt_algoritma: str = "HS256"
    access_token_menit: int = 60


settings = Settings()
