"""
managers.py
-----------
"Manager" classes connect the OOP objects (models/) to the database (db.py).

Each manager keeps its records IN MEMORY in a DICTIONARY:
        self._records = { id : object, id : object, ... }
A dictionary lets us find any record instantly by its id, e.g.
        applicant = applicant_manager.get(22)

Every manager can:
    load_all()  - read rows from PostgreSQL and turn them into objects
    add()       - INSERT into the database, then store the object in the dictionary
    update()    - UPDATE the database, then the object
    delete()    - DELETE from the database, then remove it from the dictionary
    display()   - print the records as a table (used in the console demo)

OOP concepts shown here:
    - BaseManager is an ABSTRACT class (interface) - children must write load_all().
    - Hierarchical inheritance: 6 managers inherit the shared methods.
    - Data structures: dictionaries, lists, list comprehensions, tuples.
"""

import json
from abc import ABC, abstractmethod

from db import DatabaseError
from models import (Application, BusinessApplicant, IndividualApplicant, Officer,
                    Payment, Permit, PermitType)
from security import PasswordHasher


class AccessDenied(Exception):
    """Raised when the logged-in officer's role does not allow an action."""


class BaseManager(ABC):

    def __init__(self, db):
        self._db = db
        self._records = {}            # DICTIONARY:  id -> object

    @abstractmethod
    def load_all(self):
        """Read all rows from the database into self._records."""

    # ---------- shared methods (inherited by every manager) ----------
    def get(self, record_id):
        return self._records.get(record_id)          # None if not found

    def all(self):
        return list(self._records.values())          # a LIST of the objects

    def __len__(self):                               # lets us write len(manager)
        return len(self._records)

    def search(self, text):
        """LIST COMPREHENSION: keep only the objects whose text matches."""
        text = text.lower().strip()
        return [record for record in self.all() if text in str(record).lower()]

    def display(self, title, headers, records=None):
        """Print records as a simple text table (console demo)."""
        records = self.all() if records is None else records
        rows = [tuple(str(value) for value in r.summary_row()) for r in records]
        widths = [max([len(h)] + [len(row[i]) for row in rows]) for i, h in enumerate(headers)]
        line = "  ".join("-" * w for w in widths)
        print(f"\n{title}  ({len(rows)} records)")
        print("  ".join(h.ljust(w) for h, w in zip(headers, widths)))
        print(line)
        for row in rows:
            print("  ".join(value.ljust(w) for value, w in zip(row, widths)))


# =====================================================================
class LookupData:
    """
    Small reference lists used by drop-down boxes in the GUI.
    Each one is a dictionary  id -> name.
    """

    def __init__(self, db):
        self._db = db
        self.regions = {}
        self.districts = {}
        self.offices = {}

    def load_all(self):
        self.regions = {r["region_id"]: r["region_name"]
                        for r in self._db.fetch_all("SELECT * FROM regions ORDER BY region_id")}
        self.districts = {r["district_id"]: r["district_name"]
                          for r in self._db.fetch_all("SELECT * FROM districts ORDER BY district_name")}
        self.offices = {r["office_id"]: r["office_name"]
                        for r in self._db.fetch_all("SELECT * FROM issuing_offices ORDER BY office_name")}
        return self


# =====================================================================
class PermitTypeManager(BaseManager):

    def load_all(self):
        rows = self._db.fetch_all("SELECT * FROM permit_types ORDER BY permit_type_id")
        # PermitType.from_db_row builds the correct CHILD class for each row
        self._records = {row["permit_type_id"]: PermitType.from_db_row(row) for row in rows}
        return self

    def get_by_code(self, type_code):
        for permit_type in self.all():
            if permit_type.type_code == type_code:
                return permit_type
        return None

    def by_category(self, category):
        return [t for t in self.all() if t.category == category]

    def update_fee(self, permit_type, new_fee):
        self.update(permit_type, new_fee, permit_type.validity_months)

    def update(self, permit_type, new_fee, validity_months):
        """ADMIN: change the fee and validity. The audit trigger records the change."""
        old_fee, old_months = permit_type.base_fee, permit_type.validity_months
        permit_type.base_fee = new_fee                 # setters validate the values
        permit_type.validity_months = validity_months
        try:
            self._db.execute("""
                UPDATE permit_types SET base_fee = %s, validity_months = %s
                WHERE permit_type_id = %s""",
                (permit_type.base_fee, permit_type.validity_months, permit_type.permit_type_id))
        except DatabaseError:
            permit_type.base_fee, permit_type.validity_months = old_fee, old_months
            raise


