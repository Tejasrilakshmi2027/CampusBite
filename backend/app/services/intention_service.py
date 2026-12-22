from datetime import date, datetime, timedelta, timezone

from bson import ObjectId
from pymongo import ReturnDocument

from app.database import get_database
from app.schemas.intention import IntentionCreate


def serialize_intention(document: dict) -> dict:
    """Convert a MongoDB intention document into API response data."""
    return {
        "id": str(document["_id"]),
        "meal_date": document["meal_date"],
        "meal_slot": document["meal_slot"],
        "category": document["category"],
        "dietary_preference": document["dietary_preference"],
        "min_budget": document["min_budget"],
        "max_budget": document["max_budget"],
        "campus_id": document["campus_id"],
        "status": document["status"],
    }


async def save_intention(data: IntentionCreate, user: dict) -> dict:
    """Create or update a student's meal intention."""
    db = get_database()

    student_id = user["_id"]
    campus_id = user["campus_id"]
    now = datetime.now(timezone.utc)

    intention_data = {
        "student_id": student_id,
        "campus_id": campus_id,
        "meal_date": data.meal_date.isoformat(),
        "meal_slot": data.meal_slot.value,
        "category": data.category.value,
        "dietary_preference": data.dietary_preference.value,
        "min_budget": data.min_budget,
        "max_budget": data.max_budget,
        "status": "active",
        "updated_at": now,
    }

    document = await db.intentions.find_one_and_update(
        {
            "student_id": student_id,
            "meal_date": data.meal_date.isoformat(),
            "meal_slot": data.meal_slot.value,
        },
        {
            "$set": intention_data,
            "$setOnInsert": {
                "created_at": now,
            },
        },
        upsert=True,
        return_document=ReturnDocument.AFTER,
    )

    return serialize_intention(document)


async def get_student_intentions(user: dict) -> list:
    """Return all active meal intentions belonging to the logged-in student."""
    db = get_database()

    cursor = db.intentions.find({
        "student_id": user["_id"],
        "status": "active",
    }).sort([
        ("meal_date", 1),
        ("meal_slot", 1),
    ])

    intentions = []

    async for document in cursor:
        intentions.append(serialize_intention(document))

    return intentions


async def delete_intention(intention_id: str, user: dict) -> bool:
    """Cancel an active intention belonging to the logged-in student."""
    if not ObjectId.is_valid(intention_id):
        return False

    db = get_database()

    result = await db.intentions.update_one(
        {
            "_id": ObjectId(intention_id),
            "student_id": user["_id"],
            "status": "active",
        },
        {
            "$set": {
                "status": "cancelled",
                "updated_at": datetime.now(timezone.utc),
            }
        },
    )

    return result.modified_count == 1


async def get_campus_demand(
    user: dict,
    start_date: date | None = None,
    end_date: date | None = None,
    minimum_students: int = 5,
) -> dict:
    """
    Return aggregated campus demand.

    A demand group is published only when at least the required
    number of distinct students have contributed.
    """

    db = get_database()

    today = date.today()

    resolved_start = start_date or today
    resolved_end = end_date or (resolved_start + timedelta(days=6))

    # Validate date range.
    if resolved_start < today:
        raise ValueError("Start date cannot be in the past.")

    if resolved_end < resolved_start:
        raise ValueError("End date cannot be before start date.")

    if (resolved_end - resolved_start).days > 30:
        raise ValueError("Date range cannot exceed 31 days.")

    # Enforce a minimum privacy threshold.
    if minimum_students < 2:
        raise ValueError("Privacy threshold must be at least 2.")

    pipeline = [
        {
            "$match": {
                "campus_id": user["campus_id"],
                "status": "active",
                "meal_date": {
                    "$gte": resolved_start.isoformat(),
                    "$lte": resolved_end.isoformat(),
                },
            }
        },
        {
            "$group": {
                "_id": {
                    "meal_date": "$meal_date",
                    "meal_slot": "$meal_slot",
                    "category": "$category",
                },
                "student_ids": {
                    "$addToSet": "$student_id",
                },
                "average_min_budget": {
                    "$avg": "$min_budget",
                },
                "average_max_budget": {
                    "$avg": "$max_budget",
                },
            }
        },
        {
            "$project": {
                "_id": 0,
                "meal_date": "$_id.meal_date",
                "meal_slot": "$_id.meal_slot",
                "category": "$_id.category",
                "student_count": {
                    "$size": "$student_ids",
                },
                "average_min_budget": 1,
                "average_max_budget": 1,
            }
        },
        {
            "$match": {
                "student_count": {
                    "$gte": minimum_students,
                }
            }
        },
        {
            "$sort": {
                "meal_date": 1,
                "meal_slot": 1,
                "student_count": -1,
            }
        },
    ]

    # IMPORTANT:
    # In the installed PyMongo AsyncMongoClient version,
    # aggregate() returns a coroutine, so it must be awaited.
    cursor = await db.intentions.aggregate(pipeline)

    groups = []

    async for document in cursor:
        groups.append({
            "meal_date": date.fromisoformat(document["meal_date"]),
            "meal_slot": document["meal_slot"],
            "category": document["category"],
            "student_count": document["student_count"],
            "average_min_budget": round(
                document["average_min_budget"], 2
            ),
            "average_max_budget": round(
                document["average_max_budget"], 2
            ),
        })

    return {
        "campus_id": user["campus_id"],
        "start_date": resolved_start,
        "end_date": resolved_end,
        "minimum_students_required": minimum_students,
        "status": "available" if groups else "insufficient_data",
        "published_group_count": len(groups),
        "groups": groups,
        "message": (
            "Privacy-protected campus demand is available."
            if groups
            else (
                "No demand group meets the minimum privacy "
                "threshold yet. More student participation is needed."
            )
        ),
    }