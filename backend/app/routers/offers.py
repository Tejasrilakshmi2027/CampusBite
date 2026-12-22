from datetime import datetime, date
from fastapi import APIRouter, Depends, HTTPException
from pydantic import BaseModel, Field
from ..database import get_db
from ..deps import current_user, require_roles
from ..utils import oid, public_doc

router=APIRouter(prefix="/offers",tags=["Offers"])
class OfferIn(BaseModel):
    title:str=Field(min_length=3,max_length=100)
    description:str=Field(default="",max_length=500)
    price:int=Field(ge=1,le=5000)
    original_price:int|None=None
    category:str=Field(min_length=2,max_length=60)
    meal_slot:str
    available_quantity:int=Field(ge=1,le=10000)
    valid_date:date

@router.post("")
async def create_offer(data:OfferIn,user=Depends(require_roles("restaurant"))):
    db=get_db(); restaurant=await db.restaurants.find_one({"owner_id":user["id"],"status":"approved"})
    if not restaurant: raise HTTPException(403,"Restaurant must be approved before publishing offers")
    if data.valid_date<date.today(): raise HTTPException(400,"Offer date cannot be in the past")
    if data.original_price is not None and data.price>data.original_price: raise HTTPException(400,"Offer price cannot exceed original price")
    doc={**data.model_dump(),"valid_date":data.valid_date.isoformat(),"restaurant_id":str(restaurant["_id"]),
         "campus_id":restaurant["campus_id"],"status":"active","remaining_quantity":data.available_quantity,
         "created_at":datetime.utcnow()}
    result=await db.offers.insert_one(doc)
    return public_doc(await db.offers.find_one({"_id":result.inserted_id}))

@router.get("")
async def list_offers(campus_id:str|None=None,user=Depends(current_user)):
    query={"status":"active","valid_date":{"$gte":date.today().isoformat()}}
    query["campus_id"]=campus_id or user.get("campus_id")
    docs=await get_db().offers.find(query).sort("valid_date",1).to_list(length=200)
    return [public_doc(x) for x in docs]

@router.get("/mine")
async def my_offers(user=Depends(require_roles("restaurant"))):
    restaurant=await get_db().restaurants.find_one({"owner_id":user["id"]})
    if not restaurant:return []
    docs=await get_db().offers.find({"restaurant_id":str(restaurant["_id"])}).sort("created_at",-1).to_list(length=200)
    return [public_doc(x) for x in docs]

@router.patch("/{offer_id}")
async def edit_offer(offer_id:str,data:dict,user=Depends(require_roles("restaurant"))):
    restaurant=await get_db().restaurants.find_one({"owner_id":user["id"]})
    if not restaurant: raise HTTPException(404,"Restaurant profile not found")
    allowed={"title","description","price","original_price","available_quantity","remaining_quantity","status"}
    patch={k:v for k,v in data.items() if k in allowed}
    result=await get_db().offers.update_one({"_id":oid(offer_id),"restaurant_id":str(restaurant["_id"])},{"$set":patch})
    if not result.matched_count:raise HTTPException(404,"Offer not found")
    return public_doc(await get_db().offers.find_one({"_id":oid(offer_id)}))
