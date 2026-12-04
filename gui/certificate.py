"""
certificate.py
--------------
class PermitCertificate - creates a printable permit certificate.

The certificate is saved as an HTML file in the  certificates/  folder and
opened in the web browser, where the officer can print it or "Save as PDF".
(HTML is used because it works on every computer without extra libraries.)
"""

import html
import os
from datetime import date

CERTIFICATE_FOLDER = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))),
                                  "certificates")


class PermitCertificate:

    def __init__(self, permit, permit_type, office_name, issued_by):
        self.permit = permit
        self.permit_type = permit_type
        self.office_name = office_name
        self.issued_by = issued_by

    def file_path(self):
        return os.path.join(CERTIFICATE_FOLDER, f"{self.permit.permit_number}.html")

    def save(self):
        """Write the certificate and return its file path."""
        os.makedirs(CERTIFICATE_FOLDER, exist_ok=True)
        with open(self.file_path(), "w", encoding="utf-8") as file:
            file.write(self.to_html())
        return self.file_path()

    def to_html(self):
        e = html.escape                    # never put raw text into HTML
        p = self.permit
        rows = "".join(f"<tr><th>{e(label)}</th><td>{e(str(value))}</td></tr>" for label, value in (
            ("Permit number", p.permit_number),
            ("Holder", p.holder),
            ("Permit type", self.permit_type.type_name),
            ("Category", self.permit_type.category.title()),
            ("Issuing office", self.office_name),
            ("Date of issue", p.issue_date),
            ("Valid until", p.expiry_date),
            ("Status", p.status),
        ))
        documents = "".join(f"<li>{e(d)}</li>" for d in self.permit_type.requirements())
        return f"""<!DOCTYPE html>
<html><head><meta charset="utf-8"><title>{e(p.permit_number)}</title>
<style>
  body {{ font-family: Tahoma, Arial, sans-serif; background: #eee; margin: 0; }}
  .page {{ width: 720px; margin: 30px auto; background: white; padding: 40px 50px;
           border: 10px solid #1E7B34; outline: 4px solid #0B5CA8; outline-offset: -18px; }}
  .flag {{ height: 12px; background: linear-gradient(#1E7B34 33%, white 33% 66%, #0B5CA8 66%); }}
  h1 {{ text-align: center; color: #145224; margin: 18px 0 4px; letter-spacing: 2px; }}
  h2 {{ text-align: center; font-weight: normal; margin: 0 0 24px; }}
  .number {{ text-align: center; font-size: 26px; font-weight: bold; color: #0B5CA8;
             border: 2px dashed #0B5CA8; padding: 8px; margin: 0 120px 24px; }}
  table {{ width: 100%; border-collapse: collapse; }}
  th, td {{ text-align: left; padding: 7px 10px; border-bottom: 1px solid #ddd; }}
  th {{ width: 38%; color: #145224; }}
  .sign {{ display: flex; justify-content: space-between; margin-top: 50px; }}
  .sign div {{ width: 45%; border-top: 1px solid #333; padding-top: 6px; text-align: center; }}
  .note {{ font-size: 12px; color: #555; margin-top: 30px; text-align: center; }}
  @media print {{ body {{ background: white; }} .page {{ margin: 0 auto; }} }}
</style></head>
<body><div class="page">
  <div class="flag"></div>
  <h1>REPUBLIC OF SIERRA LEONE</h1>
  <h2>Digital Permit &amp; License Certificate</h2>
  <div class="number">{e(p.permit_number)}</div>
  <table>{rows}</table>
  <p><b>Documents checked:</b></p><ul>{documents}</ul>
  <div class="sign">
    <div>Issuing officer<br><b>{e(self.issued_by)}</b></div>
    <div>Official stamp</div>
  </div>
  <p class="note">This certificate can be verified with its permit number at any licensing office
  (Verify Permit screen). Printed on {date.today():%d %B %Y}.</p>
</div></body></html>"""
