from datetime import datetime, date
from fastapi import APIRouter, Depends, HTTPException, Query
from ..database import get_db
from ..deps import current_user, require_roles
from ..utils import oid, public_doc
from ..schemas.intention import IntentionIn

router = APIRouter(prefix="/intentions", tags=["Meal intentions"])

@router.post("")
async def upsert_intention(data: IntentionIn, user=Depends(require_roles("student"))):
    db = get_db()
    key = {"student_id": user["id"], "meal_date": data.meal_date.isoformat(), "meal_slot": data.meal_slot}
    update = {**data.model_dump(), "meal_date": data.meal_date.isoformat(),
              "updated_at": datetime.utcnow(), "status": "active", "campus_id": user["campus_id"]}
    await db.intentions.update_one(key, {"$set": update, "$setOnInsert": {"created_at": datetime.utcnow()}}, upsert=True)
    doc = await db.intentions.find_one(key)
    return public_doc(doc)

@router.get("/mine")
async def mine(user=Depends(require_roles("student"))):
    db = get_db()
    docs = await db.intentions.find({"student_id": user["id"]}).sort("meal_date", 1).to_list(length=200)
    return [public_doc(x) for x in docs]

@router.delete("/{intention_id}")
async def cancel(intention_id: str, user=Depends(require_roles("student"))):
    result = await get_db().intentions.update_one({"_id": oid(intention_id), "student_id": user["id"]},
        {"$set": {"status": "cancelled", "updated_at": datetime.utcnow()}})
    if not result.modified_count: raise HTTPException(404, "Intention not found")
    return {"message": "Intention cancelled"}

@router.get("/campus-demand")
async def campus_demand(start_date: date | None = None, end_date: date | None = None,
                        minimum_students: int = Query(default=5, ge=5, le=100),
                        user=Depends(current_user)):
    if not start_date or not end_date:
        today = date.today(); start_date = start_date or today; end_date = end_date or today
    if end_date < start_date or (end_date-start_date).days > 31:
        raise HTTPException(400, "Date range must be valid and no longer than 31 days")
    match = {"campus_id": user.get("campus_id"), "status": "active",
             "meal_date": {"$gte": start_date.isoformat(), "$lte": end_date.isoformat()}}
    pipeline = [{"$match": match}, {"$group": {"_id": {"date":"$meal_date","slot":"$meal_slot","category":"$category"},
        "students":{"$addToSet":"$student_id"}, "min_budget":{"$avg":"$min_budget"},
        "max_budget":{"$avg":"$max_budget"}}},
        {"$project":{"date":"$_id.date","meal_slot":"$_id.slot","category":"$_id.category",
         "student_count":{"$size":"$students"},"average_min_budget":{"$round":["$min_budget",0]},
         "average_max_budget":{"$round":["$max_budget",0]}}}]
    cursor = await get_db().intentions.aggregate(pipeline)
    groups = []
    async for row in cursor:
        if row["student_count"] >= minimum_students:
            row.pop("_id", None); groups.append(row)
    return {"campus_id": user.get("campus_id"), "start_date": start_date.isoformat(),
            "end_date": end_date.isoformat(), "minimum_students_required": minimum_students,
            "status": "available" if groups else "insufficient_data", "published_group_count": len(groups),
            "groups": groups, "message": "Aggregated demand only; no individual student data is exposed." if groups
            else "No demand group meets the minimum privacy threshold yet."}
