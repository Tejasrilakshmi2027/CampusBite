from datetime import datetime
from fastapi import APIRouter, HTTPException, Depends
from pydantic import BaseModel, EmailStr, Field
from bson import ObjectId
from ..database import get_db
from ..security import hash_password, verify_password, create_token
from ..deps import current_user
from ..utils import public_doc

router = APIRouter(prefix="/auth", tags=["Authentication"])

class RegisterIn(BaseModel):
    name: str = Field(min_length=2, max_length=80)
    email: EmailStr
    password: str = Field(min_length=8, max_length=128)
    role: str = "student"
    campus_id: str = Field(min_length=2, max_length=80)

class LoginIn(BaseModel):
    email: EmailStr
    password: str

@router.post("/register")
async def register(data: RegisterIn):
    if data.role not in ("student", "restaurant"):
        raise HTTPException(400, "Public registration is limited to student and restaurant roles")
    db = get_db()
    if await db.users.find_one({"email": data.email.lower()}):
        raise HTTPException(409, "Email is already registered")
    user = {"name": data.name.strip(), "email": data.email.lower(),
            "password_hash": hash_password(data.password), "role": data.role,
            "campus_id": data.campus_id.strip(), "is_active": True,
            "created_at": datetime.utcnow()}
    result = await db.users.insert_one(user)
    user["id"] = str(result.inserted_id)
    user.pop("_id", None)
    user.pop("password_hash", None)
    return {"user": user, "message": "Account created. Restaurant accounts require approval before publishing offers."}

@router.post("/login")
async def login(data: LoginIn):
    user = await get_db().users.find_one({"email": data.email.lower()})
    if not user or not verify_password(data.password, user["password_hash"]):
        raise HTTPException(401, "Incorrect email or password")
    if not user.get("is_active", True):
        raise HTTPException(403, "Account is disabled")
    return {"access_token": create_token(str(user["_id"]), user["role"]),
            "token_type": "bearer", "user": {"id": str(user["_id"]), "name": user["name"],
            "email": user["email"], "role": user["role"], "campus_id": user.get("campus_id")}}

@router.get("/me")
async def me(user=Depends(current_user)):
    user.pop("password_hash", None)
    return user