# =====================================================================
class ApplicantManager(BaseManager):

    def load_all(self):
        rows = self._db.fetch_all("""
            SELECT a.*,
                   i.nin, i.first_name, i.last_name, i.date_of_birth, i.gender,
                   b.business_name, b.registration_number, b.business_sector, b.contact_person
            FROM applicants a
            LEFT JOIN individual_applicants i ON i.applicant_id = a.applicant_id
            LEFT JOIN business_applicants  b ON b.applicant_id = a.applicant_id
            ORDER BY a.applicant_id
        """)
        self._records = {}
        for row in rows:
            if row["applicant_type"] == "INDIVIDUAL":
                applicant = IndividualApplicant.from_db_row(row)
            else:
                applicant = BusinessApplicant.from_db_row(row)
            self._records[applicant.applicant_id] = applicant
        return self

    def individuals(self):
        return [a for a in self.all() if a.applicant_type == "INDIVIDUAL"]

    def businesses(self):
        return [a for a in self.all() if a.applicant_type == "BUSINESS"]

    def add(self, applicant):
        """Saves a NEW applicant using the stored procedures (one transaction)."""
        if isinstance(applicant, IndividualApplicant):
            row = self._db.fetch_one(
                "CALL sp_register_individual(%s, %s, %s, %s, %s, %s, %s, %s, %s, NULL)",
                (applicant.nin, applicant.first_name, applicant.last_name,
                 applicant.date_of_birth, applicant.gender, applicant.phone,
                 applicant.email, applicant.address, applicant.district_id))
        else:
            row = self._db.fetch_one(
                "CALL sp_register_business(%s, %s, %s, %s, %s, %s, %s, %s, NULL)",
                (applicant.business_name, applicant.registration_number,
                 applicant.business_sector, applicant.contact_person, applicant.phone,
                 applicant.email, applicant.address, applicant.district_id))

        applicant.applicant_id = row["p_new_applicant_id"]     # id from PostgreSQL
        self._records[applicant.applicant_id] = applicant
        return applicant

    def update(self, applicant):
        """Updates BOTH tables inside one transaction."""
        with self._db.transaction():
            self._db.execute("""
                UPDATE applicants SET phone = %s, email = %s, address = %s, district_id = %s
                WHERE applicant_id = %s""",
                (applicant.phone, applicant.email, applicant.address,
                 applicant.district_id, applicant.applicant_id))

            if isinstance(applicant, IndividualApplicant):
                self._db.execute("""
                    UPDATE individual_applicants
                    SET nin = %s, first_name = %s, last_name = %s, date_of_birth = %s, gender = %s
                    WHERE applicant_id = %s""",
                    (applicant.nin, applicant.first_name, applicant.last_name,
                     applicant.date_of_birth, applicant.gender, applicant.applicant_id))
            else:
                self._db.execute("""
                    UPDATE business_applicants
                    SET business_name = %s, registration_number = %s,
                        business_sector = %s, contact_person = %s
                    WHERE applicant_id = %s""",
                    (applicant.business_name, applicant.registration_number,
                     applicant.business_sector, applicant.contact_person,
                     applicant.applicant_id))

    def delete(self, applicant_id):
        try:
            # ON DELETE CASCADE removes the matching individual/business row too
            self._db.execute("DELETE FROM applicants WHERE applicant_id = %s", (applicant_id,))
        except DatabaseError as error:
            if "foreign key" in str(error):
                raise DatabaseError("This applicant has applications, so they cannot be deleted.")
            raise
        del self._records[applicant_id]                # remove from the dictionary


