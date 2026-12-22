from fastapi import Depends, HTTPException
from fastapi.security import HTTPBearer, HTTPAuthorizationCredentials
from bson import ObjectId
import jwt
from .config import settings
from .database import get_db

bearer = HTTPBearer(auto_error=True)

async def current_user(credentials: HTTPAuthorizationCredentials = Depends(bearer)):
    try:
        payload = jwt.decode(credentials.credentials, settings.jwt_secret, algorithms=[settings.jwt_algorithm])
        user_id = payload.get("sub")
        if not user_id or not ObjectId.is_valid(user_id):
            raise ValueError("invalid subject")
        user = await get_db().users.find_one({"_id": ObjectId(user_id), "is_active": True})
        if not user:
            raise ValueError("inactive user")
        user["id"] = str(user.pop("_id"))
        return user
    except Exception:
        raise HTTPException(status_code=401, detail="Invalid or expired access token")

def require_roles(*roles):
    async def guard(user=Depends(current_user)):
        if user.get("role") not in roles:
            raise HTTPException(status_code=403, detail="You do not have permission for this action")
        return user
    return guard
