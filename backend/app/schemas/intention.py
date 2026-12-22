from datetime import date
from pydantic import BaseModel, Field, model_validator

SLOTS = {"breakfast", "lunch", "evening_snack", "dinner"}
CATEGORIES = {"south_indian", "north_indian", "biryani", "chinese", "fast_food", "healthy", "snacks", "other"}
DIETS = {"vegetarian", "non_vegetarian", "vegan", "eggetarian", "no_preference"}

class IntentionIn(BaseModel):
    meal_date: date
    meal_slot: str
    category: str
    dietary_preference: str = "no_preference"
    min_budget: int = Field(ge=20, le=2000)
    max_budget: int = Field(ge=20, le=2000)
    note: str = Field(default="", max_length=180)

    @model_validator(mode="after")
    def validate_values(self):
        if self.meal_date < date.today():
            raise ValueError("Meal date cannot be in the past")
        if self.meal_slot not in SLOTS:
            raise ValueError("Invalid meal slot")
        if self.category not in CATEGORIES:
            raise ValueError("Invalid category")
        if self.dietary_preference not in DIETS:
            raise ValueError("Invalid dietary preference")
        if self.min_budget > self.max_budget:
            raise ValueError("Minimum budget cannot exceed maximum budget")
        return self
