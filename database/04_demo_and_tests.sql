DO $$ BEGIN RAISE NOTICE '================================================================'; END $$;
DO $$ BEGIN RAISE NOTICE ' DEMO START  (all changes will be rolled back at the end)'; END $$;
DO $$ BEGIN RAISE NOTICE '================================================================'; END $$;

BEGIN;


DO $$ BEGIN RAISE NOTICE; END $$;
SELECT type_code, type_name, category, base_fee AS fee_sle, validity_months
FROM permit_types
ORDER BY category, base_fee;

DO $$ BEGIN RAISE NOTICE; END $$;
SELECT i.first_name, i.last_name, d.district_name, a.phone
FROM individual_applicants i
JOIN applicants a ON a.applicant_id = i.applicant_id
JOIN districts  d ON d.district_id  = a.district_id
JOIN regions    r ON r.region_id    = d.region_id
WHERE r.region_name = 'Western Area'
ORDER BY i.last_name;

DO $$ BEGIN RAISE NOTICE; END $$;
SELECT status, COUNT(*) AS total
FROM applications
GROUP BY status
ORDER BY total DESC;

DO $$ BEGIN RAISE NOTICE; END $$;
SELECT o.office_name, SUM(p.amount) AS total_collected_sle
FROM payments p
JOIN applications    a ON a.application_id = p.application_id
JOIN issuing_offices o ON o.office_id      = a.office_id
WHERE p.status = 'COMPLETED'
GROUP BY o.office_name
HAVING SUM(p.amount) > 10000
ORDER BY total_collected_sle DESC;

DO $$ BEGIN RAISE NOTICE; END $$;
SELECT fn_applicant_name(ap.applicant_id) AS applicant, ap.applicant_type
FROM applicants ap
WHERE ap.applicant_id NOT IN (
    SELECT a.applicant_id
    FROM applications a
    JOIN permits p ON p.application_id = a.application_id
)
ORDER BY applicant;



DO $$ BEGIN RAISE NOTICE; END $$;
SELECT application_number, applicant_name, permit_type, office_name, assigned_officer, status, is_paid
FROM vw_application_details
WHERE status IN ('SUBMITTED', 'UNDER_REVIEW')
ORDER BY application_number;

DO $$ BEGIN RAISE NOTICE; END $$;
SELECT * FROM vw_permits_expiring_soon;

DO $$ BEGIN RAISE NOTICE; END $$;
SELECT * FROM vw_revenue_summary;

DO $$ BEGIN RAISE NOTICE; END $$;
SELECT * FROM vw_officer_workload;



DO $$ BEGIN RAISE NOTICE; END $$;
SELECT fn_applicant_name(1)                     AS individual_name,
       fn_applicant_name(22)                    AS business_name,
       fn_calculate_expiry(7, DATE '2026-11-20') AS class_b_expiry,
       fn_is_paid(33)                           AS app_33_paid,
       fn_next_application_number()             AS next_app_number,
       fn_next_permit_number(1)                 AS next_bl_number;



DO $$ BEGIN RAISE NOTICE; END $$;
CALL sp_register_individual('SLN20030214099', 'Foday', 'Sesay', '2003-02-14', 'M',
     '+232 76 555 019', 'foday.sesay03@gmail.com', '5 Pademba Road, Freetown', 1, NULL);

SELECT a.applicant_id, i.first_name, i.last_name, i.nin, a.applicant_type
FROM applicants a JOIN individual_applicants i USING (applicant_id)
WHERE i.nin = 'SLN20030214099';

DO $$ BEGIN RAISE NOTICE; END $$;
INSERT INTO applications (applicant_id, permit_type_id, office_id, purpose)
SELECT applicant_id, 7, 1, 'Private car licence'
FROM individual_applicants WHERE nin = 'SLN20030214099'
RETURNING application_id, application_number, status;

DO $$ BEGIN RAISE NOTICE; END $$;
UPDATE applications
SET assigned_officer_id = 3, status = 'UNDER_REVIEW'
WHERE applicant_id = (SELECT applicant_id FROM individual_applicants WHERE nin = 'SLN20030214099');

DO $$ BEGIN RAISE NOTICE; END $$;
INSERT INTO payments (application_id, amount, payment_method, transaction_ref, status)
SELECT application_id, 400.00, 'ORANGE_MONEY', 'OM-261120-DEMO1', 'COMPLETED'
FROM applications
WHERE applicant_id = (SELECT applicant_id FROM individual_applicants WHERE nin = 'SLN20030214099');

