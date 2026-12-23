import os

# Gunakan SQLite in-memory untuk pengujian otomatis yang cepat & terisolasi.
os.environ["DATABASE_URL"] = "sqlite://"
os.environ["JWT_SECRET"] = "kunci_uji_otomatis_tabungku_minimal_32_karakter"

import pytest  # noqa: E402
from fastapi.testclient import TestClient  # noqa: E402
from sqlalchemy import create_engine  # noqa: E402
from sqlalchemy.orm import sessionmaker  # noqa: E402
from sqlalchemy.pool import StaticPool  # noqa: E402

from app.database import Base, get_db  # noqa: E402
from app.main import app  # noqa: E402


@pytest.fixture
def client():
    engine = create_engine(
        "sqlite://",
        connect_args={"check_same_thread": False},
        poolclass=StaticPool,
    )
    Base.metadata.create_all(engine)
    TestingSession = sessionmaker(bind=engine, autoflush=False, expire_on_commit=False)

    def override_get_db():
        db = TestingSession()
        try:
            yield db
        finally:
            db.close()

    app.dependency_overrides[get_db] = override_get_db
    with TestClient(app) as c:
        yield c
    app.dependency_overrides.clear()
    engine.dispose()


def _register_and_login(client: TestClient, nama: str, email: str, password: str = "rahasia123") -> dict:
    r_reg = client.post(
        "/auth/register",
        json={"nama": nama, "email": email, "password": password},
    )
    assert r_reg.status_code == 201, r_reg.text
    r_log = client.post(
        "/auth/login",
        data={"username": email, "password": password},
    )
    assert r_log.status_code == 200, r_log.text
    token = r_log.json()["access_token"]
    return {"Authorization": f"Bearer {token}"}


def test_register_login_dan_validasi_galat_auth(client: TestClient):
    # Register akun pertama berhasil (201)
    headers = _register_and_login(client, "Rizqi Bagas", "rizqi@tabungku.id")

    # Email duplikat ditolak (409)
    dup = client.post(
        "/auth/register",
        json={"nama": "Rizqi 2", "email": "rizqi@tabungku.id", "password": "rahasia123"},
    )
    assert dup.status_code == 409

    # Password salah ditolak (401)
    wrong = client.post(
        "/auth/login",
        data={"username": "rizqi@tabungku.id", "password": "salahpassword"},
    )
    assert wrong.status_code == 401

    # Endpoint terproteksi tanpa token ditolak (401)
    unauth = client.get("/kegiatan")
    assert unauth.status_code == 401

    # Token rusak / palsu ditolak (401)
    tampered = client.get(
        "/users/me",
        headers={"Authorization": "Bearer token.palsu.rusak"},
    )
    assert tampered.status_code == 401

    # Token valid mengembalikan profil tanpa password_hash
    me = client.get("/users/me", headers=headers)
    assert me.status_code == 200
    assert me.json()["email"] == "rizqi@tabungku.id"
    assert "password_hash" not in me.json()


def test_crud_kegiatan_isolasi_pengguna_dan_laporan(client: TestClient):
    auth_rizqi = _register_and_login(client, "Rizqi", "rizqi@tabungku.id")
    auth_budi = _register_and_login(client, "Budi", "budi@contoh.id")

    # Rizqi menambah pemasukan & pengeluaran
    r1 = client.post(
        "/kegiatan",
        headers=auth_rizqi,
        json={
            "judul": "Menabung Uang Saku",
            "tanggal": "2026-11-14",
            "tipe": "pemasukan",
            "nominal": 100000,
            "selesai": True,
        },
    )
    assert r1.status_code == 201
    id_rizqi = r1.json()["id"]

    r2 = client.post(
        "/kegiatan",
        headers=auth_rizqi,
        json={
            "judul": "Beli Buku Kuliah",
            "tanggal": "2026-11-14",
            "tipe": "pengeluaran",
            "nominal": 35000,
            "kategori": "Belajar",
            "selesai": False,
        },
    )
    assert r2.status_code == 201

    # Budi tidak melihat kegiatan milik Rizqi (isolasi data per pengguna)
    daftar_budi = client.get("/kegiatan", headers=auth_budi)
    assert daftar_budi.status_code == 200
    assert daftar_budi.json() == []

    # Budi mencoba menghapus kegiatan Rizqi -> 404 (data Rizqi tetap aman)
    hapus_ilegal = client.delete(f"/kegiatan/{id_rizqi}", headers=auth_budi)
    assert hapus_ilegal.status_code == 404

    # Laporan harian Rizqi menghitung tabungan = 100000 - 35000 = 65000
    lap = client.get(
        "/laporan/harian",
        headers=auth_rizqi,
        params={"tanggal": "2026-11-14"},
    )
    assert lap.status_code == 200
    body_lap = lap.json()
    assert body_lap["jumlah_kegiatan"] == 2
    assert body_lap["pemasukan"] == 100000
    assert body_lap["pengeluaran"] == 35000
    assert body_lap["tabungan"] == 65000
