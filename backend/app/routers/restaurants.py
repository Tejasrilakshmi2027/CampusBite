from datetime import datetime
from fastapi import APIRouter, Depends, HTTPException
from pydantic import BaseModel, Field
from ..database import get_db
from ..deps import current_user, require_roles
from ..utils import public_doc, oid, audit

router = APIRouter(prefix="/restaurants", tags=["Restaurants"])
class RestaurantIn(BaseModel):
    name: str = Field(min_length=2, max_length=100)
    description: str = Field(default="", max_length=500)
    campus_id: str = Field(min_length=2, max_length=80)
    address: str = Field(min_length=4, max_length=200)
    cuisine: list[str] = []

@router.post("")
async def create_restaurant(data: RestaurantIn, user=Depends(require_roles("restaurant"))):
    db=get_db()
    if await db.restaurants.find_one({"owner_id":user["id"]}): raise HTTPException(409,"Restaurant profile already exists")
    doc={**data.model_dump(),"owner_id":user["id"],"status":"pending","created_at":datetime.utcnow()}
    result=await db.restaurants.insert_one(doc)
    await audit(db,user,"restaurant.created","restaurant",result.inserted_id)
    return public_doc(await db.restaurants.find_one({"_id":result.inserted_id}))

@router.get("/mine")
async def mine(user=Depends(require_roles("restaurant"))):
    doc=await get_db().restaurants.find_one({"owner_id":user["id"]})
    return public_doc(doc) if doc else None

@router.get("")
async def list_restaurants(campus_id: str | None = None, user=Depends(current_user)):
    query={"status":"approved"}
    query["campus_id"]=campus_id or user.get("campus_id")
    docs=await get_db().restaurants.find(query).to_list(length=100)
    return [public_doc(x) for x in docs]

@router.patch("/mine")
async def update_mine(data: dict, user=Depends(require_roles("restaurant"))):
    allowed={"name","description","address","cuisine"}
    patch={k:v for k,v in data.items() if k in allowed}
    if not patch: raise HTTPException(400,"No editable fields supplied")
    result=await get_db().restaurants.update_one({"owner_id":user["id"]},{"$set":{**patch,"updated_at":datetime.utcnow()}})
    if not result.matched_count: raise HTTPException(404,"Create your restaurant profile first")
    return public_doc(await get_db().restaurants.find_one({"owner_id":user["id"]}))