DO $$ BEGIN RAISE NOTICE; END $$;
UPDATE applications
SET status = 'APPROVED', decision_notes = 'Passed road test.'
WHERE applicant_id = (SELECT applicant_id FROM individual_applicants WHERE nin = 'SLN20030214099');

DO $$ BEGIN RAISE NOTICE; END $$;
DO $$
DECLARE
    v_app_id INT;
    v_number VARCHAR;
BEGIN
    SELECT application_id INTO v_app_id FROM applications
    WHERE applicant_id = (SELECT applicant_id FROM individual_applicants WHERE nin = 'SLN20030214099');
    CALL sp_issue_permit(v_app_id, 1, v_number);      -- officer 1 = Freetown supervisor
    RAISE NOTICE 'Permit issued: %', v_number;
END $$;

SELECT permit_number, holder, permit_type, issue_date, expiry_date, days_left, status
FROM vw_permit_register
WHERE holder = 'Foday Sesay';

DO $$ BEGIN RAISE NOTICE; END $$;
SELECT h.old_status, h.new_status, h.changed_by, h.remarks
FROM application_status_history h
JOIN applications a ON a.application_id = h.application_id
WHERE a.applicant_id = (SELECT applicant_id FROM individual_applicants WHERE nin = 'SLN20030214099')
ORDER BY h.history_id;

DO $$ BEGIN RAISE NOTICE; END $$;
SELECT permit_number, expiry_date, status FROM permits WHERE permit_id = 3;
SELECT fn_renewal_fee(3) AS renewal_fee_with_late_penalty;
CALL sp_renew_permit(3, 10, 'ORANGE_MONEY', 'OM-261120-DEMO2');   -- officer 10 = admin
SELECT permit_number, expiry_date, status FROM permits WHERE permit_id = 3;
SELECT * FROM permit_renewals WHERE permit_id = 3;

DO $$ BEGIN RAISE NOTICE; END $$;
DELETE FROM payments WHERE payment_id = 37 AND status = 'FAILED'
RETURNING payment_id, transaction_ref, status;



DO $$ BEGIN RAISE NOTICE; END $$;
DO $$
DECLARE v_number VARCHAR;      
BEGIN
    CALL sp_issue_permit(33, 10, v_number);
    RAISE NOTICE 'TEST FAILED - permit was issued';
EXCEPTION WHEN OTHERS THEN
    RAISE NOTICE 'BLOCKED as expected: %', SQLERRM;
END $$;

DO $$ BEGIN RAISE NOTICE; END $$;
DO $$ BEGIN
    INSERT INTO applications (applicant_id, permit_type_id, office_id) VALUES (22, 7, 3);
    RAISE NOTICE 'TEST FAILED - application was saved';
EXCEPTION WHEN OTHERS THEN
    RAISE NOTICE 'BLOCKED as expected: %', SQLERRM;
END $$;

DO $$ BEGIN RAISE NOTICE; END $$;
DO $$
DECLARE v_id INT;
BEGIN
    CALL sp_register_individual('SLN20110601098', 'Alie', 'Koroma', '2011-06-01', 'M',
         '+232 77 000 222', NULL, 'Bo', 10, v_id);
    INSERT INTO applications (applicant_id, permit_type_id, office_id) VALUES (v_id, 7, 5);
    RAISE NOTICE 'TEST FAILED - application was saved';
EXCEPTION WHEN OTHERS THEN
    RAISE NOTICE 'BLOCKED as expected: %', SQLERRM;
END $$;

DO $$ BEGIN RAISE NOTICE; END $$;
DO $$ BEGIN
    UPDATE applications SET status = 'SUBMITTED' WHERE application_id = 2;
    RAISE NOTICE 'TEST FAILED - status was changed';
EXCEPTION WHEN OTHERS THEN
    RAISE NOTICE 'BLOCKED as expected: %', SQLERRM;
END $$;

DO $$ BEGIN RAISE NOTICE; END $$;
DO $$ BEGIN
    UPDATE applications SET status = 'UNDER_REVIEW' WHERE application_id = 35;
    RAISE NOTICE 'TEST FAILED - status was changed';
EXCEPTION WHEN OTHERS THEN
    RAISE NOTICE 'BLOCKED as expected: %', SQLERRM;
END $$;

DO $$ BEGIN RAISE NOTICE; END $$;
DO $$ BEGIN
    CALL sp_renew_permit(23, 10, 'CASH', 'CSH-DEMO-0003');
    RAISE NOTICE 'TEST FAILED - permit was renewed';
EXCEPTION WHEN OTHERS THEN
    RAISE NOTICE 'BLOCKED as expected: %', SQLERRM;
END $$;