# =====================================================================
class OfficerManager(BaseManager):
    """
    Officers, their roles and their logins.
    role_permissions is loaded into a DICTIONARY:  role -> frozenset of permissions
    """

    def __init__(self, db):
        super().__init__(db)
        self.role_permissions = {}

    def load_all(self):
        self.role_permissions = {}
        for row in self._db.fetch_all("SELECT role, permission FROM role_permissions"):
            self.role_permissions.setdefault(row["role"], set()).add(row["permission"])

        rows = self._db.fetch_all("SELECT * FROM officers ORDER BY officer_id")
        self._records = {}
        for row in rows:
            officer = Officer.from_db_row(row)          # Reviewer / Supervisor / Admin
            officer.permissions = self.role_permissions.get(officer.role, ())
            self._records[officer.officer_id] = officer
        return self

    def active(self, office_id=None):
        return [o for o in self.all()
                if o.is_active and (office_id is None or o.office_id == office_id)]

    def by_staff_number(self, staff_number):
        staff_number = (staff_number or "").strip().upper()
        for officer in self.all():
            if officer.staff_number == staff_number:
                return officer
        return None

    # ---------- login ----------
    def authenticate(self, staff_number, password):
        """
        Returns the officer if the staff number and password are correct.
        The SAME message is used for every failure, so nobody can find out
        which staff numbers exist.
        """
        officer = self.by_staff_number(staff_number)
        if officer is None or not officer.check_password(password):
            self._db.execute(
                "INSERT INTO audit_log (officer_id, action, details) VALUES (%s, 'LOGIN_FAILED', %s)",
                (officer.officer_id if officer else None,
                 json.dumps({"staff_number": (staff_number or "").strip().upper()[:15]})))
            raise AccessDenied("Wrong staff number or password.")
        if not officer.is_active:
            raise AccessDenied("This officer account has been deactivated. Contact an administrator.")

        # tell PostgreSQL who is logged in, so triggers can check roles and audit changes
        self._db.set_session_officer(officer.officer_id)
        self._db.execute("UPDATE officers SET last_login = CURRENT_TIMESTAMP WHERE officer_id = %s",
                         (officer.officer_id,))
        self._db.execute("INSERT INTO audit_log (officer_id, action, table_name, record_id) "
                         "VALUES (%s, 'LOGIN', 'officers', %s)", (officer.officer_id, officer.officer_id))
        return officer

    def change_password(self, officer, old_password, new_password):
        if not officer.check_password(old_password):
            raise AccessDenied("Your current password is not correct.")
        if new_password == old_password:
            raise ValueError("The new password must be different from the old one.")
        PasswordHasher.check_strength(new_password)
        self.check_not_shared(officer, new_password)
        new_hash = PasswordHasher.hash(new_password)
        self._db.execute("""
            UPDATE officers SET password_hash = %s, must_change_password = FALSE
            WHERE officer_id = %s""", (new_hash, officer.officer_id))
        officer.set_password_hash(new_hash)
        officer.must_change_password = False

    def check_not_shared(self, officer, new_password):
        """
        Every officer must have their OWN password. Each action is recorded under
        the logged-in officer's name, so two officers must never share one.
        (Hashes use random salts, so we check the new password against each hash.)
        """
        for other in self.all():
            if other.officer_id != officer.officer_id and other.check_password(new_password):
                raise ValueError("This password is already used by another officer. "
                                 "Please choose a different one.")

    def reset_password(self, officer):
        """ADMIN: give the officer a new temporary password (shown once)."""
        temporary = PasswordHasher.temporary_password()
        new_hash = PasswordHasher.hash(temporary)
        self._db.execute("""
            UPDATE officers SET password_hash = %s, must_change_password = TRUE
            WHERE officer_id = %s""", (new_hash, officer.officer_id))
        officer.set_password_hash(new_hash)
        officer.must_change_password = True
        return temporary

    # ---------- CRUD (ADMIN) ----------
    def add(self, officer):
        """Creates the officer with a TEMPORARY password and returns that password."""
        temporary = PasswordHasher.temporary_password()
        officer.set_password_hash(PasswordHasher.hash(temporary))
        row = self._db.fetch_one("""
            INSERT INTO officers (staff_number, first_name, last_name, email, phone, role,
                                  office_id, password_hash, must_change_password)
            VALUES (%s, %s, %s, %s, %s, %s, %s, %s, TRUE)
            RETURNING officer_id""",
            (officer.staff_number, officer.first_name, officer.last_name, officer.email,
             officer.phone, officer.role, officer.office_id, officer.password_hash))
        officer.officer_id = row["officer_id"]
        officer.must_change_password = True
        officer.permissions = self.role_permissions.get(officer.role, ())
        self._records[officer.officer_id] = officer
        return temporary

    def update(self, officer, new_role=None):
        """
        Saves the officer. If the ROLE changes, the object is rebuilt as the
        new class (e.g. a Reviewer object becomes a Supervisor object).
        """
        role = (new_role or officer.role).upper()
        Officer.class_for_role(role)                       # checks the role is valid
        self._db.execute("""
            UPDATE officers SET first_name = %s, last_name = %s, email = %s, phone = %s,
                                role = %s, office_id = %s, is_active = %s
            WHERE officer_id = %s""",
            (officer.first_name, officer.last_name, officer.email, officer.phone,
             role, officer.office_id, officer.is_active, officer.officer_id))
        if role != officer.role:
            row = self._db.fetch_one("SELECT * FROM officers WHERE officer_id = %s",
                                     (officer.officer_id,))
            rebuilt = Officer.from_db_row(row)
            rebuilt.permissions = self.role_permissions.get(role, ())
            self._records[rebuilt.officer_id] = rebuilt
            return rebuilt
        return officer

    def deactivate(self, officer):
        """
        Officers are never DELETED, because their id is kept on old permits
        and history records. Instead we switch them off ("soft delete").
        """
        officer.is_active = False
        self.update(officer)


