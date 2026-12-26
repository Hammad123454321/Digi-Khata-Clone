"""Email service for OTP delivery via SMTP."""
import asyncio
import smtplib
import ssl
from email.mime.multipart import MIMEMultipart
from email.mime.text import MIMEText
from email.utils import formataddr

from app.core.config import get_settings
from app.core.logging import get_logger
from app.core.exceptions import BusinessLogicError

settings = get_settings()
logger = get_logger(__name__)


class EmailService:
    """Email service using SMTP."""

    def __init__(self):
        self.host = settings.SMTP_HOST
        self.port = settings.SMTP_PORT
        self.use_ssl = settings.SMTP_USE_SSL
        self.username = settings.SMTP_USERNAME
        self.password = settings.SMTP_PASSWORD
        self.from_email = settings.SMTP_FROM_EMAIL
        self.from_name = settings.SMTP_FROM_NAME

    async def send_otp(self, email: str, otp: str) -> bool:
        """Send OTP via email."""
        # Only a development server skips the email, and only there may the
        # code reach the console. DEBUG alone must never do this: a production
        # server with DEBUG on would otherwise print every sign-in code.
        if settings.ENVIRONMENT.lower() == "development":
            logger.info("otp_bypassed_dev_mode", email=email)
            print(f"DEVELOPMENT MODE: OTP for {email} is {otp}", flush=True)
            return True

        subject = "Your Enshaal Khata verification code"
        text_body = (
            f"Your OTP is {otp}. It is valid for {settings.OTP_EXPIRE_MINUTES} minutes.\n\n"
            "If you did not request this code, you can safely ignore this email."
        )
        html_body = f"""
        <div style="font-family: Arial, sans-serif; max-width: 480px; margin: 0 auto;">
            <h2 style="color: #E53935;">Enshaal Khata</h2>
            <p>Your verification code is:</p>
            <p style="font-size: 32px; font-weight: bold; letter-spacing: 4px;">{otp}</p>
            <p>This code is valid for {settings.OTP_EXPIRE_MINUTES} minutes.</p>
            <p style="color: #666; font-size: 12px;">
                If you did not request this code, you can safely ignore this email.
            </p>
        </div>
        """

        try:
            await asyncio.to_thread(self._send, email, subject, text_body, html_body)
            logger.info("otp_email_sent", email=email)
            return True
        except Exception as e:
            logger.error("email_send_failed", email=email, error=str(e), exc_info=True)
            raise BusinessLogicError("Failed to send the verification email. Please try again.")

    def _send(self, to_email: str, subject: str, text_body: str, html_body: str) -> None:
        if not self.username or not self.password:
            raise BusinessLogicError("SMTP credentials are not configured.")

        message = MIMEMultipart("alternative")
        message["Subject"] = subject
        message["From"] = formataddr((self.from_name, self.from_email))
        message["To"] = to_email
        message.attach(MIMEText(text_body, "plain"))
        message.attach(MIMEText(html_body, "html"))

        context = ssl.create_default_context()
        if self.use_ssl:
            with smtplib.SMTP_SSL(self.host, self.port, context=context, timeout=10) as server:
                server.login(self.username, self.password)
                server.sendmail(self.from_email, [to_email], message.as_string())
        else:
            with smtplib.SMTP(self.host, self.port, timeout=10) as server:
                server.starttls(context=context)
                server.login(self.username, self.password)
                server.sendmail(self.from_email, [to_email], message.as_string())


# Singleton instance
email_service = EmailService()
