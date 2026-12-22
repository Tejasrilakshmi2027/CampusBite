from enum import Enum

from pydantic import BaseModel, EmailStr, Field, ConfigDict


class UserRole(str, Enum):

    STUDENT = "student"
    RESTAURANT = "restaurant"
    ADMIN = "admin"


class UserRegister(BaseModel):

    name: str = Field(min_length=2, max_length=100)

    email: EmailStr

    password: str = Field(min_length=8, max_length=128)

    role: UserRole = UserRole.STUDENT

    campus_id: str | None = None


class UserLogin(BaseModel):

    email: EmailStr

    password: str


class UserResponse(BaseModel):

    id: str

    name: str

    email: EmailStr

    role: UserRole

    campus_id: str | None = None

    model_config = ConfigDict(from_attributes=True)


class TokenResponse(BaseModel):

    access_token: str

    token_type: str = "bearer"

    user: UserResponse