# =====================================================================
class AuditManager:
    """Reads the audit_log table (written by the database trigger trg_fn_audit)."""

    def __init__(self, db):
        self._db = db

    def recent(self, limit=200, action=None, table_name=None):
        sql = """
            SELECT l.logged_at, COALESCE(o.staff_number, 'database') AS staff_number,
                   COALESCE(o.first_name || ' ' || o.last_name, '-') AS officer,
                   l.action, COALESCE(l.table_name, '-') AS table_name,
                   l.record_id, COALESCE(l.details::TEXT, '') AS details
            FROM audit_log l
            LEFT JOIN officers o ON o.officer_id = l.officer_id
            WHERE (%s IS NULL OR l.action = %s)
              AND (%s IS NULL OR l.table_name = %s)
            ORDER BY l.audit_id DESC
            LIMIT %s"""
        return self._db.fetch_all(sql, (action, action, table_name, table_name, limit))


# =====================================================================
class ApplicationManager(BaseManager):

    def __init__(self, db, applicant_manager, permit_type_manager):
        super().__init__(db)                    # BaseManager sets up _db and _records
        self._applicants = applicant_manager
        self._permit_types = permit_type_manager

    def load_all(self):
        rows = self._db.fetch_all("SELECT * FROM applications ORDER BY application_id")
        self._records = {}
        for row in rows:
            applicant = self._applicants.get(row["applicant_id"])
            permit_type = self._permit_types.get(row["permit_type_id"])
            self._records[row["application_id"]] = Application.from_db_row(row, applicant, permit_type)
        return self

    def by_status(self, *statuses):
        """*statuses collects any number of arguments into a TUPLE."""
        return [a for a in self.all() if a.status in statuses]

    def for_applicant(self, applicant_id):
        return [a for a in self.all() if a.applicant.applicant_id == applicant_id]

    def count_by_status(self):
        """Returns a dictionary like {'ISSUED': 23, 'SUBMITTED': 4, ...}"""
        counts = {}
        for application in self.all():
            counts[application.status] = counts.get(application.status, 0) + 1
        return counts

    def add(self, application):
        # 1. check the rules in Python first (polymorphism: each permit type checks itself)
        ok, message = application.validate()
        if not ok:
            raise ValueError(message)

        # 2. save; the database creates the id, number, status and date
        row = self._db.fetch_one("""
            INSERT INTO applications (applicant_id, permit_type_id, office_id, site_address, purpose)
            VALUES (%s, %s, %s, %s, %s)
            RETURNING application_id, application_number, submitted_at""",
            (application.applicant.applicant_id, application.permit_type.permit_type_id,
             application.office_id, application.site_address, application.purpose))

        application.application_id = row["application_id"]
        application.application_number = row["application_number"]
        application.submitted_at = row["submitted_at"]
        self._records[application.application_id] = application
        return application

    def assign_officer(self, application, officer):
        """Gives the application to an officer and starts the review."""
        if not Application.can_change(application.status, "UNDER_REVIEW"):
            raise ValueError(f"Cannot start review: application is {application.status}.")
        self._db.execute("""
            UPDATE applications SET assigned_officer_id = %s, status = 'UNDER_REVIEW'
            WHERE application_id = %s""",
            (officer.officer_id, application.application_id))
        application.assigned_officer_id = officer.officer_id
        application.change_status("UNDER_REVIEW")

    def change_status(self, application, new_status, notes=None):
        """APPROVE / REJECT / CANCEL. (ISSUED is done by PermitManager.issue.)"""
        if new_status == "ISSUED":
            raise ValueError("Use PermitManager.issue() to issue a permit.")
        if not Application.can_change(application.status, new_status):
            raise ValueError(f"Cannot change status from {application.status} to {new_status}.")

        row = self._db.fetch_one("""
            UPDATE applications SET status = %s, decision_notes = COALESCE(%s, decision_notes)
            WHERE application_id = %s
            RETURNING decided_at""",
            (new_status, notes, application.application_id))
        application.change_status(new_status, notes)
        application.decided_at = row["decided_at"]      # set by the database trigger

    def history(self, application_id):
        """Rows written automatically by the trigger trg_log_status_change."""
        return self._db.fetch_all("""
            SELECT h.changed_at, h.old_status, h.new_status, h.remarks,
                   o.first_name || ' ' || o.last_name AS officer
            FROM application_status_history h
            LEFT JOIN officers o ON o.officer_id = h.changed_by
            WHERE h.application_id = %s
            ORDER BY h.changed_at, h.history_id""", (application_id,))

    def delete(self, application):
        """Only a SUBMITTED application with no payments may be deleted."""
        if application.status != "SUBMITTED":
            raise ValueError("Only SUBMITTED applications can be deleted. Cancel it instead.")
        try:
            self._db.execute("DELETE FROM applications WHERE application_id = %s",
                             (application.application_id,))
        except DatabaseError as error:
            if "foreign key" in str(error):
                raise DatabaseError("This application has payments, so it cannot be deleted.")
            raise
        del self._records[application.application_id]


