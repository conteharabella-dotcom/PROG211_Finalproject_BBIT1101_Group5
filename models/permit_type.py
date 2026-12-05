r"""
permit_type.py
--------------
The permit type classes - the best place to see POLYMORPHISM.

                    PermitType  (ABSTRACT)
                 /       |         \
     BusinessLicence  BuildingPermit  DrivingLicence

Every child answers the SAME questions in its OWN way:
    category           -> 'BUSINESS' / 'BUILDING' / 'DRIVING'
    requirements()     -> the documents the applicant must bring
    check_eligibility()-> can THIS applicant apply for THIS permit?

So the rest of the program can write
        ok, message = permit_type.check_eligibility(applicant)
without caring which kind of permit it is. That is polymorphism.
"""

import calendar
from abc import ABC, abstractmethod
from datetime import date
from decimal import Decimal

from models.constants import CURRENCY, DRIVING_MIN_AGES


class PermitType(ABC):

    def __init__(self, permit_type_id, type_code, type_name, base_fee,
                 validity_months, description=""):
        self.permit_type_id = permit_type_id
        self.type_code = type_code
        self.type_name = type_name
        self.base_fee = base_fee                 # validated by the setter
        self.validity_months = validity_months
        self.description = description or ""

    # ---------- encapsulated fee ----------
    @property
    def base_fee(self):
        return self.__base_fee

    @base_fee.setter
    def base_fee(self, value):
        value = Decimal(str(value))
        if value < 0:
            raise ValueError("Fee cannot be negative.")
        self.__base_fee = value

    @property
    def validity_months(self):
        return self.__validity_months

    @validity_months.setter
    def validity_months(self, value):
        if int(value) <= 0:
            raise ValueError("Validity must be at least 1 month.")
        self.__validity_months = int(value)

    # ---------- ABSTRACT: children MUST implement ----------
    @property
    @abstractmethod
    def category(self):
        """'BUSINESS', 'BUILDING' or 'DRIVING'"""

    @abstractmethod
    def requirements(self):
        """Return a tuple of documents the applicant must provide."""

    @abstractmethod
    def check_eligibility(self, applicant, site_address=None):
        """Return (True, 'OK') or (False, 'reason')."""

    # ---------- shared (concrete) methods ----------
    def calculate_expiry(self, issue_date):
        """Same rule as the database function fn_calculate_expiry."""
        return PermitType.add_months(issue_date, self.validity_months)

    def fee_text(self):
        return f"{CURRENCY} {self.base_fee:,.2f}"

    def summary_row(self):
        return (self.type_code, self.type_name, self.category,
                self.fee_text(), f"{self.validity_months} months")

    def __str__(self):
        return f"{self.type_name} ({self.fee_text()})"

    @staticmethod
    def add_months(start, months):
        """Add months to a date, e.g. 31 Jan + 1 month = 28/29 Feb."""
        month_index = start.month - 1 + months
        year = start.year + month_index // 12
        month = month_index % 12 + 1
        last_day = calendar.monthrange(year, month)[1]
        return date(year, month, min(start.day, last_day))

    # ---------- FACTORY class method ----------
    @classmethod
    def from_db_row(cls, row):
        """
        Builds the RIGHT child class from a database row, based on its
        category. The caller always gets a PermitType, but the actual object
        is a BusinessLicence, BuildingPermit or DrivingLicence.
        """
        child_classes = {                     # dictionary: category -> class
            "BUSINESS": BusinessLicence,
            "BUILDING": BuildingPermit,
            "DRIVING":  DrivingLicence,
        }
        child_class = child_classes[row["category"]]
        return child_class(
            permit_type_id=row["permit_type_id"], type_code=row["type_code"],
            type_name=row["type_name"], base_fee=row["base_fee"],
            validity_months=row["validity_months"],
            description=row["description"],
        )


# =====================================================================
class BusinessLicence(PermitType):

    @property
    def category(self):
        return "BUSINESS"

    def requirements(self):
        return ("Business registration certificate",
                "Tax clearance certificate",
                "Address of the business premises")

    def check_eligibility(self, applicant, site_address=None):
        if not site_address:
            return False, "A business licence needs the address of the premises."
        return True, "OK"


# =====================================================================
class BuildingPermit(PermitType):

    @property
    def category(self):
        return "BUILDING"

    def requirements(self):
        documents = ["Architectural drawings",
                     "Land title or survey plan",
                     "Address of the building site"]
        if self.type_code == "BP-COM":            # commercial buildings need more
            documents.append("Structural engineer's report")
        return tuple(documents)

    def check_eligibility(self, applicant, site_address=None):
        if not site_address:
            return False, "A building permit needs the address of the site."
        return True, "OK"


# =====================================================================
class DrivingLicence(PermitType):

    @property
    def category(self):
        return "DRIVING"

    @property
    def is_learner(self):
        return self.type_code == "DL-LRN"

    @property
    def minimum_age(self):
        learner_age, full_age = DRIVING_MIN_AGES     # "unpacking" a tuple
        return learner_age if self.is_learner else full_age

    def requirements(self):
        documents = ("Medical and eye test certificate", "Two passport photos")
        if not self.is_learner:
            documents += ("Road test pass slip",)       # joining two tuples
        return documents

    def check_eligibility(self, applicant, site_address=None):
        # Same rules as the database trigger trg_check_eligibility
        if applicant.applicant_type != "INDIVIDUAL":
            return False, "Driving permits are only for individuals, not businesses."
        if applicant.age < self.minimum_age:
            return False, (f"{applicant.full_name} is {applicant.age}; "
                           f"the minimum age is {self.minimum_age}.")
        return True, "OK"
