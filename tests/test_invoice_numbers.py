"""Invoice numbers: INV-000001 per business, atomic, unique within the business."""
import asyncio
from decimal import Decimal
from datetime import datetime, timezone

import pytest
from beanie import PydanticObjectId
from pymongo.errors import DuplicateKeyError

from app.models.invoice import Invoice, InvoiceType
from app.services.invoice import invoice_service


async def _cleanup(*business_ids):
    for business_id in business_ids:
        await Invoice.find(Invoice.business_id == business_id).delete()
        await Invoice.get_motor_collection().database["counters"].delete_one(
            {"_id": f"invoice:{business_id}"}
        )


def _invoice(business_id, number):
    return Invoice(
        business_id=business_id,
        invoice_number=number,
        invoice_type=InvoiceType.CASH,
        date=datetime.now(timezone.utc),
        subtotal=Decimal("1"),
        total_amount=Decimal("1"),
    )


@pytest.mark.asyncio
async def test_numbers_start_at_one_in_every_business():
    first, second = PydanticObjectId(), PydanticObjectId()
    try:
        assert await invoice_service.generate_invoice_number(str(first)) == "INV-000001"
        assert await invoice_service.generate_invoice_number(str(first)) == "INV-000002"
        assert await invoice_service.generate_invoice_number(str(second)) == "INV-000001"
    finally:
        await _cleanup(first, second)


@pytest.mark.asyncio
async def test_simultaneous_saves_get_distinct_numbers():
    business = PydanticObjectId()
    try:
        numbers = await asyncio.gather(
            *[invoice_service.generate_invoice_number(str(business)) for _ in range(25)]
        )
        assert sorted(numbers) == [f"INV-{n:06d}" for n in range(1, 26)]
    finally:
        await _cleanup(business)


@pytest.mark.asyncio
async def test_numbering_continues_after_old_format_invoices():
    business = PydanticObjectId()
    try:
        await _invoice(business, f"INV-{str(business)[:8]}-000041").insert()
        assert await invoice_service.generate_invoice_number(str(business)) == "INV-000042"
    finally:
        await _cleanup(business)


@pytest.mark.asyncio
async def test_number_is_unique_within_a_business_only():
    first, second = PydanticObjectId(), PydanticObjectId()
    try:
        await _invoice(first, "INV-000001").insert()
        await _invoice(second, "INV-000001").insert()
        with pytest.raises(DuplicateKeyError):
            await _invoice(first, "INV-000001").insert()
    finally:
        await _cleanup(first, second)
