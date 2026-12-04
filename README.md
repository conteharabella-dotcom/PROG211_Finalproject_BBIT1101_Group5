Digital Permit & License Management System

A desktop application that lets licensing offices in Sierra Leone receive, review, approve, issue and renew business licences, building permits and driving licences on a computer instead of on paper.

Built with Python (OOP), PyQt6 and PostgreSQL.

Module: PROG211 – Object-Oriented Programming 1
Lecturer: Alusine Lavalie
Institution: Limkokwing University of Creative Technology, Sierra Leone 
Linked module: DCOMP114 – Database Systems (same project, database back end) 
Licence MIT (see [‘LICENSE’](LICENSE)) 

 Group members
Saffie Ella Conteh      905005470
Joseph Robert Sumaila   905005710
Francess Glennis Jones  905006191
Joshua Samura           905006038
Judith Hazeley.         905006508


1.	The problem and our solution

In many offices, permit applications are still handled on paper. Files get lost, applicants travel several times to ask about progress, nobody can easily tell which permits have expired, and payments are hard to trace.

Our system provides:

One register of applicants, both individuals (with their NIN) and businesses (with their registration number).
Online application tracking, with a clear life cycle: ‘SUBMITTED → UNDER_REVIEW → APPROVED → ISSUED’ (or ‘REJECTED’ / ‘CANCELLED’).
Payment recording for cash, Orange Money, Afrimoney and bank transfer.
Automatic permit numbers and expiry dates, plus renewals.
A full audit trail. Every status change is recorded automatically.
A dashboard showing pending work, permits expiring soon and money collected.


2.	Features

Screen and what it does
Login: An officer logs in with their staff number 
Dashboard: Totals, permits expiring within 30 days, officer workload 
Applicants: Add / update / delete / search individuals and businesses 
Applications: Submit an application; the fee and required documents update for each permit type; start review, approve, reject, cancel, issue a permit, view history 
Payments: Record payments (the amount fills in from the fee); confirm or fail pending payments 
Permits: Filter, renew, suspend, revoke, re-activate, mark expired 
Verify Permit: Check any permit number: VALID, EXPIRED, SUSPENDED, REVOKED or FAKE 
Permit Types & Fees: Change fees and validity periods (admin only, audit-logged) 
Officers & Roles: Create officers with temporary passwords, change roles, reset passwords, deactivate; permission matrix (admin only) 
Audit Log: Who changed what and when, with old and new values (admin only) 

Only the actions allowed for an application's current status and the officer's role are enabled, and every error is shown as a friendly message instead of crashing the app.

Roles: who can do what

|Reviewer (`OFF-002`) | Supervisor (`OFF-001`) | Admin (`OFF-010`) |
| Sees | Own office | Own office | All offices |
| Register applicants, submit, start review (self), record payments, verify, print | can | can | can |
| Approve / reject / cancel, confirm payments, issue / renew / suspend permits, office reports | cannot | can | can|
| Revoke permits, delete records, manage officers and fees, audit log, maintenance | cannot | cannot | can |

Roles are enforced in three layers: the screens (hidden or disabled buttons), Python (‘Officer.can()’, ‘AppContext.require()’) and PostgreSQL (‘fn_has_permission()’ inside procedures and triggers). Full details: [‘docs/03_roles_and_features.md’](docs/03_roles_and_features.md).

What makes this system unique

Secure login: PBKDF2-hashed passwords, temporary passwords for new officers, forced change at first login, lock after 5 failed attempts.
Automatic audit trail of permits, payments, officers and fees: who, what, when, and old → new values.
Public permit verification to catch fake or revoked permits.
Late renewal penalty: +10% per month late, maximum +50%.
Printable permit certificates.
Processing-time report per office, an "Assigned to me" counter, and a My Role panel.


3.	How the OOP brief requirements are met

