"""
context.py
----------
class AppContext - one object that holds everything the screens share:
the database connection, all the managers, and the officer who logged in.

Every page receives the SAME AppContext, so when one page adds a record,
the other pages see it too.

It also answers the two ROLE questions every screen asks:
    context.can("ISSUE_PERMIT")     -> may the logged-in officer do this?
    context.in_scope(office_id)     -> may they see this office's records?
"""

from managers import (AccessDenied, ApplicantManager, ApplicationManager,
                      AuditManager, LookupData, OfficerManager, PaymentManager,
                      PermitManager, PermitTypeManager, Reports)


class AppContext:

    def __init__(self, db):
        self.db = db
        self.current_officer = None          # set after a successful login

        self.lookups = LookupData(db)
        self.permit_types = PermitTypeManager(db)
        self.applicants = ApplicantManager(db)
        self.officers = OfficerManager(db)
        self.applications = ApplicationManager(db, self.applicants, self.permit_types)
        self.payments = PaymentManager(db)
        self.permits = PermitManager(db)
        self.reports = Reports(db)
        self.audit = AuditManager(db)

    def reload_all(self):
        """
        Re-read everything from PostgreSQL. Called at start-up, by the
        Refresh button, and after an error, so the screens always match
        the database. The ORDER matters: applications need applicants and
        permit types to be loaded first.
        """
        self.lookups.load_all()
        self.permit_types.load_all()
        self.applicants.load_all()
        self.officers.load_all()
        self.applications.load_all()
        self.payments.load_all()
        self.permits.load_all()
        # the officer objects were rebuilt - keep pointing at the logged-in one
        if self.current_officer is not None:
            self.current_officer = self.officers.get(self.current_officer.officer_id)

    # role checks 
    def can(self, permission):
        officer = self.current_officer
        return officer is not None and officer.can(permission)

    def require(self, permission):
        """Stop an action the officer's role does not allow."""
        if not self.can(permission):
            raise AccessDenied(f"Your role ({self.current_officer.role_title}) is not allowed to do this.")

    def scope_office(self):
        """None = all offices (admin), otherwise the officer's own office id."""
        return self.current_officer.office_scope() if self.current_officer else None

    def in_scope(self, office_id):
        scope = self.scope_office()
        return scope is None or office_id == scope

    def scope_label(self):
        scope = self.scope_office()
        return "All offices" if scope is None else self.lookups.offices.get(scope, "")
