"""
application.py
--------------
The classes for the permit PROCESS:

    Application  ->  Payment  ->  Permit

OOP concepts shown here:
    - Composition: an Application HAS an Applicant object and a PermitType
      object (it does not inherit from them).
    - Encapsulation: status can only change through change_status(), which
      follows the same rules as the database trigger.
    - Static method can_change() and class methods from_db_row().
"""

from datetime import date
from decimal import Decimal

from models.constants import (APPLICATION_STATUSES, CURRENCY, PAYMENT_METHODS,
                              PAYMENT_STATUSES, PERMIT_STATUSES,
                              VALID_STATUS_CHANGES)


class Application:

    def __init__(self, applicant, permit_type, office_id, application_id=None,
                 application_number=None, status="SUBMITTED",
                 assigned_officer_id=None, site_address=None, purpose=None,
                 submitted_at=None, decided_at=None, decision_notes=None):
        self.application_id = application_id
        self.application_number = application_number
        self.applicant = applicant              # an Applicant object (composition)
        self.permit_type = permit_type          # a PermitType object (composition)
        self.office_id = office_id
        self.assigned_officer_id = assigned_officer_id
        self.site_address = site_address
        self.purpose = purpose
        self.submitted_at = submitted_at
        self.decided_at = decided_at
        self.decision_notes = decision_notes
        if status not in APPLICATION_STATUSES:
            raise ValueError(f"Unknown status '{status}'.")
        self.__status = status                  # private: no public setter

    # ---------- status is READ-ONLY from outside ----------
    @property
    def status(self):
        return self.__status

    @staticmethod
    def can_change(old_status, new_status):
        """True if the move is allowed (see VALID_STATUS_CHANGES)."""
        return new_status in VALID_STATUS_CHANGES.get(old_status, ())

    def change_status(self, new_status, notes=None):
        """The ONLY way to change the status - it checks the rules first."""
        if not Application.can_change(self.__status, new_status):
            raise ValueError(f"Cannot change status from {self.__status} to {new_status}.")
        if new_status == "UNDER_REVIEW" and self.assigned_officer_id is None:
            raise ValueError("Assign an officer before starting the review.")
        self.__status = new_status
        if notes:
            self.decision_notes = notes

    def next_possible_statuses(self):
        """Used by the GUI to show only the buttons that make sense."""
        return VALID_STATUS_CHANGES[self.__status]

    @property
    def fee(self):
        return self.permit_type.base_fee

    def validate(self):
        """Check the applicant may apply for this permit type (polymorphism)."""
        return self.permit_type.check_eligibility(self.applicant, self.site_address)

    def summary_row(self):
        submitted = self.submitted_at.strftime("%Y-%m-%d") if self.submitted_at else "-"
        return (self.application_id, self.application_number,
                self.applicant.display_name(), self.permit_type.type_name,
                self.status, submitted)

    def __str__(self):
        return (f"{self.application_number}: {self.applicant.display_name()} - "
                f"{self.permit_type.type_name} [{self.status}]")

    @classmethod
    def from_db_row(cls, row, applicant, permit_type):
        return cls(
            applicant=applicant, permit_type=permit_type,
            office_id=row["office_id"], application_id=row["application_id"],
            application_number=row["application_number"], status=row["status"],
            assigned_officer_id=row["assigned_officer_id"],
            site_address=row["site_address"], purpose=row["purpose"],
            submitted_at=row["submitted_at"], decided_at=row["decided_at"],
            decision_notes=row["decision_notes"],
        )


# =====================================================================
class Payment:

    def __init__(self, application_id, amount, payment_method, transaction_ref,
                 status="COMPLETED", payment_id=None, paid_at=None):
        self.payment_id = payment_id
        self.application_id = application_id
        self.amount = amount
        self.payment_method = payment_method
        self.transaction_ref = transaction_ref
        self.status = status
        self.paid_at = paid_at

    @property
    def amount(self):
        return self.__amount

    @amount.setter
    def amount(self, value):
        value = Decimal(str(value))
        if value <= 0:
            raise ValueError("Payment amount must be more than zero.")
        self.__amount = value

    @property
    def payment_method(self):
        return self.__payment_method

    @payment_method.setter
    def payment_method(self, value):
        if value not in PAYMENT_METHODS:
            raise ValueError(f"Payment method must be one of {PAYMENT_METHODS}.")
        self.__payment_method = value

    @property
    def status(self):
        return self.__status

    @status.setter
    def status(self, value):
        if value not in PAYMENT_STATUSES:
            raise ValueError(f"Payment status must be one of {PAYMENT_STATUSES}.")
        self.__status = value

    def is_successful(self):
        return self.status == "COMPLETED"

    def summary_row(self):
        paid = self.paid_at.strftime("%Y-%m-%d %H:%M") if self.paid_at else "-"
        return (self.payment_id, f"{CURRENCY} {self.amount:,.2f}",
                self.payment_method.replace("_", " ").title(),
                self.transaction_ref, self.status, paid)

    @classmethod
    def from_db_row(cls, row):
        return cls(
            payment_id=row["payment_id"], application_id=row["application_id"],
            amount=row["amount"], payment_method=row["payment_method"],
            transaction_ref=row["transaction_ref"], status=row["status"],
            paid_at=row["paid_at"],
        )


# =====================================================================
class Permit:

    def __init__(self, permit_id, permit_number, application_id, issued_by,
                 issue_date, expiry_date, status, holder="", permit_type_name=""):
        self.permit_id = permit_id
        self.permit_number = permit_number
        self.application_id = application_id
        self.issued_by = issued_by
        self.issue_date = issue_date
        self.expiry_date = expiry_date
        self.status = status
        self.holder = holder                      # name, from vw_permit_register
        self.permit_type_name = permit_type_name

    @property
    def status(self):
        return self.__status

    @status.setter
    def status(self, value):
        if value not in PERMIT_STATUSES:
            raise ValueError(f"Permit status must be one of {PERMIT_STATUSES}.")
        self.__status = value

    @property
    def days_left(self):
        return (self.expiry_date - date.today()).days

    def is_valid(self):
        """A permit is valid only if ACTIVE and not past its expiry date."""
        return self.status == "ACTIVE" and self.days_left >= 0

    def is_expiring_soon(self, within_days=30):
        return self.is_valid() and self.days_left <= within_days

    def summary_row(self):
        return (self.permit_id, self.permit_number, self.holder,
                self.permit_type_name, str(self.issue_date),
                str(self.expiry_date), self.days_left, self.status)

    def __str__(self):
        return f"{self.permit_number} - {self.holder} ({self.status}, expires {self.expiry_date})"

    @classmethod
    def from_db_row(cls, row):
        return cls(
            permit_id=row["permit_id"], permit_number=row["permit_number"],
            application_id=row["application_id"], issued_by=row["issued_by"],
            issue_date=row["issue_date"], expiry_date=row["expiry_date"],
            status=row["status"], holder=row.get("holder", ""),
            permit_type_name=row.get("permit_type", ""),
        )
