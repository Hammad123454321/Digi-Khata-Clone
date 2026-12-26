"""Database models."""
from app.models.business import Business
from app.models.user import User, UserMembership, UserRole, BusinessRole, TeamInvite
from app.models.device import Device
from app.models.cash import CashTransaction, CashBalance
from app.models.item import Item, InventoryTransaction, LowStockAlert
from app.models.customer import Customer, CustomerTransaction, CustomerBalance
from app.models.supplier import Supplier, SupplierTransaction, SupplierBalance
from app.models.invoice import Invoice, InvoiceItem
from app.models.expense import ExpenseCategory, Expense
from app.models.staff import Staff, StaffSalary
from app.models.bank import BankAccount, BankTransaction, CashBankTransfer
from app.models.audit import AuditLog
from app.models.reminder import Reminder
from app.models.backup import Backup
from app.models.sync import SyncChangeLog
from app.models.admin import RevokedEmail, AdminAuditLog
from app.models.app_release import AppRelease, AppUpdatePolicy

# List of all model classes for Beanie initialization
__all__ = [
    Business,
    User,
    UserMembership,
    UserRole,
    BusinessRole,
    TeamInvite,
    Device,
    RevokedEmail,
    AdminAuditLog,
    AppRelease,
    AppUpdatePolicy,
    CashTransaction,
    CashBalance,
    Item,
    InventoryTransaction,
    LowStockAlert,
    Customer,
    CustomerTransaction,
    CustomerBalance,
    Supplier,
    SupplierTransaction,
    SupplierBalance,
    Invoice,
    InvoiceItem,
    ExpenseCategory,
    Expense,
    Staff,
    StaffSalary,
    BankAccount,
    BankTransaction,
    CashBankTransfer,
    AuditLog,
    Reminder,
    Backup,
    SyncChangeLog,
]

