from datetime import datetime
from fastapi import APIRouter,Depends,HTTPException
from ..database import get_db
from ..deps import require_roles
from ..utils import oid,audit,public_doc

router=APIRouter(prefix="/admin",tags=["Administration"])
@router.get("/dashboard")
async def dashboard(user=Depends(require_roles("admin"))):
    db=get_db()
    return {"users":await db.users.count_documents({}),"restaurants_total":await db.restaurants.count_documents({}),
      "restaurants_pending":await db.restaurants.count_documents({"status":"pending"}),
      "offers_active":await db.offers.count_documents({"status":"active"}),
      "reservations":await db.reservations.count_documents({})}

@router.get("/restaurants/pending")
async def pending(user=Depends(require_roles("admin"))):
    docs=await get_db().restaurants.find({"status":"pending"}).to_list(length=200)
    return [public_doc(x) for x in docs]

@router.patch("/restaurants/{restaurant_id}/decision")
async def decision(restaurant_id:str,data:dict,user=Depends(require_roles("admin"))):
    status=data.get("status")
    if status not in {"approved","rejected","suspended"}:raise HTTPException(400,"Invalid decision")
    db=get_db(); result=await db.restaurants.update_one({"_id":oid(restaurant_id)},{"$set":{"status":status,"reviewed_at":datetime.utcnow(),"reviewed_by":user["id"]}})
    if not result.matched_count:raise HTTPException(404,"Restaurant not found")
    await audit(db,user,f"restaurant.{status}","restaurant",restaurant_id)
    return {"message":f"Restaurant {status}"}

@router.get("/audit-logs")
async def logs(user=Depends(require_roles("admin"))):
    docs=await get_db().audit_logs.find().sort("created_at",-1).to_list(length=300)
    return [public_doc(x) for x in docs]

@router.get("/users")
async def users(user=Depends(require_roles("admin"))):
    docs=await get_db().users.find({},{"password_hash":0}).sort("created_at",-1).to_list(length=500)
    return [public_doc(x) for x in docs]
