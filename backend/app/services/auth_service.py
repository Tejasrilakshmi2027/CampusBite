from datetime import datetime, timezone

from bson import ObjectId
from pymongo.errors import DuplicateKeyError

from app.database import get_database
from app.core.security import (
    hash_password,
    verify_password,
    create_access_token
)


async def register_user(user_data):

    db = get_database()

    existing_user = await db.users.find_one({
        "email": user_data.email.lower()
    })

    if existing_user:
        raise ValueError("Email already registered")

    user_document = {
        "name": user_data.name,
        "email": user_data.email.lower(),
        "password_hash": hash_password(user_data.password),
        "role": user_data.role.value,
        "campus_id": user_data.campus_id,
        "created_at": datetime.now(timezone.utc),
        "is_active": True
    }

    try:
        result = await db.users.insert_one(user_document)

    except DuplicateKeyError:
        raise ValueError("Email already registered")

    user_document["_id"] = result.inserted_id

    return user_document


async def authenticate_user(email, password):

    db = get_database()

    user = await db.users.find_one({
        "email": email.lower()
    })

    if not user:
        return None

    if not verify_password(password, user["password_hash"]):
        return None

    if not user.get("is_active", False):
        return None

    return user


def create_user_token(user):

    return create_access_token({
        "sub": str(user["_id"]),
        "role": user["role"]
    })


def serialize_user(user):

    return {
        "id": str(user["_id"]),
        "name": user["name"],
        "email": user["email"],
        "role": user["role"],
        "campus_id": user.get("campus_id")
    }