DO $$ BEGIN RAISE NOTICE; END $$;
DO $$
DECLARE v_id INT;             
BEGIN
    CALL sp_register_individual('SLN19880412001', 'Copy', 'Person', '1990-01-01', 'M',
         '+232 76 999 999', NULL, 'Freetown', 1, v_id);
    RAISE NOTICE 'TEST FAILED - duplicate was saved';
EXCEPTION WHEN OTHERS THEN
    RAISE NOTICE 'BLOCKED as expected: %', SQLERRM;
END $$;

DO $$ BEGIN RAISE NOTICE; END $$;
DO $$ BEGIN
    INSERT INTO payments (application_id, amount, payment_method, transaction_ref)
    VALUES (35, 0, 'CASH', 'CSH-DEMO-0004');
    RAISE NOTICE 'TEST FAILED - payment was saved';
EXCEPTION WHEN OTHERS THEN
    RAISE NOTICE 'BLOCKED as expected: %', SQLERRM;
END $$;

DO $$ BEGIN RAISE NOTICE; END $$;
DO $$ BEGIN
    INSERT INTO payments (application_id, amount, payment_method, transaction_ref)
    VALUES (9, 150, 'CASH', 'CSH-DEMO-0005');
    RAISE NOTICE 'TEST FAILED - payment was saved';
EXCEPTION WHEN OTHERS THEN
    RAISE NOTICE 'BLOCKED as expected: %', SQLERRM;
END $$;

DO $$ BEGIN RAISE NOTICE; END $$;
DO $$ BEGIN
    UPDATE applications SET assigned_officer_id = 11, status = 'UNDER_REVIEW'
    WHERE application_id = 35;
    RAISE NOTICE 'TEST FAILED - inactive officer was assigned';
EXCEPTION WHEN OTHERS THEN
    RAISE NOTICE 'BLOCKED as expected: %', SQLERRM;
END $$;

DO $$ BEGIN RAISE NOTICE; END $$;
DO $$ BEGIN
    UPDATE applications SET assigned_officer_id = 9, status = 'UNDER_REVIEW'
    WHERE application_id = 35;
    RAISE NOTICE 'TEST FAILED - officer from another office was assigned';
EXCEPTION WHEN OTHERS THEN
    RAISE NOTICE 'BLOCKED as expected: %', SQLERRM;
END $$;

DO $$ BEGIN RAISE NOTICE; END $$;
DO $$ BEGIN
    UPDATE permits SET status = 'ACTIVE' WHERE permit_id = 23;
    RAISE NOTICE 'TEST FAILED - revoked permit was re-activated';
EXCEPTION WHEN OTHERS THEN
    RAISE NOTICE 'BLOCKED as expected: %', SQLERRM;
END $$;

DO $$ BEGIN RAISE NOTICE; END $$;
DO $$ BEGIN
    UPDATE permits SET status = 'ACTIVE' WHERE permit_id = 8;
    RAISE NOTICE 'TEST FAILED - expired permit was re-activated';
EXCEPTION WHEN OTHERS THEN
    RAISE NOTICE 'BLOCKED as expected: %', SQLERRM;
END $$;


DO $$ BEGIN RAISE NOTICE; END $$;
DO $$
DECLARE v_number VARCHAR;
BEGIN
    CALL sp_issue_permit(28, 2, v_number);
    RAISE NOTICE 'TEST FAILED - reviewer issued a permit';
EXCEPTION WHEN OTHERS THEN
    RAISE NOTICE 'BLOCKED as expected: %', SQLERRM;
END $$;

DO $$ BEGIN RAISE NOTICE; END $$;
DO $$
DECLARE v_number VARCHAR;
BEGIN
    CALL sp_issue_permit(28, 5, v_number);
    RAISE NOTICE 'TEST FAILED - permit issued by an officer from another office';
EXCEPTION WHEN OTHERS THEN
    RAISE NOTICE 'BLOCKED as expected: %', SQLERRM;
END $$;

DO $$ BEGIN RAISE NOTICE; END $$;
DO $$ BEGIN
    PERFORM set_config('app.officer_id', '2', true);          -- "log in" as OFF-002
    UPDATE applications SET status = 'APPROVED' WHERE application_id = 31;
    PERFORM set_config('app.officer_id', '', true);
    RAISE NOTICE 'TEST FAILED - reviewer approved an application';
EXCEPTION WHEN OTHERS THEN
    RAISE NOTICE 'BLOCKED as expected: %', SQLERRM;
END $$;

