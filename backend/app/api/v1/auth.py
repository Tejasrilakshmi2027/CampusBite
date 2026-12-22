from fastapi import APIRouter, HTTPException, Depends

from app.schemas.auth import (
    UserRegister,
    UserLogin,
    UserResponse,
    TokenResponse,
    UserRole
)

from app.services.auth_service import (
    register_user,
    authenticate_user,
    create_user_token,
    serialize_user
)

from app.core.dependencies import get_current_user


router = APIRouter(
    prefix="/auth",
    tags=["Authentication"]
)


@router.post("/register", response_model=UserResponse)
async def register(data: UserRegister):

    if data.role == UserRole.ADMIN:
        raise HTTPException(
            status_code=403,
            detail="Admin registration is not permitted"
        )

    try:

        user = await register_user(data)

        return serialize_user(user)

    except ValueError as error:

        raise HTTPException(
            status_code=409,
            detail=str(error)
        )


@router.post("/login", response_model=TokenResponse)
async def login(data: UserLogin):

    user = await authenticate_user(
        data.email,
        data.password
    )

    if not user:

        raise HTTPException(
            status_code=401,
            detail="Invalid email or password"
        )

    token = create_user_token(user)

    return {
        "access_token": token,
        "token_type": "bearer",
        "user": serialize_user(user)
    }


@router.get("/me", response_model=UserResponse)
async def get_profile(
    current_user=Depends(get_current_user)
):

    return serialize_user(current_user)