Requirement and where it is in the code 
Classes & objects (at least 4) | 45 classes: 15 in ‘models/’, 11 in ‘managers.py’, 2 in ‘db.py’, 1 in ‘security.py’, 16 in ‘gui/’ 
Instance, class and static methods | Instance: ‘Permit.is_valid()’, ‘Application.change_status()’. Class: ‘from_db_row()’, ‘Applicant.objects_created()’. Static: ‘Applicant.is_valid_phone()’, ‘PermitType.add_months()’, ‘Application.can_change()’
 
Data structures  

Every manager stores objects in a dictionary ‘{id: object}’; lists and list comprehensions for searching and filtering; tuples for fixed values in ‘models/constants.py’

Encapsulation: Private attributes (‘__phone’, ‘__base_fee’, ‘__status’ …) with ‘@property’ getters and validating setters 

Inheritance- Single: ‘Officer(Person)’ Multiple:’IndividualApplicant(Applicant, Person)’. Multilevel: Person → Officer → Reviewer → Supervisor → Admin’. Hierarchical: ‘Applicant’ → 2 children, ‘PermitType’ → 3 children, ‘BaseManager’ → 6 children, ‘BasePage’ → 6 GUI pages  ‘super()’ and overriding ‘super().__init__()’ in ‘Officer’, ‘BusinessApplicant’, ‘ApplicationManager’ and every GUI page; ‘describe()’, ‘__str__()’ and ‘refresh()’ are overridden.

Polymorphism & interfaces: Abstract base classes ‘Applicant’, ‘PermitType’, ‘BaseManager’. Each permit type has its own ‘requirements()’ and ‘check_eligibility()’, so a driving licence checks age while a building permit checks the site address.

GUI (PyQt6) ‘gui/’ folder: forms, tables, and CRUD buttons connected to PostgreSQL.

Database integration ‘db.py’ uses psycopg2 with ‘%s’ placeholders (protects against SQL injection) and calls our stored procedures, functions and views.

The UML class diagram is in [‘docs/class_diagram.png’](docs/class_diagram.png), and a detailed explanation is in [‘docs/02_oop_design.md’](docs/02_oop_design.md).


4.	Digital Public Goods (DPG) alignment

We followed the Digital Public Goods Standard so that any government office could reuse this system.

 DPG indicator | How this project meets it |
1.	Relevance to the SDGs: SDG 16 (Peace, Justice and Strong Institutions) transparent, accountable public services with a full audit trail. SDG 8 (Decent Work and Economic Growth): faster business licensing helps small traders formalize. SDG 11 (Sustainable Cities): building permits support planned, safer construction.

2.	Open licensing: Released under the MIT licence (an approved open-source licence) 
3.	Clear ownership: Copyright is held by the project group, named in this README and in ‘LICENSE’ 
4.	Platform independence: Built only on open-source tools (Python, PostgreSQL, psycopg2, PyQt6). Runs on Windows, Linux and macOS, with no paid software needed 
5.	Documentation: This README, setup steps, design documents, ERD, UML class diagram, commented code and SQL test results. 
6.	Data extraction (non-personal data): Data sits in a standard PostgreSQL database and can be exported to CSV; anonymous reports (revenue, workload, permit counts) come from SQL views. 
7.	Privacy and applicable laws** | Only the personal data needed for a permit is collected. The password is kept out of the code (‘local_settings.py’, git-ignored). All queries use parameters, not joined strings. Sample data is fictional and some are not.
8.	Open standards and best practice** | SQL (PostgreSQL), normalized to 3NF, PEP 8–style Python, a separate data layer (‘db.py’).
9.	Do no harm by design Rules are enforced twice, in Python and in database triggers, so invalid permits cannot be issued. Officers are deactivated rather than deleted, so history is never lost. Every status change is logged 

Licence note: our own code is MIT-licensed. The libraries we use keep their own licences: PyQt6 (GPL v3), psycopg2 (LGPL) and PostgreSQL (PostgreSQL Licence). All of them are open source.


