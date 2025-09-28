"""
Auth models for login/register and JWT token responses
"""
from pydantic import BaseModel, Field
from typing import Optional


class TokenResponse(BaseModel):
    access_token: str
    token_type: str = Field(default="bearer")
    expires_in: int


class LoginRequest(BaseModel):
    username: str
    password: str


class RegisterRequest(BaseModel):
    # Mirror minimal FarmerCreate to keep auth route lean; full create remains in farmers router
    first_name: str
    last_name: str
    username: str
    password: str
    # Keep nested shapes as dicts to avoid model import cycles here
    contact_info: dict
    farm_details: dict


class MeResponse(BaseModel):
    id: str
    username: str
    first_name: str
    last_name: str
    is_active: bool