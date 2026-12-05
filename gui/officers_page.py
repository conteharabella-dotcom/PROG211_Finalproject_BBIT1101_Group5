"""
officers_page.py
----------------
ADMIN ONLY: manage officer accounts.

  - Add a new officer      -> a TEMPORARY password is created and shown ONCE;
                              the officer must change it at their first login
  - Change role / office   -> the object is rebuilt as the new class
                              (Reviewer -> Supervisor -> Admin)
  - Reset password         -> new temporary password
  - Deactivate             -> officers are never deleted, because old permits
                              and history still point to them

The bottom table shows exactly what each role may do (role_permissions).
"""

from PyQt6.QtWidgets import (QCheckBox, QComboBox, QFormLayout, QGroupBox,
                             QHBoxLayout, QLabel, QLineEdit, QVBoxLayout)

from models import Officer
from models.constants import OFFICER_ROLES
from gui.widgets import (BasePage, RecordTable, ask_yes_no, fill_combo,
                         make_button, show_error, show_info)


class OfficersPage(BasePage):

    def __init__(self, context):
        super().__init__(context, "Officers & Roles",
                         "ADMIN: create accounts, change roles, reset passwords and deactivate officers.")
        self.selected = None

        main = QHBoxLayout()
        main.addWidget(self._build_form(), 2)
        right = QVBoxLayout()
        self.table = RecordTable(("ID", "Staff No.", "Name", "Role", "Email", "Active", "Last login"))
        self.table.itemSelectionChanged.connect(self.load_selected_into_form)
        right.addWidget(self.table, 3)
        right.addWidget(QLabel("<b>What each role can do</b> (from the role_permissions table)"))
        self.matrix = RecordTable(("Permission", "Reviewer", "Supervisor", "Admin"))
        right.addWidget(self.matrix, 2)
        main.addLayout(right, 3)
        self.page_layout.addLayout(main)

    def _build_form(self):
        box = QGroupBox("Officer details")
        layout = QVBoxLayout(box)
        form = QFormLayout()
        self.staff_box = QLineEdit()
        self.staff_box.setPlaceholderText("e.g. OFF-012")
        self.first_box = QLineEdit()
        self.last_box = QLineEdit()
        self.email_box = QLineEdit()
        self.phone_box = QLineEdit()
        self.role_combo = QComboBox()
        for role in OFFICER_ROLES:
            self.role_combo.addItem(role.title(), role)
        self.office_combo = QComboBox()
        self.active_check = QCheckBox("Active")
        self.active_check.setChecked(True)
        form.addRow("Staff number:", self.staff_box)
        form.addRow("First name:", self.first_box)
        form.addRow("Last name:", self.last_box)
        form.addRow("Email:", self.email_box)
        form.addRow("Phone:", self.phone_box)
        form.addRow("Role:", self.role_combo)
        form.addRow("Office:", self.office_combo)
        form.addRow("", self.active_check)
        layout.addLayout(form)

        buttons = QHBoxLayout()
        self.add_button = make_button("Add new", "Create a new officer with a temporary password")
        self.update_button = make_button("Update", "Save changes (including a new role)", style="secondary")
        self.reset_button = make_button("Reset password", "Give the officer a new temporary password",
                                        style="secondary")
        self.deactivate_button = make_button("Deactivate", "Switch the account off", style="danger")
        clear = make_button("Clear", "Empty the form", style="secondary")
        self.add_button.clicked.connect(self.add_officer)
        self.update_button.clicked.connect(self.update_officer)
        self.reset_button.clicked.connect(self.reset_password)
        self.deactivate_button.clicked.connect(self.deactivate_officer)
        clear.clicked.connect(self.clear_form)
        for button in (self.add_button, self.update_button, self.reset_button,
                       self.deactivate_button, clear):
            buttons.addWidget(button)
        layout.addLayout(buttons)
        layout.addStretch()
        return box

    # ---------------------------------------------------------------
    def refresh(self):
        ctx = self.context
        fill_combo(self.office_combo,
                   [(name, office_id) for office_id, name in ctx.lookups.offices.items()])
        officers = ctx.officers.all()
        self.table.show_rows([o.summary_row() for o in officers], officers)

        # permission matrix: one row per permission, a tick for each role that has it
        roles = ctx.officers.role_permissions
        every_permission = sorted(set().union(*roles.values())) if roles else []
        self.matrix.show_rows([
            (permission.replace("_", " ").title(),
             *("Yes" if permission in roles.get(role, ()) else "-" for role in OFFICER_ROLES))
            for permission in every_permission])

        self.selected = None
        self._update_buttons()

    def _update_buttons(self):
        admin = self.context.can("MANAGE_OFFICERS")
        editing = admin and self.selected is not None
        self.add_button.setEnabled(admin)
        self.update_button.setEnabled(editing)
        self.reset_button.setEnabled(editing)
        self.deactivate_button.setEnabled(editing)

    def load_selected_into_form(self):
        officer = self.table.selected_object()
        if officer is None:
            return
        self.selected = officer
        self.staff_box.setText(officer.staff_number)
        self.first_box.setText(officer.first_name)
        self.last_box.setText(officer.last_name)
        self.email_box.setText(officer.email)
        self.phone_box.setText(officer.phone or "")
        self.role_combo.setCurrentIndex(self.role_combo.findData(officer.role))
        self.office_combo.setCurrentIndex(self.office_combo.findData(officer.office_id))
        self.active_check.setChecked(officer.is_active)
        self._update_buttons()

    def clear_form(self):
        self.selected = None
        self.table.clearSelection()
        for box in (self.staff_box, self.first_box, self.last_box, self.email_box, self.phone_box):
            box.clear()
        self.active_check.setChecked(True)
        self._update_buttons()

    def _is_me(self, officer):
        return officer.officer_id == self.context.current_officer.officer_id

    # ---------------------------------------------------------------
    def add_officer(self):
        result = {}

        def action():
            self.context.require("MANAGE_OFFICERS")
            officer = Officer.create(                 # builds Reviewer / Supervisor / Admin
                self.role_combo.currentData(),
                officer_id=None, staff_number=self.staff_box.text().strip().upper(),
                first_name=self.first_box.text(), last_name=self.last_box.text(),
                email=self.email_box.text().strip(), office_id=self.office_combo.currentData(),
                phone=self.phone_box.text().strip() or None)
            result["password"] = self.context.officers.add(officer)
            result["officer"] = officer
            self.clear_form()
        if self.run_action(action):
            officer = result["officer"]
            show_info(self, f"{officer.full_name} ({officer.staff_number}) was created as "
                            f"{officer.role_title}.\n\nTemporary password:  {result['password']}\n\n"
                            "Give it to the officer privately. They must change it at their first login. "
                            "It will not be shown again.")

    def update_officer(self):
        officer = self.selected
        new_role = self.role_combo.currentData()
        if self._is_me(officer) and (new_role != officer.role or not self.active_check.isChecked()):
            show_error(self, "You cannot change your own role or deactivate yourself.")
            return

        def action():
            self.context.require("MANAGE_OFFICERS")
            officer.first_name = self.first_box.text()
            officer.last_name = self.last_box.text()
            officer.email = self.email_box.text().strip()
            officer.phone = self.phone_box.text().strip() or None
            officer.office_id = self.office_combo.currentData()
            officer.is_active = self.active_check.isChecked()
            self.context.officers.update(officer, new_role=new_role)
        self.run_action(action, "Officer updated.")

    def reset_password(self):
        officer = self.selected
        if not ask_yes_no(self, f"Give {officer.full_name} a new temporary password?"):
            return
        result = {}

        def action():
            self.context.require("MANAGE_OFFICERS")
            result["password"] = self.context.officers.reset_password(officer)
        if self.run_action(action):
            show_info(self, f"New temporary password for {officer.staff_number}:  {result['password']}\n\n"
                            "They must change it when they next log in.")

    def deactivate_officer(self):
        officer = self.selected
        if self._is_me(officer):
            show_error(self, "You cannot deactivate your own account.")
            return
        if ask_yes_no(self, f"Deactivate {officer.full_name}? They will no longer be able to log in."):
            def action():
                self.context.require("MANAGE_OFFICERS")
                self.context.officers.deactivate(officer)
            self.run_action(action, "Officer deactivated.")