5.	Project structure

‘’’
permit-system/
├── main.py                  ← START HERE: runs the GUI app
├── main_console.py          ← text demo of every OOP concept (no GUI)
├── config.py                ← database settings (no password inside)
├── security.py              ← PasswordHasher: PBKDF2 password hashing
├── db.py                    ← Database class: the only file that talks to PostgreSQL
├── managers.py              ← managers: keep objects in dictionaries + CRUD
├── requirements.txt         ← libraries to install
├── LICENSE                  ← MIT licence
├── .gitignore               ← keeps passwords and junk files off GitHub
│
├── models/                  ← the OOP classes
│   ├── constants.py         ← fixed values as tuples
│   ├── person.py            ← Person
│   ├── applicant.py         ← Applicant (abstract), IndividualApplicant, BusinessApplicant
│   ├── officer.py           ← Officer (abstract) → Reviewer → Supervisor → Admin
│   ├── permit_type.py       ← PermitType (abstract), BusinessLicence, BuildingPermit, DrivingLicence
│   └── application.py       ← Application, Payment, Permit
│
├── gui/                     ← the PyQt6 screens
│   ├── main_window.py, login_dialog.py, dashboard_page.py
│   ├── applicants_page.py, applications_page.py, payments_page.py
│   ├── permits_page.py, officers_page.py, verify_page.py, fees_page.py, audit_page.py
│   ├── certificate.py       ← printable permit certificate
│   └── widgets.py, context.py, style.py
│
├── database/                ← PostgreSQL scripts (run in this order)
│   ├── 01_schema.sql            ← 15 tables
│   ├── 02_sample_data.sql       ← realistic sample data
│   ├── 03_advanced_features.sql ← functions, procedures, triggers, views, indexes
│   ├── 04_demo_and_tests.sql    ← demo and test queries
│   ├── 05_watch_changes.sql     ← see the app's changes in pgAdmin
│   └── 06_presentation_demo.sql ← live presentation demo
│
└── docs/                    ← design documents, diagrams, test results
‘’’



6.	Database schema (summary)

15 tables in PostgreSQL, normalized to 3NF. Full script: [‘database/01_schema.sql’](database/01_schema.sql). ERD: [‘docs/physical_model.png’](docs/physical_model.png).

| Table | Purpose |
| ‘regions’, ‘districts’ | Sierra Leone's 5 regions and 16 districts |
| ‘issuing_offices’ | Licensing offices (Freetown, Waterloo, Makeni, Port Loko, Bo, Kenema, Koidu) |
| ‘permit_types’ | 8 permit types with fee (SLE) and validity period |
| ‘applicants’ | Shared applicant details (parent table) |
| ‘individual_applicants’ / ‘business_applicants’ | Person or business details (child tables, which match the OOP inheritance) |
| ‘officers’ | Staff who review and issue (with password hash) |
| ‘role_permissions’ | What each role (Reviewer, Supervisor, Admin) is allowed to do |
| ‘audit_log’ | Who changed what and when, filled by a trigger |
| ‘applications’ | One request for one permit |
| ‘payments’ | Payment attempts |
| ‘permits’ | Issued permits |
| ‘application_status_history’ | Audit trail, filled by a trigger |
| ‘permit_renewals’ | Renewal records |

The database also has 10 functions, 4 stored procedures, 10 triggers, 7 views and 9 indexes.

7.	Installation and setup

You need: Python 3.10+, PostgreSQL 14+ with pgAdmin, and Git.

1. Get the code
‘’’bash
git clone <your-repo-url>
cd permit-system
‘’’

2. Install the libraries
‘’’bash
pip install -r requirements.txt
‘’’
On Windows, if ‘pip’ is not recognised, use ‘py -m pip install -r requirements.txt’.

3. Create the database (in pgAdmin)

