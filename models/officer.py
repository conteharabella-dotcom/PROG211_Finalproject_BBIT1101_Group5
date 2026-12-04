"""
officer.py
----------
The officer classes - one class per ROLE:

        Person
          |
       Officer   (ABSTRACT)      single inheritance from Person
          |
       Reviewer                  front desk: register, submit, review, take payments
          |
      Supervisor                 + approve/reject, issue, renew, suspend
          |
        Admin                    + revoke, delete, officers, fees, audit log, ALL offices

This is MULTILEVEL inheritance: Admin -> Supervisor -> Reviewer -> Officer -> Person.
Each level ADDS to its parent, using super():
    Supervisor.responsibilities() = Reviewer.responsibilities() + its own

The exact permissions (e.g. 'ISSUE_PERMIT') come from the database table
role_permissions, so they are checked the same way in Python and in PostgreSQL.

OOP concepts shown here:
    - abstract base class, multilevel inheritance, super() chaining
    - polymorphism: office_scope() and responsibilities() differ per role
    - encapsulation: the password hash is private and can only be CHECKED
    - factory class methods: from_db_row() / create() build the right class
"""

from abc import ABC, abstractmethod

from models.constants import OFFICER_ROLES
from models.person import Person
from security import PasswordHasher


class Officer(Person, ABC):

    ROLE = None                         # each child class sets its role name

    def __init__(self, officer_id, staff_number, first_name, last_name, email,
                 office_id, phone=None, is_active=True, password_hash=None,
                 must_change_password=False, last_login=None):
        super().__init__(first_name, last_name)       # Person handles the names
        self.__officer_id = officer_id
        self.staff_number = staff_number
        self.email = email
        self.phone = phone
        self.office_id = office_id
        self.is_active = is_active
        self.__password_hash = password_hash          # PRIVATE - never shown
        self.must_change_password = must_change_password
        self.last_login = last_login
        self.__permissions = frozenset()              # filled in from the database

    # ---------- identity ----------
    @property
    def officer_id(self):
        return self.__officer_id

    @officer_id.setter
    def officer_id(self, value):
        if self.__officer_id is not None:
            raise AttributeError("officer_id cannot be changed once set.")
        self.__officer_id = value

    @property
    def role(self):
        """Read-only: the role is decided by the CLASS (Reviewer, Supervisor, Admin)."""
        return self.ROLE

    # ---------- password (encapsulation) ----------
    def check_password(self, password):
        """We can CHECK a password, but there is no way to READ it."""
        return PasswordHasher.verify(password, self.__password_hash)

    def set_password_hash(self, new_hash):
        self.__password_hash = new_hash

    @property
    def password_hash(self):
        return self.__password_hash

    # ---------- permissions ----------
    @property
    def permissions(self):
        return self.__permissions

    @permissions.setter
    def permissions(self, values):
        self.__permissions = frozenset(values)          # frozenset = cannot be changed

    def can(self, permission):
        """e.g. officer.can('ISSUE_PERMIT') -> True / False"""
        return self.is_active and permission in self.__permissions

    # ---------- behaviour that changes per role (polymorphism) ----------
    def office_scope(self):
        """Which office's records this officer may see. None = every office."""
        return self.office_id

    @abstractmethod
    def responsibilities(self):
        """A tuple of plain-English duties, shown on the Dashboard."""

    # ---------- shared ----------
    @property
    def role_title(self):
        return self.ROLE.title()

    def describe(self):                                  # overrides Person.describe()
        status = "active" if self.is_active else "inactive"
        return f"{self.role_title} {self.full_name} ({self.staff_number}, {status})"

    def __str__(self):
        return f"{self.full_name} [{self.staff_number}]"

    def summary_row(self):
        last = self.last_login.strftime("%Y-%m-%d %H:%M") if self.last_login else "never"
        return (self.officer_id, self.staff_number, self.full_name, self.role,
                self.email, "Yes" if self.is_active else "No", last)

    # ---------- FACTORY class methods ----------
    @staticmethod
    def class_for_role(role):
        classes = {"REVIEWER": Reviewer, "SUPERVISOR": Supervisor, "ADMIN": Admin}
        role = (role or "").upper()
        if role not in OFFICER_ROLES:
            raise ValueError(f"Role must be one of {OFFICER_ROLES}.")
        return classes[role]

    @classmethod
    def create(cls, role, **details):
        """Build a NEW officer of the right class, e.g. Officer.create('ADMIN', ...)."""
        return Officer.class_for_role(role)(**details)

    @classmethod
    def from_db_row(cls, row):
        """Build a Reviewer, Supervisor or Admin object from a database row."""
        return Officer.create(
            row["role"],
            officer_id=row["officer_id"], staff_number=row["staff_number"],
            first_name=row["first_name"], last_name=row["last_name"],
            email=row["email"], office_id=row["office_id"], phone=row["phone"],
            is_active=row["is_active"], password_hash=row.get("password_hash"),
            must_change_password=row.get("must_change_password", False),
            last_login=row.get("last_login"),
        )


# =====================================================================
class Reviewer(Officer):
    ROLE = "REVIEWER"

    def responsibilities(self):
        return ("Register individual and business applicants",
                "Submit new applications for your office",
                "Start reviewing applications (assigned to yourself)",
                "Record payments (cash, Orange Money, Afrimoney, bank)",
                "Verify permits and print permit certificates")


class Supervisor(Reviewer):
    ROLE = "SUPERVISOR"

    def responsibilities(self):
        # super() = everything a Reviewer does, then the extra duties
        return super().responsibilities() + (
            "Assign applications to any officer in your office",
            "Approve, reject or cancel applications",
            "Confirm pending payments",
            "Issue, renew, suspend and re-activate permits",
            "See office reports (workload, processing times)")


class Admin(Supervisor):
    ROLE = "ADMIN"

    def office_scope(self):
        """An admin works across the whole country: every office."""
        return None

    def responsibilities(self):
        return super().responsibilities() + (
            "See and manage ALL offices",
            "Revoke permits and delete records",
            "Create officers, change roles, reset passwords, deactivate accounts",
            "Change permit fees and validity periods",
            "View the audit log of every change",
            "Run maintenance (mark expired permits)")
