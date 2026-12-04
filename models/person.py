"""
person.py
---------
class Person - the simplest parent class in the system.

Anyone with a first and last name is a Person:
    Person  <--  Officer               (SINGLE inheritance)
    Person  <--  IndividualApplicant   (one of TWO parents: MULTIPLE inheritance)

OOP concepts shown here:
    - Encapsulation: names are stored in "private" attributes (__first_name)
      and can only be read/changed through @property getters and setters.
    - The setter VALIDATES the value before saving it.
"""


class Person:
    def __init__(self, first_name, last_name):
        # These lines call the SETTERS below, so the names are validated.
        self.first_name = first_name
        self.last_name = last_name

    # ---------- first_name ----------
    @property
    def first_name(self):
        """Getter: lets other code READ the first name."""
        return self.__first_name

    @first_name.setter
    def first_name(self, value):
        """Setter: checks the value before it is stored."""
        self.__first_name = Person._clean_name(value, "First name")

    # ---------- last_name ----------
    @property
    def last_name(self):
        return self.__last_name

    @last_name.setter
    def last_name(self, value):
        self.__last_name = Person._clean_name(value, "Last name")

    # ---------- read-only property (no setter) ----------
    @property
    def full_name(self):
        return f"{self.first_name} {self.last_name}"

    # ---------- static method ----------
    @staticmethod
    def _clean_name(value, label):
        """
        A STATIC method does not use self or cls - it is just a helper
        function that belongs to the class. Here it tidies and checks a name.
        """
        value = (value or "").strip()
        if not value:
            raise ValueError(f"{label} cannot be empty.")
        if any(ch.isdigit() for ch in value):
            raise ValueError(f"{label} cannot contain numbers.")
        return value

    def describe(self):
        """Child classes OVERRIDE this method (polymorphism)."""
        return f"Person: {self.full_name}"

    def __str__(self):
        return self.full_name
