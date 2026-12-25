"""Editing, archiving and restoring customers and suppliers.

Both are "parties" with the same contact fields and a running balance, so
the rules live here once:

- Contact details can be edited at any time. Past invoices and ledger rows
  keep the names and prices they were recorded with.
- A party can be archived only when it owes nothing and is owed nothing,
  so no open balance disappears from the books. Archiving hides it from
  lists; its history stays, and it can be restored.
"""
from decimal import Decimal
from typing import Any, Dict, Type, Union

from app.core.exceptions import BusinessLogicError
from app.core.logging import get_logger
from app.models.customer import Customer, CustomerBalance
from app.models.supplier import Supplier, SupplierBalance

logger = get_logger(__name__)

Party = Union[Customer, Supplier]


def _balance_model(party: Party) -> Type[Union[CustomerBalance, SupplierBalance]]:
    return CustomerBalance if isinstance(party, Customer) else SupplierBalance


async def party_balance(party: Party) -> Decimal:
    model = _balance_model(party)
    key = "customer_id" if isinstance(party, Customer) else "supplier_id"
    row = await model.find_one(model.business_id == party.business_id, getattr(model, key) == party.id)
    return row.balance if row else Decimal("0.00")


async def update_party(party: Party, changes: Dict[str, Any]) -> Party:
    """Apply the fields present in ``changes``; an empty phone or email clears it."""
    if "name" in changes and changes["name"]:
        party.name = changes["name"].strip()
    if "address" in changes:
        party.address = (changes["address"] or "").strip() or None
    if "phone" in changes:
        phone = (changes["phone"] or "").strip()
        if phone:
            party.set_phone(phone)
        else:
            party.phone = None
            party.phone_hash = None
    if "email" in changes:
        email = (changes["email"] or "").strip()
        if email:
            party.set_email(email)
        else:
            party.email = None
    await party.save()
    logger.info("party_updated", kind=party.sync_entity, party_id=str(party.id))
    return party


async def archive_party(party: Party) -> Party:
    balance = await party_balance(party)
    if balance != 0:
        raise BusinessLogicError(
            f"{party.name} still has a balance of {balance}. Settle it before deleting.",
            {"balance": str(balance)},
        )
    party.is_active = False
    await party.save()
    logger.info("party_archived", kind=party.sync_entity, party_id=str(party.id))
    return party


async def restore_party(party: Party) -> Party:
    party.is_active = True
    await party.save()
    logger.info("party_restored", kind=party.sync_entity, party_id=str(party.id))
    return party
