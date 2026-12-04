r"""
applicant.py
------------
The applicant classes. They mirror the three database tables:

        applicants  (parent table)           Applicant  (ABSTRACT parent class)
          /           \                        /                 \
 individual_    business_          IndividualApplicant      BusinessApplicant
 applicants     applicants         (also inherits Person)

OOP concepts shown here:
    - Abstract base class (ABC) with abstract methods = an "interface":
      every child class MUST provide display_name(), id_document(), ...
    - Hierarchical inheritance: two children share one parent (Applicant).
    - Multiple inheritance: IndividualApplicant(Applicant, Person).
    - Method overriding + polymorphism: each child answers display_name()
      in its own way.
    - Encapsulation with private attributes and @property.
    - Class attribute + class method (counting objects), static methods
      (phone/email validation), and a class method "factory" from_db_row().
"""

import re
from abc import ABC, abstractmethod
from datetime import date

from models.constants import GENDERS
from models.person import Person


class Applicant(ABC):
    """Common details shared by EVERY applicant (person or business)."""

    # CLASS attribute: shared by all objects, counts how many were created.
    _objects_created = 0

    def __init__(self, applicant_id, phone, address, district_id,
                 email=None, registered_at=None):
        self.__applicant_id = applicant_id      # private: read through property
        self.phone = phone                      # uses the setter (validated)
        self.email = email                      # uses the setter (validated)
        self.address = address
        self.district_id = district_id
        self.registered_at = registered_at
        Applicant._objects_created += 1

    # ---------- applicant_id: can only be set ONCE ----------
    @property
    def applicant_id(self):
        return self.__applicant_id

    @applicant_id.setter
    def applicant_id(self, value):
        # A new applicant has no id until the database gives it one.
        if self.__applicant_id is not None:
            raise AttributeError("applicant_id cannot be changed once set.")
        self.__applicant_id = value

    # ---------- phone (validated) ----------
    @property
    def phone(self):
        return self.__phone

    @phone.setter
    def phone(self, value):
        if not Applicant.is_valid_phone(value):
            raise ValueError("Phone must be a Sierra Leone number like +232 76 123 456.")
        self.__phone = value.strip()

    # ---------- email (optional, validated) ----------
    @property
    def email(self):
        return self.__email

    @email.setter
    def email(self, value):
        value = (value or "").strip() or None      # empty text becomes None
        if value is not None and not Applicant.is_valid_email(value):
            raise ValueError(f"'{value}' is not a valid email address.")
        self.__email = value

    # ---------- static methods (helpers that need no object) ----------
    @staticmethod
    def is_valid_phone(phone):
        """+232 followed by 8 digits. Spaces are allowed."""
        digits = (phone or "").replace(" ", "")
        return re.fullmatch(r"\+232\d{8}", digits) is not None

    @staticmethod
    def is_valid_email(email):
        return re.fullmatch(r"[^@\s]+@[^@\s]+\.[A-Za-z]{2,}", email) is not None

    # ---------- class method ----------
    @classmethod
    def objects_created(cls):
        """A CLASS method receives the class (cls), not one object."""
        return Applicant._objects_created

    # ---------- ABSTRACT methods: every child MUST write its own ----------
    @property
    @abstractmethod
    def applicant_type(self):
        """'INDIVIDUAL' or 'BUSINESS'"""

    @abstractmethod
    def display_name(self):
        """The name to show on screens and permits."""

    @abstractmethod
    def id_document(self):
        """The applicant's identity document, e.g. 'NIN: SLN...'."""

    # ---------- normal (instance) methods shared by all children ----------
    def summary_row(self):
        """One row for the GUI table (a tuple, because it is read-only)."""
        return (self.applicant_id, self.display_name(), self.applicant_type,
                self.phone, self.email or "-", self.id_document())

    def __str__(self):
        return f"{self.display_name()} ({self.applicant_type})"


