from datetime import date, timedelta
import pytest
from pydantic import ValidationError
from app.schemas.intention import IntentionIn

def payload(**overrides):
    data={"meal_date":date.today()+timedelta(days=1),"meal_slot":"lunch","category":"south_indian",
          "dietary_preference":"vegetarian","min_budget":40,"max_budget":100}
    data.update(overrides); return data

def test_valid_intention():
    assert IntentionIn(**payload()).max_budget == 100

def test_budget_order_rejected():
    with pytest.raises(ValidationError):
        IntentionIn(**payload(min_budget=150,max_budget=100))

def test_past_date_rejected():
    with pytest.raises(ValidationError):
        IntentionIn(**payload(meal_date=date.today()-timedelta(days=1)))

def test_invalid_slot_rejected():
    with pytest.raises(ValidationError):
        IntentionIn(**payload(meal_slot="midnight"))

def test_budget_lower_bound():
    with pytest.raises(ValidationError):
        IntentionIn(**payload(min_budget=10))


def test_budget_upper_bound():
    with pytest.raises(ValidationError):
        IntentionIn(**payload(max_budget=2500))


def test_minimum_must_not_exceed_maximum():
    with pytest.raises(ValidationError):
        IntentionIn(**payload(min_budget=101, max_budget=100))


def test_valid_dietary_preference():
    assert IntentionIn(**payload(dietary_preference="vegan")).dietary_preference == "vegan"


def test_invalid_dietary_preference():
    with pytest.raises(ValidationError):
        IntentionIn(**payload(dietary_preference="anything"))
