"""Skrip pengisi data akun demo TabungKu Cloud.

Jalankan di dalam container Docker:
  docker compose exec api python -m scripts.seed_demo
atau secara lokal:
  python -m scripts.seed_demo
"""

from datetime import date, timedelta

from sqlalchemy import select

from app.database import Base, SessionLocal, engine
from app.config import settings
from app.models import Kegiatan, Tipe, User
from app.security import hash_password


def main() -> None:
    if settings.database_url.startswith("sqlite"):
        Base.metadata.create_all(bind=engine)

    hari_ini = date.today()
    kemarin = hari_ini - timedelta(days=1)

    with SessionLocal() as db:
        rizqi = db.scalar(select(User).where(User.email == "rizqi@tabungku.id"))
        if rizqi is None:
            rizqi = User(
                nama="Rizqi Bagas Wicaksono",
                email="rizqi@tabungku.id",
                password_hash=hash_password("rahasia123"),
                target_harian=50000,
                aktif=True,
            )
            db.add(rizqi)
            db.flush()

            contoh_kegiatan = [
                Kegiatan(
                    user_id=rizqi.id,
                    judul="Menabung Uang Saku Harian",
                    tanggal=hari_ini,
                    selesai=True,
                    tipe=Tipe.pemasukan,
                    nominal=75000,
                    kategori="-",
                ),
                Kegiatan(
                    user_id=rizqi.id,
                    judul="Makan Siang di Kantin Kampus",
                    tanggal=hari_ini,
                    selesai=True,
                    tipe=Tipe.pengeluaran,
                    nominal=20000,
                    kategori="Makan",
                ),
                Kegiatan(
                    user_id=rizqi.id,
                    judul="Beli Modul & Buku Referensi Flutter",
                    tanggal=hari_ini,
                    selesai=False,
                    tipe=Tipe.pengeluaran,
                    nominal=15000,
                    kategori="Belajar",
                ),
                Kegiatan(
                    user_id=rizqi.id,
                    judul="Review Materi REST API & JWT",
                    tanggal=hari_ini,
                    selesai=False,
                    tipe=Tipe.tanpa,
                    nominal=0,
                    kategori="-",
                ),
                Kegiatan(
                    user_id=rizqi.id,
                    judul="Bonus Freelance UI Mobile",
                    tanggal=kemarin,
                    selesai=True,
                    tipe=Tipe.pemasukan,
                    nominal=150000,
                    kategori="-",
                ),
                Kegiatan(
                    user_id=rizqi.id,
                    judul="Ongkos Transportasi Kampus",
                    tanggal=kemarin,
                    selesai=True,
                    tipe=Tipe.pengeluaran,
                    nominal=25000,
                    kategori="Transport",
                ),
            ]
            db.add_all(contoh_kegiatan)

        budi = db.scalar(select(User).where(User.email == "budi@contoh.id"))
        if budi is None:
            budi = User(
                nama="Budi Santoso",
                email="budi@contoh.id",
                password_hash=hash_password("rahasia123"),
                target_harian=25000,
                aktif=True,
            )
            db.add(budi)

        db.commit()
    print("Seed demo berhasil: rizqi@tabungku.id / rahasia123 & budi@contoh.id / rahasia123")


if __name__ == "__main__":
    main()
