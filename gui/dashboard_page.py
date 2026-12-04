"""
dashboard_page.py
-----------------
The home screen. What it shows depends on WHO is logged in:

    - number cards for THEIR office (an admin sees every office)
    - "My role" panel: the duties of their role (from responsibilities(),
      which each officer class answers differently - polymorphism)
    - permits expiring in the next 30 days
    - supervisors and admins also see officer workload and processing times
"""

from PyQt6.QtWidgets import (QFrame, QGridLayout, QGroupBox, QHBoxLayout,
                             QLabel, QVBoxLayout)

from models.constants import CURRENCY
from gui.widgets import BasePage, RecordTable


class DashboardPage(BasePage):

    def __init__(self, context):
        super().__init__(context, "Dashboard", "")
        self.scope_label = QLabel("")
        self.scope_label.setObjectName("hint")
        self.page_layout.addWidget(self.scope_label)

        # 6 number "cards" 
        cards_layout = QGridLayout()
        self.cards = {}                           # DICTIONARY: card name -> value label
        card_names = ("Assigned to me", "Pending review", "Awaiting issue",
                      "Active permits", "Expiring in 30 days", "Total collected")
        for position, name in enumerate(card_names):
            card, value_label = self._make_card(name)
            self.cards[name] = value_label
            cards_layout.addWidget(card, 0, position)
        self.page_layout.addLayout(cards_layout)

        # middle row: my role + expiring permits 
        middle = QHBoxLayout()
        self.role_box = QGroupBox("My role")
        role_layout = QVBoxLayout(self.role_box)
        self.role_label = QLabel("")
        self.role_label.setWordWrap(True)
        role_layout.addWidget(self.role_label)
        role_layout.addStretch()
        middle.addWidget(self.role_box, 2)

        expiring = QVBoxLayout()
        expiring.addWidget(QLabel("<b>Permits expiring in the next 30 days</b>"))
        self.expiring_table = RecordTable(("Permit No.", "Holder", "Expires", "Days left"))
        expiring.addWidget(self.expiring_table)
        middle.addLayout(expiring, 3)
        self.page_layout.addLayout(middle)

        # bottom row (supervisors and admins only) 
        self.reports_box = QGroupBox("Office reports")
        bottom = QHBoxLayout(self.reports_box)
        left = QVBoxLayout()
        left.addWidget(QLabel("<b>Officer workload</b>"))
        self.workload_table = RecordTable(("Officer", "Office", "Pending", "To issue", "Done"))
        left.addWidget(self.workload_table)
        right = QVBoxLayout()
        right.addWidget(QLabel("<b>Processing time (days from submission to decision)</b>"))
        self.speed_table = RecordTable(("Office", "Category", "Decided", "Average", "Slowest"))
        right.addWidget(self.speed_table)
        bottom.addLayout(left)
        bottom.addLayout(right)
        self.page_layout.addWidget(self.reports_box)

    @staticmethod
    def _make_card(label_text):
        card = QFrame()
        card.setObjectName("card")
        layout = QVBoxLayout(card)
        value = QLabel("0")
        value.setObjectName("cardValue")
        label = QLabel(label_text)
        label.setObjectName("cardLabel")
        layout.addWidget(value)
        layout.addWidget(label)
        return card, value

    @staticmethod
    def _short(office_name):
        return office_name.replace(" Licensing Office", "")

    def refresh(self):                            # overrides BasePage.refresh()
        ctx = self.context
        me = ctx.current_officer
        self.scope_label.setText(f"Showing: <b>{ctx.scope_label()}</b>")

        # only applications / permits / payments in this officer's scope
        apps = [a for a in ctx.applications.all() if ctx.in_scope(a.office_id)]
        app_ids = {a.application_id for a in apps}                     # a SET for fast lookups
        permits = [p for p in ctx.permits.all()
                   if ctx.applications.get(p.application_id)
                   and ctx.in_scope(ctx.applications.get(p.application_id).office_id)]
        collected = sum(p.amount for p in ctx.payments.all()
                        if p.is_successful() and p.application_id in app_ids)
        soon = sorted([p for p in permits if p.is_expiring_soon()], key=lambda p: p.days_left)

        self.cards["Assigned to me"].setText(str(len(
            [a for a in apps if a.assigned_officer_id == me.officer_id and a.status == "UNDER_REVIEW"])))
        self.cards["Pending review"].setText(str(len([a for a in apps if a.status in ("SUBMITTED", "UNDER_REVIEW")])))
        self.cards["Awaiting issue"].setText(str(len([a for a in apps if a.status == "APPROVED"])))
        self.cards["Active permits"].setText(str(len([p for p in permits if p.is_valid()])))
        self.cards["Expiring in 30 days"].setText(str(len(soon)))
        self.cards["Total collected"].setText(f"{CURRENCY} {collected:,.0f}")

        # my role (polymorphism: each class has its own list) 
        duties = "".join(f"&#10003; {duty}<br>" for duty in me.responsibilities())
        self.role_box.setTitle(f"My role: {me.role_title}")
        self.role_label.setText(f"<b>{me.full_name}</b> ({me.staff_number})<br>"
                                f"{ctx.lookups.offices.get(me.office_id)}<br><br>{duties}")

        self.expiring_table.show_rows(
            [(p.permit_number, p.holder, p.expiry_date, p.days_left) for p in soon], soon)

        # reports: supervisors and admins only 
        self.reports_box.setVisible(ctx.can("VIEW_REPORTS"))
        if ctx.can("VIEW_REPORTS"):
            office_name = ctx.lookups.offices.get(ctx.scope_office())
            workload = [w for w in ctx.reports.officer_workload()
                        if office_name is None or w["office_name"] == office_name]
            self.workload_table.show_rows(
                [(w["officer"], self._short(w["office_name"]), w["pending_review"],
                  w["awaiting_issue"], w["completed"]) for w in workload])
            speed = [r for r in ctx.reports.processing_times()
                     if office_name is None or r["office_name"] == office_name]
            self.speed_table.show_rows(
                [(self._short(r["office_name"]), r["category"].title(), r["decided"],
                  r["avg_days"], r["slowest_days"]) for r in speed])