# =====================================================================
class IndividualApplicant(Applicant, Person):
    """
    A PERSON who applies. MULTIPLE inheritance:
        - from Applicant -> phone, email, address ...
        - from Person    -> first_name, last_name, full_name
    """

    def __init__(self, applicant_id, nin, first_name, last_name, date_of_birth,
                 gender, phone, address, district_id, email=None, registered_at=None):
        # The two parents need DIFFERENT arguments, so we call each
        # parent's __init__ directly by name instead of using super().
        Applicant.__init__(self, applicant_id, phone, address, district_id,
                           email, registered_at)
        Person.__init__(self, first_name, last_name)
        self.nin = nin
        self.date_of_birth = date_of_birth
        self.gender = gender

    @property
    def nin(self):
        return self.__nin

    @nin.setter
    def nin(self, value):
        value = (value or "").strip().upper()
        if not re.fullmatch(r"[A-Z0-9]{6,20}", value):
            raise ValueError("NIN must be 6-20 letters/numbers.")
        self.__nin = value

    @property
    def date_of_birth(self):
        return self.__date_of_birth

    @date_of_birth.setter
    def date_of_birth(self, value):
        if not isinstance(value, date) or value >= date.today():
            raise ValueError("Date of birth must be a date in the past.")
        self.__date_of_birth = value

    @property
    def gender(self):
        return self.__gender

    @gender.setter
    def gender(self, value):
        if value not in GENDERS:
            raise ValueError(f"Gender must be one of {GENDERS}.")
        self.__gender = value

    @property
    def age(self):
        """Calculated property - age in full years today."""
        today = date.today()
        had_birthday = (today.month, today.day) >= (self.date_of_birth.month,
                                                    self.date_of_birth.day)
        return today.year - self.date_of_birth.year - (0 if had_birthday else 1)

    # ----- implementing the abstract methods (overriding) -----
    @property
    def applicant_type(self):
        return "INDIVIDUAL"

    def display_name(self):
        return self.full_name               # comes from Person

    def id_document(self):
        return f"NIN: {self.nin}"

    def describe(self):                     # overrides Person.describe()
        return f"Individual applicant {self.full_name}, age {self.age}"

    # ----- class method "factory": build an object from a database row -----
    @classmethod
    def from_db_row(cls, row):
        return cls(
            applicant_id=row["applicant_id"], nin=row["nin"],
            first_name=row["first_name"], last_name=row["last_name"],
            date_of_birth=row["date_of_birth"], gender=row["gender"],
            phone=row["phone"], address=row["address"],
            district_id=row["district_id"], email=row["email"],
            registered_at=row["registered_at"],
        )


# =====================================================================
class BusinessApplicant(Applicant):
    """A BUSINESS that applies. SINGLE inheritance from Applicant."""

    def __init__(self, applicant_id, business_name, registration_number,
                 business_sector, contact_person, phone, address, district_id,
                 email=None, registered_at=None):
        # super() calls the PARENT class's __init__ (Applicant)
        super().__init__(applicant_id, phone, address, district_id,
                         email, registered_at)
        self.business_name = business_name
        self.registration_number = registration_number
        self.business_sector = business_sector
        self.contact_person = contact_person

    @property
    def business_name(self):
        return self.__business_name

    @business_name.setter
    def business_name(self, value):
        value = (value or "").strip()
        if len(value) < 2:
            raise ValueError("Business name is too short.")
        self.__business_name = value

    @property
    def registration_number(self):
        return self.__registration_number

    @registration_number.setter
    def registration_number(self, value):
        value = (value or "").strip().upper()
        if not value:
            raise ValueError("Registration number is required.")
        self.__registration_number = value

    # ----- implementing the abstract methods (overriding) -----
    @property
    def applicant_type(self):
        return "BUSINESS"

    def display_name(self):
        return self.business_name

    def id_document(self):
        return f"Reg No: {self.registration_number}"

    def describe(self):
        return f"Business applicant {self.business_name} ({self.business_sector})"

    @classmethod
    def from_db_row(cls, row):
        return cls(
            applicant_id=row["applicant_id"], business_name=row["business_name"],
            registration_number=row["registration_number"],
            business_sector=row["business_sector"],
            contact_person=row["contact_person"], phone=row["phone"],
            address=row["address"], district_id=row["district_id"],
            email=row["email"], registered_at=row["registered_at"],
        )
