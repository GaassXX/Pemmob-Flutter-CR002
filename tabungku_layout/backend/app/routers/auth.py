from typing import Annotated

from fastapi import APIRouter, Depends, HTTPException, status
from fastapi.security import OAuth2PasswordRequestForm
from sqlalchemy import select

from ..deps import DbSession, UserAktif
from ..models import User
from ..schemas import Token, UserCreate, UserOut, UserUpdate
from ..security import buat_access_token, cek_password, hash_password

router = APIRouter(tags=["auth"])


@router.post("/auth/register", response_model=UserOut, status_code=status.HTTP_201_CREATED)
def register(data: UserCreate, db: DbSession):
    email = data.email.lower().strip()
    if db.scalar(select(User).where(User.email == email)):
        raise HTTPException(status.HTTP_409_CONFLICT, "Email sudah terdaftar")

    user = User(
        nama=data.nama.strip(),
        email=email,
        password_hash=hash_password(data.password),
    )
    db.add(user)
    db.commit()
    db.refresh(user)
    return user


@router.post("/auth/login", response_model=Token)
def login(form: Annotated[OAuth2PasswordRequestForm, Depends()], db: DbSession):
    """Login menggunakan OAuth2 form `username` (berisi email) dan `password`."""
    user = db.scalar(select(User).where(User.email == form.username.lower().strip()))
    if user is None or not cek_password(form.password, user.password_hash):
        raise HTTPException(
            status.HTTP_401_UNAUTHORIZED,
            "Email atau password salah",
            headers={"WWW-Authenticate": "Bearer"},
        )
    if not user.aktif:
        raise HTTPException(status.HTTP_403_FORBIDDEN, "Akun dinonaktifkan oleh admin")

    return Token(access_token=buat_access_token(user.id))


@router.get("/users/me", response_model=UserOut)
def profil_saya(user: UserAktif):
    return user


@router.patch("/users/me", response_model=UserOut)
def ubah_profil_saya(data: UserUpdate, db: DbSession, user: UserAktif):
    if data.nama is not None:
        nama_bersih = data.nama.strip()
        if not nama_bersih:
            raise HTTPException(status.HTTP_422_UNPROCESSABLE_ENTITY, "Nama wajib diisi")
        user.nama = nama_bersih
    if data.target_harian is not None:
        user.target_harian = data.target_harian
    db.commit()
    db.refresh(user)
    return user
