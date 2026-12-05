"""
main_console.py
---------------
A text-only demo of the whole OOP layer, BEFORE we build the PyQt6 GUI.
Run it with:      python main_console.py

It shows every OOP concept the brief asks for, using the real database.
It runs with auto_commit=False and ROLLS BACK at the end, so it can be run
again and again without changing your data.
"""

from datetime import date

from config import DB_CONFIG
from db import Database, DatabaseError
from managers import (AccessDenied, ApplicantManager, ApplicationManager, AuditManager, LookupData,
                      OfficerManager, PaymentManager, PermitManager,
                      PermitTypeManager, Reports)
from models import (Admin, Applicant, Application, IndividualApplicant, Payment,
                    PermitType)
from models.constants import APPLICATION_STATUSES, PAYMENT_METHODS


def heading(text):
    print("\n" + "=" * 70)
    print(" " + text)
    print("=" * 70)


def main():
    db = Database(DB_CONFIG, auto_commit=False)
    try:
        db.connect()
    except DatabaseError as error:
        print(error)
        return

    try:
        # -------------------------------------------------------------
        heading("1. LOAD DATA FROM POSTGRESQL INTO DICTIONARIES")
        lookups = LookupData(db).load_all()
        permit_types = PermitTypeManager(db).load_all()
        applicants = ApplicantManager(db).load_all()
        officers = OfficerManager(db).load_all()
        applications = ApplicationManager(db, applicants, permit_types).load_all()
        payments = PaymentManager(db).load_all()
        permits = PermitManager(db).load_all()
        audit = AuditManager(db)

        # act as the SUPERVISOR OFF-001. (No password is written in this file:
        # the real login, with a password, happens in the GUI.)
        supervisor = officers.by_staff_number("OFF-001")
        db.set_session_officer(supervisor.officer_id)
        print(f"Working as {supervisor.describe()}")
        print(f"Offices: {len(lookups.offices)}   Permit types: {len(permit_types)}   "
              f"Applicants: {len(applicants)}   Officers: {len(officers)}")
        print(f"Applications: {len(applications)}   Payments: {len(payments)}   "
              f"Permits: {len(permits)}")

        # -------------------------------------------------------------
        heading("2. POLYMORPHISM - each permit type answers in its own way")
        for permit_type in permit_types.all():
            print(f"\n{permit_type.type_name}  [{type(permit_type).__name__}]  {permit_type.fee_text()}")
            for document in permit_type.requirements():
                print(f"    - {document}")

        # -------------------------------------------------------------
        heading("3. INHERITANCE")
        print("IndividualApplicant parents :", [c.__name__ for c in IndividualApplicant.__bases__])
        print("Method resolution order     :", [c.__name__ for c in IndividualApplicant.__mro__])
        sahr = applicants.get(9)
        bakery = applicants.get(22)
        officer = officers.get(3)
        for person_or_business in (sahr, bakery, officer):
            print(" ", person_or_business.describe())        # overridden method
        applicants.display("Individual applicants (first 5)",
                           ("ID", "Name", "Type", "Phone", "Email", "ID document"),
                           applicants.individuals()[:5])

        # -------------------------------------------------------------
        heading("4. ENCAPSULATION - setters protect the data")
        tests = (
            ("Set an invalid phone number",  lambda: setattr(sahr, "phone", "12345")),
            ("Set a negative fee",           lambda: setattr(permit_types.get(1), "base_fee", -50)),
            ("Change an applicant's id",     lambda: setattr(sahr, "applicant_id", 999)),
            ("Set an application's status directly",
                                             lambda: setattr(applications.get(1), "status", "SUBMITTED")),
        )
        for description, action in tests:
            try:
                action()
                print(f"  {description}: ALLOWED (unexpected)")
            except (ValueError, AttributeError) as error:
                print(f"  {description}: BLOCKED -> {error}")

        # -------------------------------------------------------------
        heading("5. CLASS METHODS AND STATIC METHODS")
        print("Applicant objects created so far :", Applicant.objects_created())
        print("is_valid_phone('+232 76 123 456') :", Applicant.is_valid_phone("+232 76 123 456"))
        print("is_valid_phone('0761234')         :", Applicant.is_valid_phone("0761234"))
        print("PermitType.add_months(31 Jan 2026, 1):", PermitType.add_months(date(2026, 1, 31), 1))
        print("Application.can_change('APPROVED', 'SUBMITTED'):",
              Application.can_change("APPROVED", "SUBMITTED"))

        # -------------------------------------------------------------
        heading("6. DATA STRUCTURES - tuples, dictionaries, lists")
        print("Statuses (tuple)        :", APPLICATION_STATUSES)
        print("Payment methods (tuple) :", PAYMENT_METHODS)
        print("Applications by status (dictionary):", applications.count_by_status())
        print("Search 'kamara' (list)  :", [str(a) for a in applicants.search("kamara")])
        print(f"Total collected         : SLE {payments.total_collected():,.2f}")

        # -------------------------------------------------------------
        heading("7. FULL LIFE CYCLE - CRUD through the OOP classes")
        # CREATE an applicant (object first, then saved by the manager)
        foday = IndividualApplicant(
            applicant_id=None, nin="SLN20030214099", first_name="Foday", last_name="Sesay",
            date_of_birth=date(2003, 2, 14), gender="M", phone="+232 76 555 019",
            address="5 Pademba Road, Freetown", district_id=1,
            email="foday.sesay03@gmail.com")
        applicants.add(foday)
        print("Registered     :", foday, "-> id", foday.applicant_id)

        # CREATE an application
        class_b = permit_types.get_by_code("DL-B")
        application = Application(applicant=foday, permit_type=class_b, office_id=1,
                                  purpose="Private car licence")
        print("Eligibility    :", application.validate())
        applications.add(application)
        print("Applied        :", application)

        # UPDATE: assign an officer, pay, approve
        reviewer = officers.get(3)
        applications.assign_officer(application, reviewer)
        print("Under review   :", application.status, "by", reviewer)

        payment = Payment(application.application_id, class_b.base_fee, "ORANGE_MONEY",
                          "OM-261120-PYDEMO")
        payments.record(payment)
        print("Payment        :", payment.summary_row())

        applications.change_status(application, "APPROVED", "Passed road test.")   # by the supervisor
        print("Decision       :", application.status, "on", application.decided_at)

        # ISSUE the permit (stored procedure)
        permit = permits.issue(application, supervisor)      # only supervisors/admins may issue
        print("Permit issued  :", permit, f"({permit.days_left} days left)")

        print("History written by the database trigger:")
        for step in applications.history(application.application_id):
            print(f"    {str(step['old_status'] or '-'):<13} -> {step['new_status']:<13} {step['remarks']}")

        # -------------------------------------------------------------
        heading("8. RULES CHECKED IN PYTHON *AND* IN THE DATABASE")
        try:
            applications.add(Application(applicant=bakery, permit_type=class_b, office_id=3))
        except ValueError as error:
            print("  Business applying for a driving licence: BLOCKED ->", error)
        try:
            applications.change_status(applications.get(2), "SUBMITTED")
        except ValueError as error:
            print("  Change an ISSUED application back      : BLOCKED ->", error)
        try:
            permits.issue(applications.get(31), officers.get(2))
        except DatabaseError as error:
            print("  A REVIEWER issues a permit             : BLOCKED by database ->", error)
        try:
            permits.issue(applications.get(33), officers.get(10))
        except DatabaseError as error:
            print("  Issue an unapproved application        : BLOCKED by database ->", error)
        try:
            permits.renew(permits.get(23), officers.get(10), "CASH", "CSH-PYDEMO-01")
        except DatabaseError as error:
            print("  Renew a revoked permit                 : BLOCKED by database ->", error)

        # -------------------------------------------------------------
        heading("9. RENEW AN EXPIRED PERMIT")
        old_permit = permits.get(3)
        print("Before :", old_permit)
        print(f"Renewal fee with late penalty: SLE {permits.renewal_fee(old_permit):,.2f}")
        renewed = permits.renew(old_permit, officers.get(10), "AFRIMONEY", "AM-261120-PYDEMO")
        print("After  :", renewed)

        # -------------------------------------------------------------
        heading("10. REPORTS FROM DATABASE VIEWS")
        print("Expiring within 30 days:")
        for p in permits.expiring_soon():
            print(f"    {p.permit_number}  {p.holder:<28} {p.days_left} days")
        print("Revenue by office and category:")
        for row in Reports(db).revenue_summary():
            print(f"    {row['office_name']:<36} {row['category']:<9} SLE {row['total_sle']:>10,.2f}")

        # -------------------------------------------------------------
        heading("11. ROLES - MULTILEVEL INHERITANCE + PERMISSIONS FROM THE DATABASE")
        print("Admin class chain:", " -> ".join(c.__name__ for c in Admin.__mro__[:-2]))
        for staff in ("OFF-002", "OFF-001", "OFF-010"):
            o = officers.by_staff_number(staff)
            print(f"\n{o.describe()}  [{type(o).__name__}]  office scope: "
                  f"{lookups.offices.get(o.office_scope(), 'ALL OFFICES')}")
            print(f"    can issue permits: {o.can('ISSUE_PERMIT')}   can revoke: {o.can('REVOKE_PERMIT')}"
                  f"   duties: {len(o.responsibilities())}")
        try:
            officers.authenticate("OFF-002", "wrong-password")
        except AccessDenied as error:
            print("\nWrong password                      : BLOCKED ->", error)

        # -------------------------------------------------------------
        heading("12. PERMIT VERIFICATION AND THE AUDIT LOG")
        for number in ("DL-2025-00001", "DL-2025-00003", "BL-2026-00006", "XX-0000-00000"):
            result = permits.verify(number)
            print(f"  {number:<15} ->", f"{result['verdict']:<8} {result['holder']}" if result else "NOT FOUND (fake)")
        print("\nLatest audit log entries (written by the database):")
        for entry in audit.recent(limit=5):
            print(f"    {entry['staff_number']:<9} {entry['action']:<13} {entry['table_name']:<10} "
                  f"record {entry['record_id']}")

    finally:
        db.rollback()          # undo every change made by this demo
        db.close()
        print("\nDemo finished - all changes rolled back.")


if __name__ == "__main__":
    main()
