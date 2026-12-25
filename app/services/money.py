"""Where a payment's money goes: the cash drawer or a chosen bank account.

Customer and supplier payments, expenses and salaries all move money the same
way, so they share these helpers. The bank account is always named by the
user; nothing picks one on their behalf.
"""
from datetime import datetime
from decimal import Decimal
from typing import Optional

from beanie import PydanticObjectId

from app.core.exceptions import BusinessLogicError, NotFoundError, ValidationError
from app.models.bank import BankAccount, BankTransaction
from app.models.cash import CashTransaction

CASH = "cash"
BANK = "bank"


async def resolve_bank_account(
    business_obj_id: PydanticObjectId,
    payment_mode: str,
    bank_account_id: Optional[str],
) -> Optional[BankAccount]:
    """The bank account a payment uses, or None for cash. Validates the choice."""
    if payment_mode == CASH:
        if bank_account_id:
            raise ValidationError(
                "A cash payment cannot name a bank account",
                {"bank_account_id": ["Leave empty for cash payments"]},
            )
        return None
    if payment_mode != BANK:
        raise ValidationError("Payment method must be cash or bank", {"payment_mode": [payment_mode]})
    if not bank_account_id:
        raise ValidationError(
            "Choose the bank account for this payment",
            {"bank_account_id": ["Required for bank payments"]},
        )
    try:
        account_obj_id = PydanticObjectId(bank_account_id)
    except (ValueError, TypeError):
        raise NotFoundError("Bank account not found")
    account = await BankAccount.find_one(
        BankAccount.id == account_obj_id,
        BankAccount.business_id == business_obj_id,
        BankAccount.is_active == True,  # noqa: E712
    )
    if account is None:
        raise NotFoundError("Bank account not found")
    return account


def ensure_bank_funds(account: Optional[BankAccount], amount: Decimal) -> None:
    """Check a withdrawal before anything is written, so a refusal leaves no record."""
    if account is not None and account.current_balance < amount:
        raise BusinessLogicError("Insufficient balance in the selected bank account")


async def move_money(
    *,
    business_id: str,
    account: Optional[BankAccount],
    money_in: bool,
    amount: Decimal,
    date: datetime,
    source: str,
    remarks: Optional[str],
    reference_id: str,
    reference_type: str,
    user_id: Optional[str],
) -> None:
    """Record the cash or bank leg of a payment."""
    if account is None:
        from app.services.cash import cash_service

        await cash_service.create_transaction(
            business_id=business_id,
            transaction_type="cash_in" if money_in else "cash_out",
            amount=amount,
            date=date,
            source=source,
            remarks=remarks,
            reference_id=reference_id,
            reference_type=reference_type,
            user_id=user_id,
        )
        return

    from app.services.bank import bank_service

    await bank_service.create_transaction(
        business_id=business_id,
        bank_account_id=str(account.id),
        transaction_type="deposit" if money_in else "withdrawal",
        amount=amount,
        date=date,
        remarks=remarks,
        reference_id=reference_id,
        reference_type=reference_type,
        user_id=user_id,
    )


async def undo_money(
    *,
    business_id: str,
    reference_id: PydanticObjectId,
    reference_type: str,
) -> None:
    """Remove a payment's cash or bank leg and put the balances back."""
    business_obj_id = PydanticObjectId(business_id)

    cash_legs = await CashTransaction.find(
        CashTransaction.business_id == business_obj_id,
        CashTransaction.reference_type == reference_type,
        CashTransaction.reference_id == reference_id,
    ).to_list()
    if cash_legs:
        from app.services.cash import cash_service

        days = {cash_service._bucket_day(leg.date) for leg in cash_legs}
        for leg in cash_legs:
            await leg.delete()
        for day in sorted(days):
            await cash_service._update_daily_balance(business_id, day)

    bank_legs = await BankTransaction.find(
        BankTransaction.business_id == business_obj_id,
        BankTransaction.reference_type == reference_type,
        BankTransaction.reference_id == reference_id,
    ).to_list()
    if bank_legs:
        from app.services.bank import bank_service

        for leg in bank_legs:
            await bank_service.reverse_transaction(leg)
