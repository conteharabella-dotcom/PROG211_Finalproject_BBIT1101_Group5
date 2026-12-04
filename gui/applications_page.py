"""
applications_page.py
--------------------
The main workflow screen.

Left  : a form to SUBMIT a new application. When you pick a permit type,
        the list of required documents updates by itself - this is
        POLYMORPHISM: each PermitType child returns its own requirements().
Right : all applications, filtered by status, plus action buttons that
        follow the life cycle:
            Start review -> Approve / Reject -> Issue permit
        Only the buttons that make sense for the selected application are
        enabled (from Application.next_possible_statuses()).
"""

from PyQt6.QtWidgets import (QComboBox, QDialog, QFormLayout, QGroupBox,
                             QHBoxLayout, QInputDialog, QLabel, QLineEdit,
                             QVBoxLayout)

from models import Application
from models.constants import APPLICATION_STATUSES
from gui.widgets import (BasePage, RecordTable, ask_yes_no, fill_combo,
                         make_button, show_error, show_info)


class ApplicationsPage(BasePage):

    def __init__(self, context):
        super().__init__(context, "Applications",
                         "Submit new applications and move them through review, approval and issue.")
        self.selected = None

        main = QHBoxLayout()
        main.addWidget(self._build_form(), 2)
        main.addLayout(self._build_list(), 3)
        self.page_layout.addLayout(main)

    # =================================================================
    # building the screen
    # =================================================================
    def _build_form(self):
        box = QGroupBox("New application")
        layout = QVBoxLayout(box)
        form = QFormLayout()

        self.applicant_combo = QComboBox()
        self.applicant_combo.setEditable(True)          # type to search the list
        self.permit_type_combo = QComboBox()
        self.permit_type_combo.currentIndexChanged.connect(self.show_requirements)
        self.office_combo = QComboBox()
        self.site_box = QLineEdit()
        self.site_box.setPlaceholderText("Needed for business and building permits")
        self.purpose_box = QLineEdit()

        form.addRow("Applicant:", self.applicant_combo)
        form.addRow("Permit type:", self.permit_type_combo)
        form.addRow("Office:", self.office_combo)
        form.addRow("Site address:", self.site_box)
        form.addRow("Purpose:", self.purpose_box)
        layout.addLayout(form)

        layout.addWidget(QLabel("<b>Fee and documents required:</b>"))
        self.requirements_label = QLabel("")
        self.requirements_label.setWordWrap(True)
        layout.addWidget(self.requirements_label)

        submit = make_button("Submit application", "Check eligibility and save", shortcut="Ctrl+N")
        submit.clicked.connect(self.submit_application)
        layout.addWidget(submit)
        layout.addStretch()
        return box

    def _build_list(self):
        layout = QVBoxLayout()

        filters = QHBoxLayout()
        filters.addWidget(QLabel("Show:"))
        self.status_filter = QComboBox()
        self.status_filter.addItem("All statuses", None)
        self.status_filter.addItem("Assigned to me", "MINE")
        for status in APPLICATION_STATUSES:
            self.status_filter.addItem(status.replace("_", " ").title(), status)
        self.status_filter.currentIndexChanged.connect(lambda _: self.refresh_table())
        filters.addWidget(self.status_filter)
        search_bar, self.search_box = self.make_search_bar(
            "Application number or name...", lambda _: self.refresh_table())
        filters.addLayout(search_bar)
        layout.addLayout(filters)

        self.table = RecordTable(("ID", "Number", "Applicant", "Permit type", "Status", "Submitted"))
        self.table.itemSelectionChanged.connect(self.on_select)
        layout.addWidget(self.table)

        self.details_label = QLabel("Select an application to see its details.")
        self.details_label.setWordWrap(True)
        layout.addWidget(self.details_label)

        # workflow buttons 
        actions = QHBoxLayout()
        self.officer_combo = QComboBox()
        self.officer_combo.setToolTip("Officer who will review the application")
        self.review_button = make_button("Start review", "Assign the chosen officer and start the review")
        self.approve_button = make_button("Approve", "Approve the application")
        self.reject_button = make_button("Reject", "Reject the application", style="danger")
        self.cancel_button = make_button("Cancel", "Applicant withdrew the application", style="danger")
        self.issue_button = make_button("Issue permit", "Create the permit (must be approved and paid)",
                                        style="secondary")
        history_button = make_button("History", "Show every status change", style="secondary")
        self.delete_button = make_button("Delete", "ADMIN: delete a SUBMITTED application with no payment",
                                         style="danger")

        self.review_button.clicked.connect(self.start_review)
        self.approve_button.clicked.connect(lambda: self.decide("APPROVED"))
        self.reject_button.clicked.connect(lambda: self.decide("REJECTED"))
        self.cancel_button.clicked.connect(lambda: self.decide("CANCELLED"))
        self.issue_button.clicked.connect(self.issue_permit)
        history_button.clicked.connect(self.show_history)
        self.delete_button.clicked.connect(self.delete_application)

        actions.addWidget(QLabel("Officer:"))
        actions.addWidget(self.officer_combo)
        for button in (self.review_button, self.approve_button, self.reject_button,
                       self.cancel_button, self.issue_button, history_button, self.delete_button):
            actions.addWidget(button)
        layout.addLayout(actions)
        return layout

    # =================================================================
    # showing data
    # =================================================================
    def refresh(self):
        ctx = self.context

        applicants = sorted(ctx.applicants.all(), key=lambda a: a.display_name())
        fill_combo(self.applicant_combo,
                   [(f"{a.display_name()}  ({a.id_document()})", a.applicant_id) for a in applicants])
        fill_combo(self.permit_type_combo,
                   [(t.type_name, t.permit_type_id) for t in ctx.permit_types.all()])
        # an ADMIN can submit for any office; everyone else only for their own office
        offices = [(name, office_id) for office_id, name in ctx.lookups.offices.items()
                   if ctx.in_scope(office_id)]
        kept = fill_combo(self.office_combo, offices)
        if not kept and ctx.current_officer:
            self.office_combo.setCurrentIndex(self.office_combo.findData(ctx.current_officer.office_id))
        self.office_combo.setEnabled(ctx.can("VIEW_ALL_OFFICES"))

        self.refresh_table()
        self.show_requirements()

    def refresh_table(self):
        status = self.status_filter.currentData()
        text = self.search_box.text()
        ctx = self.context
        applications = ctx.applications.search(text) if text else ctx.applications.all()
        applications = [a for a in applications if ctx.in_scope(a.office_id)]     # own office only
        if status == "MINE":
            applications = [a for a in applications
                            if a.assigned_officer_id == ctx.current_officer.officer_id]
        elif status:
            applications = [a for a in applications if a.status == status]
        applications.sort(key=lambda a: a.application_id, reverse=True)     # newest first
        self.table.show_rows([a.summary_row() for a in applications], applications)
        self.selected = None
        self._update_buttons()

    def show_requirements(self):
        permit_type = self.context.permit_types.get(self.permit_type_combo.currentData())
        if permit_type is None:
            self.requirements_label.setText("")
            return
        documents = "".join(f"<br>&nbsp;&bull; {doc}" for doc in permit_type.requirements())
        self.requirements_label.setText(
            f"Fee: <b>{permit_type.fee_text()}</b> &nbsp; Valid for {permit_type.validity_months} months"
            f"{documents}")

    def on_select(self):
        self.selected = self.table.selected_object()
        application = self.selected
        if application is None:
            self._update_buttons()
            return

        ctx = self.context
        officer = ctx.officers.get(application.assigned_officer_id)
        paid = "Yes" if ctx.payments.is_paid(application.application_id) else "No"
        self.details_label.setText(
            f"<b>{application.application_number}</b> - {application.applicant.display_name()} | "
            f"Office: {ctx.lookups.offices.get(application.office_id)} | "
            f"Officer: {officer or '-'} | Fee: {application.permit_type.fee_text()} | Paid: <b>{paid}</b>"
            + (f"<br>Notes: {application.decision_notes}" if application.decision_notes else ""))

        # who can be chosen as reviewer:
        #   supervisor / admin -> any active officer at that office
        #   reviewer           -> only themselves
        me = ctx.current_officer
        self.officer_combo.clear()
        for o in ctx.officers.active(application.office_id):
            if ctx.can("ASSIGN_ANY_OFFICER") or o.officer_id == me.officer_id:
                self.officer_combo.addItem(str(o), o.officer_id)
        self._update_buttons()

    def _update_buttons(self):
        """
        A button is enabled only if BOTH are true:
          1. the application's status allows that step, and
          2. the logged-in officer's ROLE allows it
        """
        allowed = self.selected.next_possible_statuses() if self.selected else ()
        can = self.context.can
        self.review_button.setEnabled("UNDER_REVIEW" in allowed and can("REVIEW_APPLICATION")
                                      and self.officer_combo.count() > 0)
        self.officer_combo.setEnabled("UNDER_REVIEW" in allowed)
        self.approve_button.setEnabled("APPROVED" in allowed and can("DECIDE_APPLICATION"))
        self.reject_button.setEnabled("REJECTED" in allowed and can("DECIDE_APPLICATION"))
        self.cancel_button.setEnabled("CANCELLED" in allowed and can("CANCEL_APPLICATION"))
        self.issue_button.setEnabled("ISSUED" in allowed and can("ISSUE_PERMIT"))
        self.delete_button.setVisible(can("DELETE_RECORDS"))
        self.delete_button.setEnabled(self.selected is not None and self.selected.status == "SUBMITTED")

    # =================================================================
    # actions
    # =================================================================
    def submit_application(self):
        ctx = self.context
        applicant = ctx.applicants.get(self.applicant_combo.currentData())
        permit_type = ctx.permit_types.get(self.permit_type_combo.currentData())
        if applicant is None or permit_type is None:
            show_error(self, "Please choose an applicant and a permit type.")
            return

        application = Application(
            applicant=applicant, permit_type=permit_type,
            office_id=self.office_combo.currentData(),
            site_address=self.site_box.text().strip() or None,
            purpose=self.purpose_box.text().strip() or None)

        def action():
            ctx.applications.add(application)      # checks eligibility first
            self.site_box.clear()
            self.purpose_box.clear()
        self.run_action(action, f"Application submitted.\nFee to pay: {permit_type.fee_text()}")

    def start_review(self):
        officer = self.context.officers.get(self.officer_combo.currentData())
        if officer is None:
            show_error(self, "There is no active officer at this office.")
            return
        application = self.selected
        self.run_action(lambda: self.context.applications.assign_officer(application, officer),
                        f"{application.application_number} assigned to {officer.full_name}.")

    def decide(self, new_status):
        application = self.selected
        words = {"APPROVED": "Approve", "REJECTED": "Reject", "CANCELLED": "Cancel"}
        notes, ok = QInputDialog.getText(
            self, f"{words[new_status]} {application.application_number}",
            "Reason / notes (shown in the history):")
        if not ok:
            return
        if new_status == "REJECTED" and not notes.strip():
            show_error(self, "Please give a reason for rejecting.")
            return
        if (new_status == "APPROVED"
                and not self.context.payments.is_paid(application.application_id)
                and not ask_yes_no(self, "This application has not been paid yet. Approve anyway?")):
            return
        permission = "CANCEL_APPLICATION" if new_status == "CANCELLED" else "DECIDE_APPLICATION"

        def action():
            self.context.require(permission)                   # role check
            self.context.applications.change_status(application, new_status, notes.strip() or None)
        self.run_action(action, f"{application.application_number} is now {new_status}.")

    def issue_permit(self):
        application = self.selected
        officer = self.context.current_officer
        result = {}

        def action():
            self.context.require("ISSUE_PERMIT")
            result["permit"] = self.context.permits.issue(application, officer)
        if self.run_action(action):
            permit = result["permit"]
            show_info(self, f"Permit {permit.permit_number} issued to {permit.holder}.\n"
                            f"Valid until {permit.expiry_date}.")

    def show_history(self):
        if self.selected is None:
            show_error(self, "Select an application first.")
            return
        rows = self.context.applications.history(self.selected.application_id)
        dialog = QDialog(self)
        dialog.setWindowTitle(f"History of {self.selected.application_number}")
        dialog.resize(760, 320)
        layout = QVBoxLayout(dialog)
        table = RecordTable(("Date and time", "From", "To", "Officer", "Remarks"))
        table.show_rows([(r["changed_at"].strftime("%Y-%m-%d %H:%M"), r["old_status"] or "-",
                          r["new_status"], r["officer"] or "-", r["remarks"] or "") for r in rows])
        layout.addWidget(table)
        dialog.exec()

    def delete_application(self):
        application = self.selected
        if application is None or not ask_yes_no(
                self, f"Delete {application.application_number}? This cannot be undone."):
            return

        def action():
            self.context.require("DELETE_RECORDS")
            self.context.applications.delete(application)
        self.run_action(action, "Application deleted.")