DO $$ BEGIN RAISE NOTICE; END $$;
DO $$ BEGIN
    PERFORM set_config('app.officer_id', '2', true);
    UPDATE applications SET assigned_officer_id = 3, status = 'UNDER_REVIEW' WHERE application_id = 38;
    PERFORM set_config('app.officer_id', '', true);
    RAISE NOTICE 'TEST FAILED - reviewer assigned another officer';
EXCEPTION WHEN OTHERS THEN
    RAISE NOTICE 'BLOCKED as expected: %', SQLERRM;
END $$;

DO $$ BEGIN RAISE NOTICE; END $$;
DO $$ BEGIN
    PERFORM set_config('app.officer_id', '1', true);
    UPDATE permits SET status = 'REVOKED' WHERE permit_id = 2;
    PERFORM set_config('app.officer_id', '', true);
    RAISE NOTICE 'TEST FAILED - supervisor revoked a permit';
EXCEPTION WHEN OTHERS THEN
    RAISE NOTICE 'BLOCKED as expected: %', SQLERRM;
END $$;



DO $$ BEGIN RAISE NOTICE; END $$;
SELECT role, COUNT(*) AS permissions, string_agg(permission, ', ' ORDER BY permission) AS allowed
FROM role_permissions GROUP BY role ORDER BY permissions;

DO $$ BEGIN RAISE NOTICE; END $$;
SELECT staff_number, role, fn_has_permission(officer_id, 'ISSUE_PERMIT') AS can_issue
FROM officers WHERE officer_id IN (1, 2, 10, 11) ORDER BY officer_id;

DO $$ BEGIN RAISE NOTICE; END $$;
SELECT * FROM fn_verify_permit('DL-2025-00001')
UNION ALL SELECT * FROM fn_verify_permit('DL-2025-00003')
UNION ALL SELECT * FROM fn_verify_permit('bl-2026-00006');
SELECT COUNT(*) AS rows_for_fake_number FROM fn_verify_permit('XX-9999-00000');

DO $$ BEGIN RAISE NOTICE; END $$;
SELECT p.permit_number, p.expiry_date, t.base_fee, fn_renewal_fee(p.permit_id) AS renewal_fee
FROM permits p
JOIN applications a ON a.application_id = p.application_id
JOIN permit_types t ON t.permit_type_id = a.permit_type_id
WHERE p.permit_id IN (2, 8, 9)
ORDER BY p.permit_id;

DO $$ BEGIN RAISE NOTICE; END $$;
SELECT set_config('app.officer_id', '1', true);            
UPDATE permits SET status = 'SUSPENDED' WHERE permit_id = 2;
SELECT set_config('app.officer_id', '', true);
SELECT l.action, l.table_name, l.record_id, o.staff_number AS done_by, l.details
FROM audit_log l LEFT JOIN officers o ON o.officer_id = l.officer_id
WHERE l.table_name = 'permits' AND l.record_id = 2
ORDER BY l.audit_id DESC LIMIT 1;

DO $$ BEGIN RAISE NOTICE; END $$;
SELECT * FROM vw_processing_times WHERE office_name LIKE 'Freetown%';



DO $$ BEGIN RAISE NOTICE; END $$;
SAVEPOINT before_mistake;

DELETE FROM permit_renewals;
DELETE FROM payments;
SELECT COUNT(*) AS payments_after_delete FROM payments;      

ROLLBACK TO SAVEPOINT before_mistake;
SELECT COUNT(*) AS payments_after_rollback FROM payments;    

DO $$ BEGIN RAISE NOTICE; END $$;
SELECT COUNT(*) AS payments_before FROM payments;
DO $$ BEGIN
    CALL sp_renew_permit(1, 1, 'BANK_TRANSFER', 'BT-25010811');
EXCEPTION WHEN OTHERS THEN
    RAISE NOTICE 'Renewal failed and was fully undone: %', SQLERRM;
END $$;
SELECT COUNT(*) AS payments_after FROM payments;
SELECT permit_number, expiry_date FROM permits WHERE permit_id = 1;   



DO $$ BEGIN RAISE NOTICE; END $$;
SET LOCAL enable_seqscan = off;   
EXPLAIN SELECT * FROM individual_applicants WHERE nin = 'SLN19880412001';

DO $$ BEGIN RAISE NOTICE; END $$;
EXPLAIN SELECT permit_number FROM permits
WHERE status = 'ACTIVE' AND expiry_date < CURRENT_DATE + 30;


ROLLBACK;  

DO $$ BEGIN RAISE NOTICE '================================================================'; END $$;
DO $$ BEGIN RAISE NOTICE ' DEMO END - all changes rolled back, database is unchanged'; END $$;
DO $$ BEGIN RAISE NOTICE '================================================================'; END $$;
