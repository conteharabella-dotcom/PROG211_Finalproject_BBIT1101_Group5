SELECT * FROM vw_recent_activity ORDER BY happened_at DESC LIMIT 20;



SELECT a.applicant_id, fn_applicant_name(a.applicant_id) AS name, a.applicant_type,
       i.nin, b.registration_number, a.phone, a.email, d.district_name, a.registered_at
FROM applicants a
LEFT JOIN individual_applicants i ON i.applicant_id = a.applicant_id
LEFT JOIN business_applicants  b ON b.applicant_id = a.applicant_id
JOIN districts d ON d.district_id = a.district_id
ORDER BY a.applicant_id DESC LIMIT 10;



SELECT application_number, applicant_name, permit_type, office_name,
       assigned_officer, status, is_paid, submitted_on, decided_on
FROM vw_application_details
ORDER BY application_id DESC LIMIT 10;



SELECT a.application_number, h.old_status, h.new_status,
       o.first_name || ' ' || o.last_name AS officer, h.remarks, h.changed_at
FROM application_status_history h
JOIN applications a ON a.application_id = h.application_id
LEFT JOIN officers o ON o.officer_id = h.changed_by
ORDER BY h.history_id DESC LIMIT 10;


SELECT p.payment_id, a.application_number, p.amount, p.payment_method,
       p.transaction_ref, p.status, p.paid_at
FROM payments p
JOIN applications a ON a.application_id = p.application_id
ORDER BY p.payment_id DESC LIMIT 10;


SELECT permit_number, holder, permit_type, issue_date, expiry_date, days_left, status
FROM vw_permit_register
ORDER BY permit_id DESC LIMIT 10;


SELECT p.permit_number, r.old_expiry_date, r.new_expiry_date,
       o.first_name || ' ' || o.last_name AS renewed_by, r.renewed_at
FROM permit_renewals r
JOIN permits  p ON p.permit_id  = r.permit_id
JOIN officers o ON o.officer_id = r.renewed_by
ORDER BY r.renewal_id DESC LIMIT 10;


SELECT o.officer_id, o.staff_number, o.first_name || ' ' || o.last_name AS name,
       o.role, f.office_name, o.is_active
FROM officers o
JOIN issuing_offices f ON f.office_id = o.office_id
ORDER BY o.officer_id DESC LIMIT 10;


SELECT 'applicants' AS table_name, COUNT(*) AS total_rows FROM applicants
UNION ALL SELECT 'applications',               COUNT(*) FROM applications
UNION ALL SELECT 'payments',                   COUNT(*) FROM payments
UNION ALL SELECT 'permits',                    COUNT(*) FROM permits
UNION ALL SELECT 'permit_renewals',            COUNT(*) FROM permit_renewals
UNION ALL SELECT 'application_status_history', COUNT(*) FROM application_status_history
UNION ALL SELECT 'officers',                   COUNT(*) FROM officers;


SELECT l.logged_at, COALESCE(o.staff_number, 'database') AS officer, o.role,
       l.action, l.table_name, l.record_id, l.details
FROM audit_log l
LEFT JOIN officers o ON o.officer_id = l.officer_id
ORDER BY l.audit_id DESC LIMIT 15;