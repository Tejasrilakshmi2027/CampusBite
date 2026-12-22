from datetime import date

from fastapi import (
    APIRouter,
    Depends,
    HTTPException,
    Query,
    status,
)

from app.core.dependencies import require_role

from app.schemas.intention import (
    IntentionCreate,
    IntentionResponse,
    CampusDemandResponse,
)

from app.services.intention_service import (
    save_intention,
    get_student_intentions,
    delete_intention,
    get_campus_demand,
)


router = APIRouter(
    prefix="/intentions",
    tags=["Meal Intentions"],
)


@router.post(
    "",
    response_model=IntentionResponse,
    status_code=status.HTTP_200_OK,
)
async def create_or_update_intention(
    data: IntentionCreate,
    user: dict = Depends(require_role("student")),
):
    return await save_intention(data, user)


@router.get(
    "/mine",
    response_model=list[IntentionResponse],
)
async def get_my_intentions(
    user: dict = Depends(require_role("student")),
):
    return await get_student_intentions(user)


@router.get(
    "/campus-demand",
    response_model=CampusDemandResponse,
)
async def get_my_campus_demand(
    start_date: date | None = Query(default=None),
    end_date: date | None = Query(default=None),
    user: dict = Depends(require_role("student")),
):
    try:
        return await get_campus_demand(
            user=user,
            start_date=start_date,
            end_date=end_date,
            minimum_students=5,
        )

    except ValueError as error:
        raise HTTPException(
            status_code=status.HTTP_422_UNPROCESSABLE_ENTITY,
            detail=str(error),
        )


@router.delete("/{intention_id}")
async def cancel_intention(
    intention_id: str,
    user: dict = Depends(require_role("student")),
):
    deleted = await delete_intention(
        intention_id=intention_id,
        user=user,
    )

    if not deleted:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Active intention not found",
        )

    return {
        "message": "Meal intention cancelled successfully"
    }