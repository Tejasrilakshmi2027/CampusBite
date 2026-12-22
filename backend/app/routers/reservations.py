from datetime import datetime
from fastapi import APIRouter,Depends,HTTPException
from pydantic import BaseModel,Field
from pymongo import ReturnDocument
from ..database import get_db
from ..deps import require_roles
from ..utils import oid,public_doc

router=APIRouter(prefix="/reservations",tags=["Reservations"])
class ReserveIn(BaseModel):
    offer_id:str
    quantity:int=Field(default=1,ge=1,le=20)

@router.post("")
async def reserve(data:ReserveIn,user=Depends(require_roles("student"))):
    db=get_db()
    offer=await db.offers.find_one_and_update(
        {"_id":oid(data.offer_id),"status":"active","campus_id":user.get("campus_id"),"remaining_quantity":{"$gte":data.quantity}},
        {"$inc":{"remaining_quantity":-data.quantity}},return_document=ReturnDocument.AFTER)
    if not offer:raise HTTPException(409,"Offer unavailable or insufficient quantity")
    doc={"student_id":user["id"],"offer_id":data.offer_id,"restaurant_id":offer["restaurant_id"],
         "campus_id":offer["campus_id"],"quantity":data.quantity,"unit_price":offer["price"],
         "total_price":offer["price"]*data.quantity,"status":"reserved","created_at":datetime.utcnow()}
    result=await db.reservations.insert_one(doc)
    return public_doc(await db.reservations.find_one({"_id":result.inserted_id}))

@router.get("/mine")
async def mine(user=Depends(require_roles("student"))):
    docs=await get_db().reservations.find({"student_id":user["id"]}).sort("created_at",-1).to_list(length=200)
    return [public_doc(x) for x in docs]

@router.get("/restaurant")
async def restaurant_reservations(user=Depends(require_roles("restaurant"))):
    rest=await get_db().restaurants.find_one({"owner_id":user["id"]})
    if not rest:return []
    docs=await get_db().reservations.find({"restaurant_id":str(rest["_id"])}).sort("created_at",-1).to_list(length=300)
    return [public_doc(x) for x in docs]

@router.patch("/{reservation_id}/status")
async def update_status(reservation_id:str,data:dict,user=Depends(require_roles("restaurant"))):
    if data.get("status") not in {"fulfilled","cancelled"}:raise HTTPException(400,"Status must be fulfilled or cancelled")
    rest=await get_db().restaurants.find_one({"owner_id":user["id"]})
    result=await get_db().reservations.update_one({"_id":oid(reservation_id),"restaurant_id":str(rest["_id"]),"status":"reserved"},
        {"$set":{"status":data["status"],"updated_at":datetime.utcnow()}})
    if not result.modified_count:raise HTTPException(404,"Active reservation not found")
    return {"message":f"Reservation {data['status']}"}