1. Create a database called ‘permit_system_db’.
2. Open the Query Tool on it and run, with Execute script (F5): ‘database/01_schema.sql’ → ‘02_sample_data.sql’ → ‘03_advanced_features.sql’.
3. Optional: ‘ALTER DATABASE permit_system_db SET timezone TO 'Africa/Freetown';’

4. Add your password

Create a file called ‘local_settings.py’ in the ‘permit-system’ folder containing:
‘’’python
DB_PASSWORD = "your_postgres_password"
‘’’
This file is git-ignored, so your password is never uploaded.

5. Run
‘’’bash
python main.py            # the GUI app  (Windows: py main.py)
python main_console.py    # text demo of the OOP concepts
‘’’

Sample logins: ‘OFF-010’ (Admin), ‘OFF-001’ (Supervisor), ‘OFF-002’ (Reviewer). Every officer has their own password; the passwords are shared privately within the group and are not stored in this repository.


8.	Example input and output

Console demo (‘python main_console.py’)

The demo uses the OOP classes to register an applicant and take her through the whole process. It then rolls everything back, so it can be run again and again.

Input (Python): ‘’’python
foday = IndividualApplicant(None, "SLN20030214099", "Foday", "Sesay", date(2003, 2, 14), "M", "+232 76 555 019", "5 Pademba Road, Freetown", 1)
applicants.add(foday)
application = Application(applicant=foday, permit_type=class_b, office_id=1)
applications.add(application)
applications.assign_officer(application, reviewer)
payments.record(Payment(application.application_id, 400, "ORANGE_MONEY", "OM-261120-PYDEMO"))
applications.change_status(application, "APPROVED", "Passed road test.")
permit = permits.issue(application, reviewer)
‘’’

Output:
‘’’
Registered: Foday Sesay (INDIVIDUAL) -> id 32
Eligibility: (True, 'OK')
Applied: APP-2026-0028: Foday Sesay - Class B Driving Licence (Car) [SUBMITTED]
Under review: UNDER_REVIEW by Ibrahim Jalloh [OFF-003]
Payment: (39, 'SLE 400.00', 'Orange Money', 'OM-261120-PYDEMO', 'COMPLETED', ...)
Decision: APPROVED
Permit issued: DL-2026-00006 - Foday Sesay (ACTIVE, expires 2029-11-20) (1096 days left)
History written by the database trigger:
    -             -> SUBMITTED     Application received
    SUBMITTED     -> UNDER_REVIEW  Status changed to UNDER_REVIEW
    UNDER_REVIEW  -> APPROVED      Passed road test.
    APPROVED      -> ISSUED        Status changed to ISSUED
‘’’

Rules are enforced (invalid input is blocked)

‘’’
Business applying for a driving licence: BLOCKED -> Driving permits are only for individuals, not businesses.
Change an ISSUED application back: BLOCKED -> Cannot change status from ISSUED to SUBMITTED.
Issue an unapproved application: BLOCKED by database -> Cannot issue: application 33 is UNDER_REVIEW, it must be APPROVED
Renew a revoked permit: BLOCKED by database -> Permit BL-2026-00006 is REVOKED and cannot be renewed
Set an invalid phone number: BLOCKED -> Phone must be a Sierra Leone number like +232 76 123 456.
‘’’

GUI screenshots

| Dashboard | Applications |
|---|---|
| ![Dashboard](docs/screenshots/dashboard.png) | ![Applications](docs/screenshots/applications.png) |

| Applicants | Permits |
|---|---|
|![Applicants](docs/screenshots/applicants.png) | ![Permits](docs/screenshots/permits.png) |


9.	Limitations and future improvements

- Two-factor login (an SMS code) for admin accounts.
- SMS reminders to holders whose permits are about to expire.
- Printing permits as PDF certificates with a QR code for verification.
- A web or mobile version so applicants can apply and pay themselves.
- Fees are realistic examples, not official government rates.


10.	Licence

This project is released under the MIT Licence. See [`LICENSE’](LICENSE).

