"""
The 'models' package holds all the OOP classes.
Importing them here lets other files write:
    from models import IndividualApplicant, DrivingLicence, ...
"""

from models.person import Person
from models.applicant import Applicant, IndividualApplicant, BusinessApplicant
from models.officer import Officer, Reviewer, Supervisor, Admin
from models.permit_type import PermitType, BusinessLicence, BuildingPermit, DrivingLicence
from models.application import Application, Payment, Permit
