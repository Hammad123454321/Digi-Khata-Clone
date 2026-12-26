"""Admin service for platform analytics, user & business management, and access revocation."""
import hmac
from datetime import datetime, timezone, timedelta
import re
from typing import Optional, Dict, Any, List
from beanie import PydanticObjectId
from beanie.operators import In, RegEx

from app.core.config import get_settings
from app.core.security import (
    verify_password,
    get_password_hash,
    create_access_token,
    verify_token,
)
from app.core.exceptions import AuthenticationError, NotFoundError, BusinessLogicError
from app.core.redis_client import get_redis
from app.core.logging import get_logger
from app.models.user import User, UserMembership, UserRoleEnum, BusinessRole, TeamInvite, UserRole
from app.models.business import Business
from app.models.device import Device
from app.models.admin import RevokedEmail, AdminAuditLog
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

settings = get_settings()
logger = get_logger(__name__)


class AdminService:
    """Admin management service."""

    @staticmethod
    def _admin_secret() -> str:
        return settings.ADMIN_JWT_SECRET or settings.SECRET_KEY

    @staticmethod
    async def authenticate_admin(username: str, password: str, ip_address: Optional[str] = None) -> Dict[str, Any]:
        """Authenticate single admin user and generate admin JWT."""
        username = username.strip()
        if username != settings.ADMIN_USERNAME:
            logger.warning("admin_login_failed_invalid_username", username=username)
            raise AuthenticationError("Invalid admin credentials")

        is_valid = False
        if settings.ADMIN_PASSWORD_PLAIN and hmac.compare_digest(
            password.encode(), settings.ADMIN_PASSWORD_PLAIN.encode()
        ):
            is_valid = True
        elif settings.ADMIN_PASSWORD_HASH:
            is_valid = verify_password(password, settings.ADMIN_PASSWORD_HASH)

        if not is_valid:
            logger.warning("admin_login_failed_invalid_password", username=username)
            raise AuthenticationError("Invalid admin credentials")

        # Generate dedicated Admin JWT token
        token_payload = {
            "sub": "admin",
            "username": settings.ADMIN_USERNAME,
            "role": "super_admin",
            "is_admin": True,
        }
        token = create_access_token(
            data=token_payload,
            expires_delta=timedelta(hours=12),
        )

        # Log admin login audit
        audit = AdminAuditLog(
            action="admin_login",
            admin_username=settings.ADMIN_USERNAME,
            ip_address=ip_address,
            details={"login_time": datetime.now(timezone.utc).isoformat()},
        )
        await audit.insert()

        logger.info("admin_login_success", username=settings.ADMIN_USERNAME)
        return {
            "access_token": token,
            "token_type": "bearer",
            "username": settings.ADMIN_USERNAME,
            "role": "super_admin",
            "expires_in_hours": 12,
        }

    @staticmethod
    async def evict_user_sessions(user_id: str) -> int:
        """Evict all active refresh sessions for a user from Redis."""
        try:
            redis = await get_redis()
            cursor = 0
            deleted = 0
            pattern = f"refresh_session:{user_id}:*"
            while True:
                cursor, keys = await redis.scan(cursor=cursor, match=pattern, count=100)
                if keys:
                    deleted += await redis.delete(*keys)
                if cursor == 0 or cursor == "0" or cursor == b"0":
                    break
            # Also delete legacy single refresh token key if present
            await redis.delete(f"refresh_token:{user_id}")
            logger.info("user_sessions_evicted", user_id=user_id, deleted_keys=deleted)
            return deleted
        except Exception as e:
            logger.error("failed_to_evict_user_sessions", user_id=user_id, error=str(e))
            return 0

    @staticmethod
    async def get_analytics_overview() -> Dict[str, Any]:
        """Fetch system-wide analytics overview."""
        now = datetime.now(timezone.utc)
        start_of_today = now.replace(hour=0, minute=0, second=0, microsecond=0)
        seven_days_ago = now - timedelta(days=7)
        thirty_days_ago = now - timedelta(days=30)

        # Total Users
        total_users = await User.find().count()
        active_users = await User.find(User.is_active == True).count()
        suspended_users = await User.find(User.is_active == False).count()

        # Signups
        signups_today = await User.find(User.created_at >= start_of_today).count()
        signups_7d = await User.find(User.created_at >= seven_days_ago).count()
        signups_30d = await User.find(User.created_at >= thirty_days_ago).count()

        # Businesses
        total_businesses = await Business.find().count()
        active_businesses = await Business.find(Business.is_active == True).count()

        # Business Owners count (unique user_ids holding OWNER role)
        owner_memberships = await UserMembership.find(
            UserMembership.role == UserRoleEnum.OWNER,
            UserMembership.is_active == True,
        ).to_list()
        unique_owner_ids = {str(m.user_id) for m in owner_memberships}
        total_business_owners = len(unique_owner_ids)

        # Blacklisted / Revoked emails
        revoked_emails_count = await RevokedEmail.find().count()

        # Registered devices
        total_devices = await Device.find().count()

        # Business types breakdown
        business_types = {}
        try:
            coll = (
                Business.get_motor_collection()
                if hasattr(Business, "get_motor_collection")
                else Business.get_pymongo_collection()
            )
            pipeline = [
                {"$group": {"_id": "$business_type", "count": {"$sum": 1}}},
            ]
            cursor = coll.aggregate(pipeline)
            type_breakdown = await cursor.to_list(length=100)
            business_types = {
                str(item.get("_id") or "other"): item.get("count", 0)
                for item in type_breakdown
            }
        except Exception as e:
            logger.warning("failed_to_aggregate_business_types", error=str(e))

        return {
            "summary": {
                "total_users": total_users,
                "active_users": active_users,
                "suspended_users": suspended_users,
                "total_business_owners": total_business_owners,
                "total_businesses": total_businesses,
                "active_businesses": active_businesses,
                "revoked_emails_count": revoked_emails_count,
                "total_devices": total_devices,
            },
            "growth": {
                "signups_today": signups_today,
                "signups_7d": signups_7d,
                "signups_30d": signups_30d,
            },
            "business_types": business_types,
            "generated_at": now.isoformat(),
        }

    @staticmethod
    async def list_users(
        page: int = 1,
        limit: int = 20,
        search: Optional[str] = None,
        role_filter: Optional[str] = None,
        status_filter: Optional[str] = None,
    ) -> Dict[str, Any]:
        """List and search users with business owner identification."""
        skip = max(0, (page - 1) * limit)
        queries = []

        if status_filter == "active":
            queries.append(User.is_active == True)
        elif status_filter == "suspended":
            queries.append(User.is_active == False)

        if search and search.strip():
            term = search.strip()
            pattern = re.compile(re.escape(term), re.IGNORECASE)
            queries.append(
                {"$or": [
                    {"email": {"$regex": pattern}},
                    {"name": {"$regex": pattern}},
                    {"phone": {"$regex": pattern}},
                ]}
            )

        if queries:
            find_query = User.find(*queries)
        else:
            find_query = User.find()

        total = await find_query.count()
        users = await find_query.sort("-created_at").skip(skip).limit(limit).to_list()

        # Fetch memberships and business details for each user
        user_items = []
        user_ids = [u.id for u in users]
        memberships = await UserMembership.find(In(UserMembership.user_id, user_ids)).to_list()

        # Group memberships by user_id
        membership_map: Dict[str, List[UserMembership]] = {}
        business_ids_to_fetch = set()
        for m in memberships:
            uid = str(m.user_id)
            membership_map.setdefault(uid, []).append(m)
            business_ids_to_fetch.add(m.business_id)

        # Batch load businesses
        businesses = await Business.find(In(Business.id, list(business_ids_to_fetch))).to_list()
        business_map = {str(b.id): b for b in businesses}

        for u in users:
            uid = str(u.id)
            user_memberships = membership_map.get(uid, [])
            user_businesses = []
            is_owner = False

            for m in user_memberships:
                if m.role == UserRoleEnum.OWNER:
                    is_owner = True
                b = business_map.get(str(m.business_id))
                if b:
                    user_businesses.append({
                        "id": str(b.id),
                        "name": b.name,
                        "role": m.role.value if hasattr(m.role, "value") else str(m.role),
                        "is_active": b.is_active,
                    })

            # Filter by role if requested
            if role_filter == "owner" and not is_owner:
                continue
            if role_filter == "staff" and is_owner:
                continue

            display_email = u.email or (f"Phone: {u.phone}" if u.phone else "No Email")
            user_items.append({
                "id": uid,
                "email": display_email,
                "name": u.name or "Unnamed",
                "phone": u.phone or "",
                "is_active": u.is_active,
                "is_owner": is_owner,
                "language_preference": u.language_preference,
                "last_login_at": u.last_login_at.isoformat() if u.last_login_at else None,
                "created_at": u.created_at.isoformat() if u.created_at else None,
                "deleted_at": u.deleted_at.isoformat() if u.deleted_at else None,
                "businesses": user_businesses,
                "business_count": len(user_businesses),
            })

        total_pages = (total + limit - 1) // limit if limit > 0 else 1

        return {
            "users": user_items,
            "total": total,
            "page": page,
            "limit": limit,
            "total_pages": total_pages,
        }

    @staticmethod
    async def get_user_details(user_id: str) -> Dict[str, Any]:
        """Fetch comprehensive details for a single user."""
        try:
            user = await User.get(PydanticObjectId(user_id))
        except Exception:
            user = None

        if not user:
            raise NotFoundError("User not found")

        memberships = await UserMembership.find(UserMembership.user_id == user.id).to_list()
        business_ids = [m.business_id for m in memberships]
        businesses = await Business.find(In(Business.id, business_ids)).to_list()
        business_lookup = {str(b.id): b for b in businesses}

        business_list = []
        for m in memberships:
            b = business_lookup.get(str(m.business_id))
            if b:
                business_list.append({
                    "id": str(b.id),
                    "name": b.name,
                    "phone": b.phone,
                    "role": m.role.value if hasattr(m.role, "value") else str(m.role),
                    "is_active": b.is_active,
                    "business_type": b.business_type.value if hasattr(b.business_type, "value") else str(b.business_type),
                    "created_at": b.created_at.isoformat() if b.created_at else None,
                })

        devices = await Device.find(Device.user_id == user.id).to_list()
        device_list = [
            {
                "id": str(d.id),
                "device_id": d.device_id,
                "device_name": d.device_name,
                "is_active": d.is_active,
                "last_sync_at": d.last_sync_at.isoformat() if d.last_sync_at else None,
            }
            for d in devices
        ]

        # Check if email is revoked
        is_revoked = False
        if user.email:
            is_revoked = await RevokedEmail.find_one(RevokedEmail.email == user.email.lower()) is not None

        return {
            "id": str(user.id),
            "email": user.email or (f"Phone: {user.phone}" if user.phone else "No Email"),
            "name": user.name or "Unnamed",
            "phone": user.phone or "",
            "is_active": user.is_active,
            "is_revoked": is_revoked,
            "language_preference": user.language_preference,
            "last_login_at": user.last_login_at.isoformat() if user.last_login_at else None,
            "created_at": user.created_at.isoformat() if user.created_at else None,
            "deleted_at": user.deleted_at.isoformat() if user.deleted_at else None,
            "businesses": business_list,
            "devices": device_list,
        }

    @staticmethod
    async def toggle_user_status(
        user_id: str,
        is_active: bool,
        admin_username: str = "admin",
        ip_address: Optional[str] = None,
    ) -> Dict[str, Any]:
        """Activate or deactivate user account and evict sessions immediately if deactivated."""
        try:
            user = await User.get(PydanticObjectId(user_id))
        except Exception:
            user = None

        if not user:
            raise NotFoundError("User not found")

        old_status = user.is_active
        user.is_active = is_active
        await user.save()

        # If deactivating, evict all Redis refresh sessions immediately
        sessions_evicted = 0
        if not is_active:
            sessions_evicted = await AdminService.evict_user_sessions(str(user.id))

        target_identifier = user.email or user.phone or "Unknown"
        action_name = "activate_user" if is_active else "deactivate_user"
        audit = AdminAuditLog(
            action=action_name,
            admin_username=admin_username,
            target_id=str(user.id),
            target_email=target_identifier,
            ip_address=ip_address,
            details={
                "previous_status": old_status,
                "new_status": is_active,
                "sessions_evicted": sessions_evicted,
            },
        )
        await audit.insert()

        logger.info(
            "user_status_toggled",
            user_id=str(user.id),
            email=target_identifier,
            is_active=is_active,
            admin=admin_username,
        )

        return {
            "user_id": str(user.id),
            "email": target_identifier,
            "is_active": user.is_active,
            "sessions_evicted": sessions_evicted,
            "message": f"User successfully {'activated' if is_active else 'deactivated'}.",
        }

    @staticmethod
    async def delete_user(
        user_id: str,
        hard_delete: bool = True,
        admin_username: str = "admin",
        ip_address: Optional[str] = None,
    ) -> Dict[str, Any]:
        """Delete user/business owner with immediate session eviction.
        
        When hard_delete=True, permanently purges the user and cascades deletion
        everywhere across all collections in the database (businesses, ledgers,
        customers, suppliers, items, transactions, invoices, devices, sessions).
        """
        try:
            user = await User.get(PydanticObjectId(user_id))
        except Exception:
            user = None

        if not user:
            raise NotFoundError("User not found")

        email = user.email or user.phone or "Unknown"
        uid_str = str(user.id)

        # Evict all active sessions immediately
        sessions_evicted = await AdminService.evict_user_sessions(uid_str)

        businesses_purged = 0
        if hard_delete:
            # 1. Identify all businesses where this user has memberships
            user_memberships = await UserMembership.find(UserMembership.user_id == user.id).to_list()
            membership_ids = [m.id for m in user_memberships]

            for m in user_memberships:
                biz_id = m.business_id
                # If user is owner, check if there are other active owners
                if m.role == UserRoleEnum.OWNER:
                    other_owners_count = await UserMembership.find(
                        UserMembership.business_id == biz_id,
                        UserMembership.user_id != user.id,
                        UserMembership.role == UserRoleEnum.OWNER,
                        UserMembership.is_active == True,
                    ).count()
                    if other_owners_count == 0:
                        # Sole owner: permanently purge the entire business and all child collections.
                        # InvoiceItem and UserRole carry no business_id, so resolve their parents first.
                        invoice_ids = [
                            inv.id
                            for inv in await Invoice.find(Invoice.business_id == biz_id).to_list()
                        ]
                        business_membership_ids = [
                            bm.id
                            for bm in await UserMembership.find(
                                UserMembership.business_id == biz_id
                            ).to_list()
                        ]
                        if invoice_ids:
                            await InvoiceItem.find(In(InvoiceItem.invoice_id, invoice_ids)).delete()
                        if business_membership_ids:
                            await UserRole.find(
                                In(UserRole.membership_id, business_membership_ids)
                            ).delete()
                        await Business.find(Business.id == biz_id).delete()
                        await UserMembership.find(UserMembership.business_id == biz_id).delete()
                        await BusinessRole.find(BusinessRole.business_id == biz_id).delete()
                        await TeamInvite.find(TeamInvite.business_id == biz_id).delete()
                        await Device.find(Device.business_id == biz_id).delete()
                        await CashTransaction.find(CashTransaction.business_id == biz_id).delete()
                        await CashBalance.find(CashBalance.business_id == biz_id).delete()
                        await Item.find(Item.business_id == biz_id).delete()
                        await InventoryTransaction.find(InventoryTransaction.business_id == biz_id).delete()
                        await LowStockAlert.find(LowStockAlert.business_id == biz_id).delete()
                        await Customer.find(Customer.business_id == biz_id).delete()
                        await CustomerTransaction.find(CustomerTransaction.business_id == biz_id).delete()
                        await CustomerBalance.find(CustomerBalance.business_id == biz_id).delete()
                        await Supplier.find(Supplier.business_id == biz_id).delete()
                        await SupplierTransaction.find(SupplierTransaction.business_id == biz_id).delete()
                        await SupplierBalance.find(SupplierBalance.business_id == biz_id).delete()
                        await Invoice.find(Invoice.business_id == biz_id).delete()
                        await ExpenseCategory.find(ExpenseCategory.business_id == biz_id).delete()
                        await Expense.find(Expense.business_id == biz_id).delete()
                        await Staff.find(Staff.business_id == biz_id).delete()
                        await StaffSalary.find(StaffSalary.business_id == biz_id).delete()
                        await BankAccount.find(BankAccount.business_id == biz_id).delete()
                        await BankTransaction.find(BankTransaction.business_id == biz_id).delete()
                        await CashBankTransfer.find(CashBankTransfer.business_id == biz_id).delete()
                        await AuditLog.find(AuditLog.business_id == biz_id).delete()
                        await Reminder.find(Reminder.business_id == biz_id).delete()
                        await Backup.find(Backup.business_id == biz_id).delete()
                        await SyncChangeLog.find(SyncChangeLog.business_id == biz_id).delete()
                        businesses_purged += 1

            # 2. Clean up any remaining user-level records across collections
            await UserMembership.find(UserMembership.user_id == user.id).delete()
            if membership_ids:
                await UserRole.find(In(UserRole.membership_id, membership_ids)).delete()
            await Device.find(Device.user_id == user.id).delete()
            await TeamInvite.find(TeamInvite.created_by_user_id == user.id).delete()
            await TeamInvite.find(TeamInvite.accepted_user_id == user.id).delete()
            await AuditLog.find(AuditLog.user_id == user.id).delete()

            # 3. Clean up Redis OTP keys if applicable
            try:
                redis = await get_redis()
                if user.email:
                    norm_email = user.email.strip().lower()
                    await redis.delete(f"otp:{norm_email}", f"otp_rate:{norm_email}")
                if user.phone:
                    await redis.delete(f"otp:{user.phone}", f"otp_rate:{user.phone}")
            except Exception as e:
                logger.warning("failed_to_clean_redis_otp", user_id=uid_str, error=str(e))

            # 4. Delete user document
            await user.delete()
            action = "hard_delete_user"
            msg = f"User {email} and all associated data were permanently purged everywhere from the database."
        else:
            # Soft delete
            user.is_active = False
            user.deleted_at = datetime.now(timezone.utc)
            await user.save()
            # Deactivate memberships
            memberships = await UserMembership.find(UserMembership.user_id == user.id).to_list()
            for m in memberships:
                m.is_active = False
                await m.save()
            action = "soft_delete_user"
            msg = f"User {email} has been deactivated and marked as deleted."

        # Audit log
        audit = AdminAuditLog(
            action=action,
            admin_username=admin_username,
            target_id=uid_str,
            target_email=email,
            ip_address=ip_address,
            details={
                "hard_delete": hard_delete,
                "sessions_evicted": sessions_evicted,
                "businesses_purged": businesses_purged,
            },
        )
        await audit.insert()

        logger.info(
            "user_deleted_by_admin",
            user_id=uid_str,
            email=email,
            hard_delete=hard_delete,
            businesses_purged=businesses_purged,
            admin=admin_username,
        )

        return {
            "user_id": uid_str,
            "email": email,
            "hard_delete": hard_delete,
            "sessions_evicted": sessions_evicted,
            "businesses_purged": businesses_purged,
            "message": msg,
        }

    @staticmethod
    async def list_revoked_emails(
        page: int = 1,
        limit: int = 50,
        search: Optional[str] = None,
    ) -> Dict[str, Any]:
        """List all blacklisted/revoked emails with pagination."""
        skip = max(0, (page - 1) * limit)
        queries = []

        if search and search.strip():
            pattern = re.compile(re.escape(search.strip()), re.IGNORECASE)
            queries.append(RegEx(RevokedEmail.email, pattern))

        find_query = RevokedEmail.find(*queries) if queries else RevokedEmail.find()
        total = await find_query.count()
        records = await find_query.sort("-created_at").skip(skip).limit(limit).to_list()

        items = [
            {
                "id": str(r.id),
                "email": r.email,
                "reason": r.reason or "Revoked by administrator",
                "revoked_by": r.revoked_by,
                "created_at": r.created_at.isoformat() if r.created_at else None,
            }
            for r in records
        ]

        total_pages = (total + limit - 1) // limit if limit > 0 else 1
        return {
            "revoked_emails": items,
            "total": total,
            "page": page,
            "limit": limit,
            "total_pages": total_pages,
        }

    @staticmethod
    async def revoke_email(
        email: str,
        reason: Optional[str] = None,
        admin_username: str = "admin",
        ip_address: Optional[str] = None,
    ) -> Dict[str, Any]:
        """Revoke an email address from platform access (blocks signups & signins)."""
        normalized_email = email.strip().lower()
        if not normalized_email or "@" not in normalized_email:
            raise BusinessLogicError("A valid email address is required")

        existing = await RevokedEmail.find_one(RevokedEmail.email == normalized_email)
        if existing:
            return {
                "email": normalized_email,
                "message": "Email is already revoked.",
                "already_revoked": True,
            }

        revoked = RevokedEmail(
            email=normalized_email,
            reason=reason or "Restricted by platform administrator",
            revoked_by=admin_username,
        )
        await revoked.insert()

        # If an account currently exists under this email, immediately deactivate it and evict sessions
        user = await User.find_one(User.email == normalized_email)
        sessions_evicted = 0
        if user:
            user.is_active = False
            await user.save()
            sessions_evicted = await AdminService.evict_user_sessions(str(user.id))

        # Record audit log
        audit = AdminAuditLog(
            action="revoke_email",
            admin_username=admin_username,
            target_email=normalized_email,
            target_id=str(user.id) if user else None,
            ip_address=ip_address,
            details={
                "reason": reason,
                "user_deactivated": user is not None,
                "sessions_evicted": sessions_evicted,
            },
        )
        await audit.insert()

        logger.info(
            "email_revoked_by_admin",
            email=normalized_email,
            admin=admin_username,
            user_deactivated=user is not None,
        )

        return {
            "email": normalized_email,
            "reason": revoked.reason,
            "user_deactivated": user is not None,
            "sessions_evicted": sessions_evicted,
            "message": f"Email {normalized_email} has been revoked and blocked from authentication.",
        }

    @staticmethod
    async def unrevoke_email(
        email: str,
        admin_username: str = "admin",
        ip_address: Optional[str] = None,
    ) -> Dict[str, Any]:
        """Remove an email address from the blacklist."""
        normalized_email = email.strip().lower()
        revoked = await RevokedEmail.find_one(RevokedEmail.email == normalized_email)

        if not revoked:
            raise NotFoundError(f"Email {normalized_email} is not in the revoked list")

        await revoked.delete()

        # Audit log
        audit = AdminAuditLog(
            action="unrevoke_email",
            admin_username=admin_username,
            target_email=normalized_email,
            ip_address=ip_address,
            details={"unrevoked_at": datetime.now(timezone.utc).isoformat()},
        )
        await audit.insert()

        logger.info("email_unrevoked_by_admin", email=normalized_email, admin=admin_username)

        return {
            "email": normalized_email,
            "message": f"Email {normalized_email} has been restored and can now register/sign in.",
        }

    @staticmethod
    async def get_audit_logs(page: int = 1, limit: int = 50) -> Dict[str, Any]:
        """Fetch administrative audit logs."""
        skip = max(0, (page - 1) * limit)
        total = await AdminAuditLog.find().count()
        logs = await AdminAuditLog.find().sort("-created_at").skip(skip).limit(limit).to_list()

        items = [
            {
                "id": str(log.id),
                "action": log.action,
                "admin_username": log.admin_username,
                "target_email": log.target_email,
                "target_id": log.target_id,
                "ip_address": log.ip_address,
                "details": log.details,
                "timestamp": log.created_at.isoformat() if log.created_at else None,
            }
            for log in logs
        ]

        total_pages = (total + limit - 1) // limit if limit > 0 else 1
        return {
            "audit_logs": items,
            "total": total,
            "page": page,
            "limit": limit,
            "total_pages": total_pages,
        }


admin_service = AdminService()
