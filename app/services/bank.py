"""Bank service."""
from datetime import datetime, timezone
from typing import Optional
from decimal import Decimal
from beanie import PydanticObjectId
from bson.decimal128 import Decimal128

from app.core.exceptions import NotFoundError, BusinessLogicError, ValidationError
from app.core.validators import validate_positive_amount
from app.models.bank import BankAccount, BankTransaction, BankTransactionType, CashBankTransfer
from app.core.logging import get_logger
from app.core.transactions import current_session, transactional

logger = get_logger(__name__)


class BankService:
    """Bank management service."""

    @staticmethod
    @transactional
    async def create_account(
        business_id: str,
        bank_name: str,
        account_number: Optional[str] = None,
        account_holder_name: Optional[str] = None,
        branch: Optional[str] = None,
        ifsc_code: Optional[str] = None,
        opening_balance: Decimal = Decimal("0.00"),
    ) -> BankAccount:
        """Create a bank account."""
        try:
            business_obj_id = PydanticObjectId(business_id)
        except (ValueError, TypeError):
            raise ValidationError(
                "Invalid business ID format",
                {"business_id": [f"'{business_id}' is not a valid ObjectId"]},
            )

        account = BankAccount(
            business_id=business_obj_id,
            bank_name=bank_name,
            branch=branch,
            ifsc_code=ifsc_code,
            opening_balance=opening_balance,
            current_balance=opening_balance,
            is_active=True,
        )
        if account_number:
            account.set_account_number(account_number)
        if account_holder_name:
            account.set_account_holder_name(account_holder_name)
        await account.insert()

        logger.info("bank_account_created", business_id=business_id, account_id=str(account.id), bank_name=bank_name)
        return account

    @staticmethod
    @transactional
    async def create_transaction(
        business_id: str,
        bank_account_id: str,
        transaction_type: str,
        amount: Decimal,
        date: datetime,
        reference_number: Optional[str] = None,
        remarks: Optional[str] = None,
        user_id: Optional[str] = None,
        reference_id: Optional[str] = None,
        reference_type: Optional[str] = None,
    ) -> BankTransaction:
        """Create a bank transaction."""
        validate_positive_amount(amount, "transaction amount")
        
        try:
            business_obj_id = PydanticObjectId(business_id)
            account_obj_id = PydanticObjectId(bank_account_id)
        except (ValueError, TypeError):
            raise ValidationError(
                "Invalid business or bank account ID format",
                {
                    "business_id": [f"'{business_id}' is not a valid ObjectId"],
                    "bank_account_id": [f"'{bank_account_id}' is not a valid ObjectId"],
                },
            )

        account = await BankAccount.find_one(
            BankAccount.id == account_obj_id,
            BankAccount.business_id == business_obj_id,
        )

        if not account:
            raise NotFoundError("Bank account not found")

        user_obj_id = None
        if user_id:
            try:
                user_obj_id = PydanticObjectId(user_id)
            except (ValueError, TypeError):
                pass

        ref_obj_id = None
        if reference_id:
            try:
                ref_obj_id = PydanticObjectId(reference_id)
            except (ValueError, TypeError):
                pass

        # Move the balance first, in one atomic update. A withdrawal only
        # matches while the balance covers it, so two simultaneous withdrawals
        # can no longer both pass a stale read-then-write check.
        if transaction_type in ("deposit", "withdrawal"):
            delta = amount if transaction_type == "deposit" else -amount
            if not await BankService._adjust_balance(
                account_obj_id, delta, require_funds=transaction_type == "withdrawal"
            ):
                raise BusinessLogicError("Insufficient balance")

        transaction = BankTransaction(
            business_id=business_obj_id,
            bank_account_id=account_obj_id,
            transaction_type=BankTransactionType(transaction_type),
            amount=amount,
            date=date,
            reference_number=reference_number,
            remarks=remarks,
            reference_id=ref_obj_id,
            reference_type=reference_type,
            created_by_user_id=user_obj_id,
        )
        try:
            await transaction.insert()
        except Exception:
            # In a transaction the rollback restores the balance; without one
            # (standalone MongoDB) it has to be put back by hand.
            if current_session() is None and transaction_type in ("deposit", "withdrawal"):
                await BankService._adjust_balance(account_obj_id, -delta, require_funds=False)
            raise

        logger.info(
            "bank_transaction_created",
            business_id=business_id,
            account_id=bank_account_id,
            transaction_type=transaction_type,
            amount=str(amount),
        )

        return transaction

    @staticmethod
    async def _adjust_balance(
        account_obj_id: PydanticObjectId, delta: Decimal, *, require_funds: bool
    ) -> bool:
        """Add ``delta`` to the account balance atomically; False if funds are short."""
        query = {"_id": account_obj_id}
        if require_funds:
            query["current_balance"] = {"$gte": Decimal128(-delta)}
        result = await BankAccount.get_motor_collection().update_one(
            query,
            {
                "$inc": {"current_balance": Decimal128(delta)},
                "$set": {"updated_at": datetime.now(timezone.utc)},
            },
            session=current_session(),
        )
        if result.matched_count != 1:
            return False
        # A raw $inc skips the model's change tracking; tell other devices.
        account = await BankAccount.get(account_obj_id)
        await account._log_sync("update")
        return True

    @staticmethod
    async def reverse_transaction(transaction: BankTransaction) -> None:
        """Delete a deposit or withdrawal and undo its effect on the balance."""
        if transaction.transaction_type == BankTransactionType.DEPOSIT:
            delta = -transaction.amount
        elif transaction.transaction_type == BankTransactionType.WITHDRAWAL:
            delta = transaction.amount
        else:
            delta = Decimal("0")
        await transaction.delete()
        if delta:
            await BankService._adjust_balance(
                transaction.bank_account_id, delta, require_funds=False
            )

    @staticmethod
    @transactional
    async def create_transfer(
        business_id: str,
        transfer_type: str,
        amount: Decimal,
        date: datetime,
        bank_account_id: Optional[str] = None,
        remarks: Optional[str] = None,
        user_id: Optional[str] = None,
    ) -> CashBankTransfer:
        """Create cash-bank transfer."""
        try:
            business_obj_id = PydanticObjectId(business_id)
        except (ValueError, TypeError):
            raise ValidationError(
                "Invalid business ID format",
                {"business_id": [f"'{business_id}' is not a valid ObjectId"]},
            )

        if transfer_type == "cash_to_bank":
            if not bank_account_id:
                raise BusinessLogicError("Bank account required for cash to bank transfer")

            try:
                account_obj_id = PydanticObjectId(bank_account_id)
            except (ValueError, TypeError):
                raise NotFoundError("Invalid bank account ID format")

            account = await BankAccount.find_one(
                BankAccount.id == account_obj_id,
                BankAccount.business_id == business_obj_id,
            )
            if not account:
                raise NotFoundError("Bank account not found")

            # Create bank deposit
            await BankService.create_transaction(
                business_id=business_id,
                bank_account_id=bank_account_id,
                transaction_type="deposit",
                amount=amount,
                date=date,
                remarks=remarks or "Cash to bank transfer",
                user_id=user_id,
            )

            # Create cash out
            from app.services.cash import cash_service
            await cash_service.create_transaction(
                business_id=business_id,
                transaction_type="cash_out",
                amount=amount,
                date=date,
                source="bank_transfer",
                remarks=remarks or f"Transfer to {account.bank_name}",
                reference_id=bank_account_id,
                reference_type="bank_transfer",
                user_id=user_id,
            )

        elif transfer_type == "bank_to_cash":
            if not bank_account_id:
                raise BusinessLogicError("Bank account required for bank to cash transfer")

            try:
                account_obj_id = PydanticObjectId(bank_account_id)
            except (ValueError, TypeError):
                raise NotFoundError("Invalid bank account ID format")

            account = await BankAccount.find_one(
                BankAccount.id == account_obj_id,
                BankAccount.business_id == business_obj_id,
            )
            if not account:
                raise NotFoundError("Bank account not found")

            # Create bank withdrawal
            await BankService.create_transaction(
                business_id=business_id,
                bank_account_id=bank_account_id,
                transaction_type="withdrawal",
                amount=amount,
                date=date,
                remarks=remarks or "Bank to cash transfer",
                user_id=user_id,
            )

            # Create cash in
            from app.services.cash import cash_service
            await cash_service.create_transaction(
                business_id=business_id,
                transaction_type="cash_in",
                amount=amount,
                date=date,
                source="bank_transfer",
                remarks=remarks or f"Transfer from {account.bank_name}",
                reference_id=bank_account_id,
                reference_type="bank_transfer",
                user_id=user_id,
            )

        # Create transfer record
        user_obj_id = None
        if user_id:
            try:
                user_obj_id = PydanticObjectId(user_id)
            except (ValueError, TypeError):
                pass

        from_account_id = None
        to_account_id = None
        if bank_account_id:
            try:
                account_obj_id = PydanticObjectId(bank_account_id)
                if transfer_type == "bank_to_cash":
                    from_account_id = account_obj_id
                else:
                    to_account_id = account_obj_id
            except (ValueError, TypeError):
                pass

        transfer = CashBankTransfer(
            business_id=business_obj_id,
            transfer_type=transfer_type,
            amount=amount,
            date=date,
            from_bank_account_id=from_account_id,
            to_bank_account_id=to_account_id,
            remarks=remarks,
            created_by_user_id=user_obj_id,
        )
        await transfer.insert()

        logger.info("transfer_created", business_id=business_id, transfer_type=transfer_type, amount=str(amount))
        return transfer


# Singleton instance
bank_service = BankService()