# =====================================================================
class PaymentManager(BaseManager):

    def load_all(self):
        rows = self._db.fetch_all("SELECT * FROM payments ORDER BY payment_id")
        self._records = {row["payment_id"]: Payment.from_db_row(row) for row in rows}
        return self

    def for_application(self, application_id):
        return [p for p in self.all() if p.application_id == application_id]

    def is_paid(self, application_id):
        return any(p.is_successful() for p in self.for_application(application_id))

    def total_collected(self):
        return sum(p.amount for p in self.all() if p.is_successful())

    def record(self, payment):
        row = self._db.fetch_one("""
            INSERT INTO payments (application_id, amount, payment_method, transaction_ref, status)
            VALUES (%s, %s, %s, %s, %s)
            RETURNING payment_id, paid_at""",
            (payment.application_id, payment.amount, payment.payment_method,
             payment.transaction_ref, payment.status))
        payment.payment_id = row["payment_id"]
        payment.paid_at = row["paid_at"]
        self._records[payment.payment_id] = payment
        return payment

    def update_status(self, payment, new_status):
        """e.g. a PENDING bank transfer is confirmed -> COMPLETED."""
        old_status = payment.status
        payment.status = new_status                   # setter validates the value
        try:
            self._db.execute("UPDATE payments SET status = %s WHERE payment_id = %s",
                             (new_status, payment.payment_id))
        except DatabaseError:
            payment.status = old_status
            raise


