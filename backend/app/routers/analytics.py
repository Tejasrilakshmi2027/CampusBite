from fastapi import APIRouter,Depends,HTTPException
from ..database import get_db
from ..deps import require_roles,current_user
from ..utils import public_doc

router=APIRouter(prefix="/analytics",tags=["Analytics"])
@router.get("/restaurant")
async def restaurant_analytics(user=Depends(require_roles("restaurant"))):
    db=get_db(); rest=await db.restaurants.find_one({"owner_id":user["id"]})
    if not rest:raise HTTPException(404,"Restaurant profile not found")
    rid=str(rest["_id"])
    reservations=await db.reservations.find({"restaurant_id":rid}).to_list(length=10000)
    offers=await db.offers.find({"restaurant_id":rid}).to_list(length=1000)
    fulfilled=[x for x in reservations if x["status"]=="fulfilled"]
    return {"restaurant":rest["name"],"total_reservations":len(reservations),
      "fulfilled_reservations":len(fulfilled),"reserved_meals":sum(x["quantity"] for x in reservations if x["status"]=="reserved"),
      "fulfilled_meals":sum(x["quantity"] for x in fulfilled),
      "gross_fulfilled_value":sum(x["total_price"] for x in fulfilled),
      "active_offers":sum(1 for x in offers if x["status"]=="active"),
      "note":"Waste reduction is not estimated without actual prepared-versus-sold records."}

@router.get("/campus")
async def campus_analytics(user=Depends(require_roles("admin"))):
    db=get_db()
    return {"users":await db.users.count_documents({}),"restaurants":await db.restaurants.count_documents({}),
            "pending_restaurants":await db.restaurants.count_documents({"status":"pending"}),
            "offers":await db.offers.count_documents({"status":"active"}),
            "reservations":await db.reservations.count_documents({})}

@router.get("/forecast")
async def baseline_forecast(user=Depends(require_roles("restaurant"))):
    rest=await get_db().restaurants.find_one({"owner_id":user["id"]})
    if not rest:raise HTTPException(404,"Restaurant profile not found")
    pipeline=[{"$match":{"campus_id":rest["campus_id"],"status":"active"}},
      {"$group":{"_id":{"slot":"$meal_slot","category":"$category"},"intentions":{"$sum":1}}},
      {"$project":{"meal_slot":"$_id.slot","category":"$_id.category","intention_count":"$intentions"}}]
    cursor=await get_db().intentions.aggregate(pipeline); rows=[]
    async for row in cursor:
        if row["intention_count"]>=5: rows.append({"meal_slot":row["meal_slot"],"category":row["category"],
            "observed_intentions":row["intention_count"],"baseline_estimate":row["intention_count"],
            "method":"privacy-filtered intention count; not a trained model"})
    return {"forecast_type":"transparent_baseline","groups":rows,
            "caveat":"Intentions are not orders. Use fulfilled orders as ground truth before evaluating forecast accuracy."}
