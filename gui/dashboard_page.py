from collections import Counter
from datetime import date, datetime

from PyQt6.QtCore import Qt
from PyQt6.QtWidgets import (QFrame, QGridLayout, QGroupBox, QHBoxLayout,
                             QLabel, QProgressBar, QScrollArea, QVBoxLayout,
                             QWidget)

from models.constants import CURRENCY
from gui.widgets import BasePage, RecordTable

# fixed lists -> TUPLES (they never change)
WORK_CARDS = ("Assigned to me", "Pending review", "Awaiting issue",
              "Active permits", "Expiring in 30 days", "Total collected")
REGISTER_CARDS = ("Applications this month", "Issued this month", "Issued this year",
                  "Suspended permits", "Revoked permits", "Expired permits")
APPLICATION_STATUSES = ("SUBMITTED", "UNDER_REVIEW", "APPROVED", "ISSUED",
                        "REJECTED", "CANCELLED")
CATEGORIES = ("BUSINESS", "BUILDING", "DRIVING")


class DashboardPage(BasePage):

    def __init__(self, context):
        super().__init__(context, "Dashboard", "")

        # everything below the title scrolls, so it fits on smaller screens
        scroll = QScrollArea()
        scroll.setWidgetResizable(True)
        scroll.setFrameShape(QFrame.Shape.NoFrame)
        inner = QWidget()
        layout = QVBoxLayout(inner)
        layout.setContentsMargins(0, 0, 8, 0)
        scroll.setWidget(inner)
        self.page_layout.addWidget(scroll)

        self.scope_label = QLabel("")
        self.scope_label.setObjectName("hint")
        layout.addWidget(self.scope_label)

        # ----- two rows of number cards -----
        self.cards = {}                           # DICTIONARY: card name -> value label
        layout.addLayout(self._card_row(WORK_CARDS, "cardValue"))
        layout.addLayout(self._card_row(REGISTER_CARDS, "cardValueGreen"))

        # ----- my role + expiring permits -----
        row = QHBoxLayout()
        self.role_box = QGroupBox("My role")
        role_layout = QVBoxLayout(self.role_box)
        self.role_label = QLabel("")
        self.role_label.setWordWrap(True)
        self.role_label.setTextFormat(Qt.TextFormat.RichText)
        role_layout.addWidget(self.role_label)
        role_layout.addStretch()
        row.addWidget(self.role_box, 2)

        expiring_box = QGroupBox("Permits expiring in the next 30 days")
        expiring_layout = QVBoxLayout(expiring_box)
        self.expiring_table = RecordTable(("Permit No.", "Holder", "Permit type", "Expires", "Days left"))
        self.expiring_table.setMinimumHeight(200)
        expiring_layout.addWidget(self.expiring_table)
        row.addWidget(expiring_box, 3)
        layout.addLayout(row)

        # ----- charts + work queue -----
        row = QHBoxLayout()
        self.status_box, self.status_bars = self._bar_box(
            "Applications by status", [s.replace("_", " ").title() for s in APPLICATION_STATUSES])
        self.category_box, self.category_bars = self._bar_box(
            "Active permits by category", [c.title() for c in CATEGORIES])
        row.addWidget(self.status_box, 2)
        row.addWidget(self.category_box, 2)

        self.queue_box = QGroupBox("My review queue")
        queue_layout = QVBoxLayout(self.queue_box)
        self.queue_hint = QLabel("")
        self.queue_hint.setObjectName("hint")
        self.queue_hint.setWordWrap(True)
        queue_layout.addWidget(self.queue_hint)
        self.queue_table = RecordTable(("Application", "Applicant", "Permit type", "Next step", "Days waiting"))
        self.queue_table.setMinimumHeight(240)
        queue_layout.addWidget(self.queue_table)
        row.addWidget(self.queue_box, 4)
        layout.addLayout(row)

        # ----- office reports (supervisors and admins only) -----
        self.reports_box = QGroupBox("Office reports")
        reports = QGridLayout(self.reports_box)
        reports.addWidget(QLabel("<b>Officer workload</b>"), 0, 0)
        self.workload_table = RecordTable(("Officer", "Office", "Pending", "To issue", "Done"))
        reports.addWidget(self.workload_table, 1, 0)
        reports.addWidget(QLabel("<b>Money collected by payment method</b>"), 0, 1)
        self.method_table = RecordTable(("Method", "Payments", f"Amount ({CURRENCY})", "Share"))
        reports.addWidget(self.method_table, 1, 1)
        reports.addWidget(QLabel("<b>Processing time (days from submission to decision)</b>"), 2, 0, 1, 2)
        self.speed_table = RecordTable(("Office", "Category", "Decided", "Average", "Slowest"))
        reports.addWidget(self.speed_table, 3, 0, 1, 2)
        for table in (self.workload_table, self.method_table, self.speed_table):
            table.setMinimumHeight(240)          # tall enough to show several rows
        layout.addWidget(self.reports_box)

        # ----- every office at a glance (admin only) -----
        self.offices_box = QGroupBox("All offices at a glance")
        offices_layout = QVBoxLayout(self.offices_box)
        self.offices_table = RecordTable(("Office", "Applications", "Waiting", "Permits issued",
                                          "Active permits", f"Collected ({CURRENCY})"))
        self.offices_table.setMinimumHeight(300)
        offices_layout.addWidget(self.offices_table)
        layout.addWidget(self.offices_box)
        layout.addStretch()

    # ------------------------------------------------------------------
    # helpers that BUILD parts of the screen
    # ------------------------------------------------------------------
    def _card_row(self, names, value_style):
        grid = QGridLayout()
        for position, name in enumerate(names):
            card = QFrame()
            card.setObjectName("card")
            card_layout = QVBoxLayout(card)
            value = QLabel("0")
            value.setObjectName(value_style)
            label = QLabel(name)
            label.setObjectName("cardLabel")
            card_layout.addWidget(value)
            card_layout.addWidget(label)
            self.cards[name] = value
            grid.addWidget(card, 0, position)
        return grid

    @staticmethod
    def _bar_box(title, labels):
        """A group box with one labelled bar per item. Returns (box, {label: bar})."""
        box = QGroupBox(title)
        grid = QGridLayout(box)
        bars = {}
        for row, text in enumerate(labels):
            label = QLabel(text)
            bar = QProgressBar()
            bar.setTextVisible(True)
            bar.setFormat("%v")
            bar.setAccessibleName(f"{title}: {text}")   # read out by screen readers
            label.setBuddy(bar)
            grid.addWidget(label, row, 0)
            grid.addWidget(bar, row, 1)
            bars[text] = bar
        return box, bars

    @staticmethod
    def _fill_bars(bars, counts):
        """counts: dictionary label -> number. Every bar shares the same maximum."""
        biggest = max(list(counts.values()) + [1])
        for label, bar in bars.items():
            bar.setMaximum(biggest)
            bar.setValue(counts.get(label, 0))

    @staticmethod
    def _short(office_name):
        return office_name.replace(" Regional", "").replace(" Licensing Office", "")

    @staticmethod
    def _nice(code):
        return code.replace("_", " ").title()

    # ------------------------------------------------------------------
    def refresh(self):                            # overrides BasePage.refresh()
        ctx = self.context
        me = ctx.current_officer
        today = date.today()
        self.scope_label.setText(f"Showing: <b>{ctx.scope_label()}</b>  ·  {today:%A %d %B %Y}")

        # ----- only records in this officer's scope -----
        apps = [a for a in ctx.applications.all() if ctx.in_scope(a.office_id)]
        app_by_id = {a.application_id: a for a in apps}              # dictionary for fast look-up
        permits = [p for p in ctx.permits.all() if p.application_id in app_by_id]
        payments = [p for p in ctx.payments.all() if p.application_id in app_by_id]
        paid_ids = {p.application_id for p in payments if p.is_successful()}   # a SET
        collected = sum(p.amount for p in payments if p.is_successful())
        soon = sorted([p for p in permits if p.is_expiring_soon()], key=lambda p: p.days_left)

        # ----- row 1: work cards -----
        self.cards["Assigned to me"].setText(str(len(
            [a for a in apps if a.assigned_officer_id == me.officer_id and a.status == "UNDER_REVIEW"])))
        self.cards["Pending review"].setText(str(len([a for a in apps if a.status in ("SUBMITTED", "UNDER_REVIEW")])))
        self.cards["Awaiting issue"].setText(str(len([a for a in apps if a.status == "APPROVED"])))
        self.cards["Active permits"].setText(str(len([p for p in permits if p.is_valid()])))
        self.cards["Expiring in 30 days"].setText(str(len(soon)))
        self.cards["Total collected"].setText(f"{CURRENCY} {collected:,.0f}")

        # ----- row 2: register cards -----
        def same_month(day):
            return day is not None and day.year == today.year and day.month == today.month

        statuses = Counter(p.status for p in permits)                 # counts each status
        self.cards["Applications this month"].setText(str(len([a for a in apps if same_month(a.submitted_at)])))
        self.cards["Issued this month"].setText(str(len([p for p in permits if same_month(p.issue_date)])))
        self.cards["Issued this year"].setText(str(len([p for p in permits if p.issue_date.year == today.year])))
        self.cards["Suspended permits"].setText(str(statuses["SUSPENDED"]))
        self.cards["Revoked permits"].setText(str(statuses["REVOKED"]))
        # an ACTIVE permit past its date is expired too, even before maintenance runs
        self.cards["Expired permits"].setText(str(len(
            [p for p in permits if p.status == "EXPIRED" or (p.status == "ACTIVE" and p.days_left < 0)])))

        # ----- my role (polymorphism: each class has its own list) -----
        duties = "".join(f"&#10003; {duty}<br>" for duty in me.responsibilities())
        self.role_box.setTitle(f"My role: {me.role_title}")
        self.role_label.setText(f"<b>{me.full_name}</b> ({me.staff_number})<br>"
                                f"{ctx.lookups.offices.get(me.office_id)}<br><br>{duties}")

        self.expiring_table.show_rows(
            [(p.permit_number, p.holder, p.permit_type_name, p.expiry_date, p.days_left) for p in soon], soon)

        # ----- bar charts -----
        app_counts = Counter(self._nice(a.status) for a in apps)
        self._fill_bars(self.status_bars, app_counts)
        category_counts = Counter(app_by_id[p.application_id].permit_type.category.title()
                                  for p in permits if p.is_valid())
        self._fill_bars(self.category_bars, category_counts)

        # ----- work queue: depends on the role -----
        if ctx.can("DECIDE_APPLICATION"):
            self.queue_box.setTitle("Waiting for a decision or a permit")
            self.queue_hint.setText("Applications under review need your decision; approved and paid ones are ready to issue.")
            waiting = [a for a in apps if a.status in ("UNDER_REVIEW", "APPROVED")]
        else:
            self.queue_box.setTitle("My review queue")
            self.queue_hint.setText("Applications assigned to you. Check the documents, then pass them to your supervisor.")
            waiting = [a for a in apps if a.status == "UNDER_REVIEW" and a.assigned_officer_id == me.officer_id]

        def next_step(app):
            if app.status == "UNDER_REVIEW":
                return "Decide" if ctx.can("DECIDE_APPLICATION") else "Review documents"
            return "Issue permit" if app.application_id in paid_ids else "Waiting for payment"

        waiting.sort(key=lambda a: a.submitted_at)                    # oldest first
        now = datetime.now()
        self.queue_table.show_rows(
            [(a.application_number, a.applicant.display_name(), a.permit_type.type_name,
              next_step(a), (now - a.submitted_at).days) for a in waiting], waiting)

        # ----- reports: supervisors and admins only -----
        self.reports_box.setVisible(ctx.can("VIEW_REPORTS"))
        if ctx.can("VIEW_REPORTS"):
            office_name = ctx.lookups.offices.get(ctx.scope_office())
            workload = [w for w in ctx.reports.officer_workload()
                        if office_name is None or w["office_name"] == office_name]
            self.workload_table.show_rows(
                [(w["officer"], self._short(w["office_name"]), w["pending_review"],
                  w["awaiting_issue"], w["completed"]) for w in workload])

            by_method = {}                                            # method -> [count, amount]
            for p in payments:
                if p.is_successful():
                    totals = by_method.setdefault(p.payment_method, [0, 0])
                    totals[0] += 1
                    totals[1] += p.amount
            rows = sorted(by_method.items(), key=lambda item: item[1][1], reverse=True)
            self.method_table.show_rows(
                [(self._nice(method), count, f"{amount:,.0f}",
                  f"{(amount / collected * 100) if collected else 0:.0f}%")
                 for method, (count, amount) in rows])

            speed = [r for r in ctx.reports.processing_times()
                     if office_name is None or r["office_name"] == office_name]
            self.speed_table.show_rows(
                [(self._short(r["office_name"]), r["category"].title(), r["decided"],
                  r["avg_days"], r["slowest_days"]) for r in speed])

        # ----- every office at a glance: admin only -----
        self.offices_box.setVisible(ctx.can("VIEW_ALL_OFFICES"))
        if ctx.can("VIEW_ALL_OFFICES"):
            rows = []
            for office_id, office_name in ctx.lookups.offices.items():
                office_apps = [a for a in apps if a.office_id == office_id]
                office_app_ids = {a.application_id for a in office_apps}
                office_permits = [p for p in permits if p.application_id in office_app_ids]
                money = sum(p.amount for p in payments
                            if p.is_successful() and p.application_id in office_app_ids)
                rows.append((self._short(office_name), len(office_apps),
                             len([a for a in office_apps if a.status in ("SUBMITTED", "UNDER_REVIEW", "APPROVED")]),
                             len(office_permits),
                             len([p for p in office_permits if p.is_valid()]),
                             f"{money:,.0f}"))
            rows.sort(key=lambda r: r[1], reverse=True)               # busiest office first
            self.offices_table.show_rows(rows)
