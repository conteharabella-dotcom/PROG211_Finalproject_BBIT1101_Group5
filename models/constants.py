"""
constants.py
------------
Fixed values used across the whole system.

We store them in TUPLES because tuples are IMMUTABLE (cannot be changed
after they are created). These lists must never change while the program
is running, so a tuple protects them from accidental edits.
(The OOP 1 brief gives extra credit for using tuples for immutable values.)

These values match the CHECK constraints in database/01_schema.sql.
"""

CURRENCY = "SLE"   # New Leones

APPLICANT_TYPES = ("INDIVIDUAL", "BUSINESS")

GENDERS = ("M", "F")

PERMIT_CATEGORIES = ("BUSINESS", "BUILDING", "DRIVING")

APPLICATION_STATUSES = (
    "SUBMITTED",
    "UNDER_REVIEW",
    "APPROVED",
    "REJECTED",
    "ISSUED",
    "CANCELLED",
)

# Which status can change into which.
# A dictionary whose VALUES are tuples. Same rules as the database trigger
# trg_check_status_change, so the app can warn the user BEFORE saving.
VALID_STATUS_CHANGES = {
    "SUBMITTED":    ("UNDER_REVIEW", "CANCELLED"),
    "UNDER_REVIEW": ("APPROVED", "REJECTED", "CANCELLED"),
    "APPROVED":     ("ISSUED",),          # the comma makes this a 1-item tuple
    "REJECTED":     (),                   # final - no further changes
    "ISSUED":       (),
    "CANCELLED":    (),
}

PAYMENT_METHODS = ("CASH", "ORANGE_MONEY", "AFRIMONEY", "BANK_TRANSFER")

PAYMENT_STATUSES = ("PENDING", "COMPLETED", "FAILED", "REFUNDED")

PERMIT_STATUSES = ("ACTIVE", "EXPIRED", "SUSPENDED", "REVOKED")

OFFICER_ROLES = ("REVIEWER", "SUPERVISOR", "ADMIN")

# Minimum ages for driving permits: (learner, full licence)
DRIVING_MIN_AGES = (16, 18)