# =====================================================================
class PermitManager(BaseManager):

    _SELECT = """
        SELECT p.*, v.holder, v.permit_type
        FROM permits p
        JOIN vw_permit_register v ON v.permit_id = p.permit_id
    """

    def load_all(self):
        rows = self._db.fetch_all(self._SELECT + " ORDER BY p.permit_id")
        self._records = {row["permit_id"]: Permit.from_db_row(row) for row in rows}
        return self

    def _reload(self, permit_id):
        row = self._db.fetch_one(self._SELECT + " WHERE p.permit_id = %s", (permit_id,))
        permit = Permit.from_db_row(row)
        self._records[permit.permit_id] = permit
        return permit

    def for_application(self, application_id):
        for permit in self.all():
            if permit.application_id == application_id:
                return permit
        return None

    def expiring_soon(self, within_days=30):
        soon = [p for p in self.all() if p.is_expiring_soon(within_days)]
        return sorted(soon, key=lambda p: p.days_left)      # nearest first

    def issue(self, application, officer):
        """Calls the stored procedure sp_issue_permit (checks APPROVED + PAID)."""
        row = self._db.fetch_one("CALL sp_issue_permit(%s, %s, NULL)",
                                 (application.application_id, officer.officer_id))
        permit_row = self._db.fetch_one("SELECT permit_id FROM permits WHERE permit_number = %s",
                                        (row["p_permit_number"],))
        application.change_status("ISSUED")
        return self._reload(permit_row["permit_id"])

    def renewal_fee(self, permit):
        """Normal fee, or fee + late penalty (database function fn_renewal_fee)."""
        return self._db.fetch_value("SELECT fn_renewal_fee(%s)", (permit.permit_id,))

    def verify(self, permit_number):
        """Public check of a permit number. Returns a dictionary, or None if it is fake."""
        return self._db.fetch_one("SELECT * FROM fn_verify_permit(%s)", (permit_number,))

    def renew(self, permit, officer, payment_method, transaction_ref):
        """Calls the stored procedure sp_renew_permit (payment + new expiry)."""
        self._db.execute("CALL sp_renew_permit(%s, %s, %s, %s)",
                         (permit.permit_id, officer.officer_id, payment_method, transaction_ref))
        return self._reload(permit.permit_id)

    def set_status(self, permit, new_status):
        """Suspend, revoke or re-activate a permit."""
        old_status = permit.status
        permit.status = new_status                    # setter validates the value
        try:
            self._db.execute("UPDATE permits SET status = %s WHERE permit_id = %s",
                             (new_status, permit.permit_id))
        except DatabaseError:
            permit.status = old_status                # undo the change in memory
            raise

    def mark_expired(self):
        """Calls fn_mark_expired_permits() and reloads. Returns how many changed."""
        changed = self._db.fetch_value("SELECT fn_mark_expired_permits()")
        self.load_all()
        return changed


# =====================================================================
class Reports:
    """Read-only figures for the dashboard, taken from the database VIEWS."""

    def __init__(self, db):
        self._db = db

    def revenue_summary(self):
        return self._db.fetch_all("SELECT * FROM vw_revenue_summary")

    def processing_times(self):
        return self._db.fetch_all("SELECT * FROM vw_processing_times")

    def officer_workload(self):
        return self._db.fetch_all("SELECT * FROM vw_officer_workload")

    def expiring_soon(self):
        return self._db.fetch_all("SELECT * FROM vw_permits_expiring_soon")

    def application_details(self, status=None):
        if status:
            return self._db.fetch_all(
                "SELECT * FROM vw_application_details WHERE status = %s ORDER BY application_id",
                (status,))
        return self._db.fetch_all("SELECT * FROM vw_application_details ORDER BY application_id")
