"""Phone normalization tests."""
import pytest

from app.core.exceptions import ValidationError
from app.core.phone import normalize_phone_number
from app.schemas.business import BusinessCreate


@pytest.mark.parametrize(
    "raw",
    ["03010706552", "0301-0706552", "923010706552", "+92 301 0706552", "00923010706552"],
)
def test_pakistani_formats_normalize_to_e164(raw):
    assert normalize_phone_number(raw) == "+923010706552"


def test_international_number_with_plus_is_kept():
    assert normalize_phone_number("+966501234567") == "+966501234567"


def test_invalid_number_is_rejected():
    with pytest.raises(ValidationError):
        normalize_phone_number("12345")


def test_business_create_accepts_local_pakistani_number():
    business = BusinessCreate(name="Shop", phone="03010706552", business_type="retail_shop")
    assert business.phone == "+923010706552"
