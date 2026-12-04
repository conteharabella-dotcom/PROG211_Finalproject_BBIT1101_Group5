"""
style.py
--------
The look of the whole app, written in Qt Style Sheets (similar to CSS).
Colours are taken from the Sierra Leone flag: green, white and blue.

Accessibility choices:
  - large, readable font (11pt) and strong text/background contrast
  - buttons change colour on hover AND show a clear focus border,
    so the app can also be used with the keyboard (Tab / Enter)
"""

GREEN = "#1E7B34"
GREEN_DARK = "#145224"
BLUE = "#0B5CA8"
RED = "#B3261E"
LIGHT_BG = "#F4F7F5"

STYLE_SHEET = f"""
QWidget {{
    font-family: "Segoe UI", Arial, sans-serif;
    font-size: 11pt;
    color: #1B1B1B;
}}
QMainWindow, QDialog {{
    background: {LIGHT_BG};
}}

/* ----- left navigation menu ----- */
QListWidget#navigation {{
    background: {GREEN_DARK};
    border: none;
    padding-top: 8px;
}}
QListWidget#navigation::item {{
    color: white;
    padding: 12px 16px;
}}
QListWidget#navigation::item:selected {{
    background: {GREEN};
    border-left: 5px solid white;
}}

/* ----- headings ----- */
QLabel#pageTitle {{
    font-size: 18pt;
    font-weight: bold;
    color: {GREEN_DARK};
}}
QLabel#hint {{
    color: #555555;
    font-size: 10pt;
}}

/* ----- dashboard cards ----- */
QFrame#card {{
    background: white;
    border: 1px solid #D5DED8;
    border-radius: 8px;
}}
QLabel#cardValue {{
    font-size: 22pt;
    font-weight: bold;
    color: {BLUE};
}}
QLabel#cardLabel {{
    color: #444444;
}}

/* ----- group boxes (forms) ----- */
QGroupBox {{
    background: white;
    border: 1px solid #D5DED8;
    border-radius: 8px;
    margin-top: 14px;
    padding: 10px;
    font-weight: bold;
}}
QGroupBox::title {{
    subcontrol-origin: margin;
    left: 10px;
    padding: 0 4px;
    color: {GREEN_DARK};
}}

/* ----- inputs ----- */
QLineEdit, QComboBox, QDateEdit, QDoubleSpinBox, QTextEdit {{
    background: white;
    border: 1px solid #9AA59E;
    border-radius: 4px;
    padding: 5px;
    font-weight: normal;
}}
QLineEdit:focus, QComboBox:focus, QDateEdit:focus, QDoubleSpinBox:focus {{
    border: 2px solid {BLUE};
}}

/* ----- buttons ----- */
QPushButton {{
    background: {GREEN};
    color: white;
    border: none;
    border-radius: 5px;
    padding: 8px 14px;
    font-weight: bold;
}}
QPushButton:hover {{ background: {GREEN_DARK}; }}
QPushButton:focus {{ border: 2px solid {BLUE}; }}
QPushButton:disabled {{ background: #B9C2BC; color: #F0F0F0; }}
QPushButton#secondary {{ background: {BLUE}; }}
QPushButton#danger {{ background: {RED}; }}

/* ----- tables ----- */
QTableWidget {{
    background: white;
    alternate-background-color: #EEF5F0;
    gridline-color: #DDE3DF;
    selection-background-color: {BLUE};
    selection-color: white;
}}
QHeaderView::section {{
    background: {GREEN_DARK};
    color: white;
    padding: 6px;
    border: none;
    font-weight: bold;
}}
"""
