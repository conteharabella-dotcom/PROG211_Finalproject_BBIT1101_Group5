CREATE OR REPLACE FUNCTION fn_calculate_expiry(p_permit_type_id INT, p_issue_date DATE)
RETURNS DATE
LANGUAGE plpgsql
AS $$
DECLARE
    v_months INT;
BEGIN
    SELECT validity_months INTO v_months
    FROM permit_types
    WHERE permit_type_id = p_permit_type_id;
    IF v_months IS NULL THEN
        RAISE EXCEPTION 'Permit type % does not exist', p_permit_type_id;
    END IF;
    RETURN (p_issue_date + make_interval(months => v_months))::DATE;
END;
$$;


CREATE OR REPLACE FUNCTION fn_applicant_name(p_applicant_id INT)
RETURNS VARCHAR
LANGUAGE sql
AS $$
    SELECT COALESCE(i.first_name || ' ' || i.last_name, b.business_name)
    FROM applicants a
    LEFT JOIN individual_applicants i ON i.applicant_id = a.applicant_id
    LEFT JOIN business_applicants  b ON b.applicant_id = a.applicant_id
    WHERE a.applicant_id = p_applicant_id;
$$;


CREATE OR REPLACE FUNCTION fn_is_paid(p_application_id INT)
RETURNS BOOLEAN
LANGUAGE sql
AS $$
    SELECT EXISTS (
        SELECT 1 FROM payments
        WHERE application_id = p_application_id
          AND status = 'COMPLETED'
    );
$$;


CREATE OR REPLACE FUNCTION fn_next_application_number()
RETURNS VARCHAR
LANGUAGE plpgsql
AS $$
DECLARE
    v_year TEXT := TO_CHAR(CURRENT_DATE, 'YYYY');
    v_last INT;
BEGIN
    SELECT COALESCE(MAX(SPLIT_PART(application_number, '-', 3)::INT), 0)
    INTO v_last
    FROM applications
    WHERE application_number LIKE 'APP-' || v_year || '-%';
    RETURN 'APP-' || v_year || '-' || LPAD((v_last + 1)::TEXT, 4, '0');
END;
$$;


ALTER TABLE applications
    ALTER COLUMN application_number SET DEFAULT fn_next_application_number();


CREATE OR REPLACE FUNCTION fn_next_permit_number(p_permit_type_id INT)
RETURNS VARCHAR
LANGUAGE plpgsql
AS $$
DECLARE
    v_prefix TEXT;
    v_year   TEXT := TO_CHAR(CURRENT_DATE, 'YYYY');
    v_last   INT;
BEGIN
    SELECT LEFT(type_code, 2) INTO v_prefix
    FROM permit_types WHERE permit_type_id = p_permit_type_id;
    SELECT COALESCE(MAX(SPLIT_PART(permit_number, '-', 3)::INT), 0)
    INTO v_last
    FROM permits
    WHERE permit_number LIKE v_prefix || '-' || v_year || '-%';
    RETURN v_prefix || '-' || v_year || '-' || LPAD((v_last + 1)::TEXT, 5, '0');
END;
$$;



CREATE OR REPLACE FUNCTION fn_mark_expired_permits()
RETURNS INT
LANGUAGE plpgsql
AS $$
DECLARE
    v_count INT;
BEGIN
    UPDATE permits
    SET status = 'EXPIRED'
    WHERE status = 'ACTIVE'
      AND expiry_date < CURRENT_DATE;
    GET DIAGNOSTICS v_count = ROW_COUNT;   
    RETURN v_count;
END;
$$;



CREATE OR REPLACE FUNCTION fn_current_officer()
RETURNS INT
LANGUAGE sql
STABLE
AS $$
    SELECT NULLIF(current_setting('app.officer_id', true), '')::INT;
$$;



CREATE OR REPLACE FUNCTION fn_has_permission(p_officer_id INT, p_permission VARCHAR)
RETURNS BOOLEAN
LANGUAGE sql
STABLE
AS $$
    SELECT EXISTS (
        SELECT 1
        FROM officers o
        JOIN role_permissions rp ON rp.role = o.role
        WHERE o.officer_id = p_officer_id
          AND o.is_active
          AND rp.permission = p_permission
    );
$$;



CREATE OR REPLACE FUNCTION fn_renewal_fee(p_permit_id INT)
RETURNS NUMERIC(10,2)
LANGUAGE plpgsql
STABLE
AS $$
DECLARE
    v_fee         NUMERIC(10,2);
    v_expiry      DATE;
    v_months_late INT;
BEGIN
    SELECT t.base_fee, p.expiry_date INTO v_fee, v_expiry
    FROM permits p
    JOIN applications a ON a.application_id = p.application_id
    JOIN permit_types t ON t.permit_type_id = a.permit_type_id
    WHERE p.permit_id = p_permit_id;
    IF v_fee IS NULL THEN
        RAISE EXCEPTION 'Permit % does not exist', p_permit_id;
    END IF;
    IF v_expiry >= CURRENT_DATE THEN
        RETURN v_fee;                                   
    END IF;
    v_months_late := CEIL((CURRENT_DATE - v_expiry) / 30.0);
    RETURN ROUND(v_fee * (1 + LEAST(v_months_late * 0.10, 0.50)), 2);
END;
$$;



CREATE OR REPLACE FUNCTION fn_verify_permit(p_permit_number VARCHAR)
RETURNS TABLE (permit_number VARCHAR, holder VARCHAR, permit_type VARCHAR,
               office_name VARCHAR, issue_date DATE, expiry_date DATE,
               status VARCHAR, verdict TEXT)
LANGUAGE sql
STABLE
AS $$
    SELECT p.permit_number,
           fn_applicant_name(a.applicant_id),
           t.type_name,
           o.office_name,
           p.issue_date,
           p.expiry_date,
           p.status,
           CASE
               WHEN p.status = 'ACTIVE' AND p.expiry_date >= CURRENT_DATE THEN 'VALID'
               WHEN p.status IN ('ACTIVE', 'EXPIRED')                     THEN 'EXPIRED'
               ELSE p.status                                 
           END
    FROM permits p
    JOIN applications    a ON a.application_id = p.application_id
    JOIN permit_types    t ON t.permit_type_id = a.permit_type_id
    JOIN issuing_offices o ON o.office_id      = a.office_id
    WHERE UPPER(p.permit_number) = UPPER(TRIM(p_permit_number));
$$;



CREATE OR REPLACE PROCEDURE sp_register_individual(
    p_nin         VARCHAR,
    p_first_name  VARCHAR,
    p_last_name   VARCHAR,
    p_dob         DATE,
    p_gender      CHAR,
    p_phone       VARCHAR,
    p_email       VARCHAR,
    p_address     VARCHAR,
    p_district_id INT,
    INOUT p_new_applicant_id INT DEFAULT NULL     
)
LANGUAGE plpgsql
AS $$
BEGIN
    INSERT INTO applicants (applicant_type, email, phone, address, district_id)
    VALUES ('INDIVIDUAL', p_email, p_phone, p_address, p_district_id)
    RETURNING applicant_id INTO p_new_applicant_id;
    INSERT INTO individual_applicants (applicant_id, nin, first_name, last_name, date_of_birth, gender)
    VALUES (p_new_applicant_id, p_nin, p_first_name, p_last_name, p_dob, p_gender);
END;
$$;



CREATE OR REPLACE PROCEDURE sp_register_business(
    p_business_name   VARCHAR,
    p_reg_number      VARCHAR,
    p_sector          VARCHAR,
    p_contact_person  VARCHAR,
    p_phone           VARCHAR,
    p_email           VARCHAR,
    p_address         VARCHAR,
    p_district_id     INT,
    INOUT p_new_applicant_id INT DEFAULT NULL
)
LANGUAGE plpgsql
AS $$
BEGIN
    INSERT INTO applicants (applicant_type, email, phone, address, district_id)
    VALUES ('BUSINESS', p_email, p_phone, p_address, p_district_id)
    RETURNING applicant_id INTO p_new_applicant_id;
    INSERT INTO business_applicants (applicant_id, business_name, registration_number,
                                     business_sector, contact_person)
    VALUES (p_new_applicant_id, p_business_name, p_reg_number, p_sector, p_contact_person);
END;
$$;



CREATE OR REPLACE PROCEDURE sp_issue_permit(
    p_application_id INT,
    p_officer_id     INT,
    INOUT p_permit_number VARCHAR DEFAULT NULL    
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_status    VARCHAR;
    v_type_id   INT;
    v_office_id INT;
BEGIN
    IF NOT fn_has_permission(p_officer_id, 'ISSUE_PERMIT') THEN
        RAISE EXCEPTION 'Officer % is not allowed to issue permits (supervisors and admins only)',
                        p_officer_id;
    END IF;
    -- FOR UPDATE locks the row so two officers cannot issue it at the same time
    SELECT status, permit_type_id, office_id INTO v_status, v_type_id, v_office_id
    FROM applications
    WHERE application_id = p_application_id
    FOR UPDATE;
    IF v_office_id IS NOT NULL
       AND NOT fn_has_permission(p_officer_id, 'VIEW_ALL_OFFICES')
       AND v_office_id <> (SELECT office_id FROM officers WHERE officer_id = p_officer_id) THEN
        RAISE EXCEPTION 'Officer % works at another office and cannot issue this permit', p_officer_id;
    END IF;
    IF v_status IS NULL THEN
        RAISE EXCEPTION 'Application % does not exist', p_application_id;
    ELSIF v_status <> 'APPROVED' THEN
        RAISE EXCEPTION 'Cannot issue: application % is %, it must be APPROVED',
                        p_application_id, v_status;
    ELSIF NOT fn_is_paid(p_application_id) THEN
        RAISE EXCEPTION 'Cannot issue: application % has no completed payment',
                        p_application_id;
    END IF;
    p_permit_number := fn_next_permit_number(v_type_id);
    INSERT INTO permits (permit_number, application_id, issued_by, issue_date)
    VALUES (p_permit_number, p_application_id, p_officer_id, CURRENT_DATE);
    UPDATE applications
    SET status = 'ISSUED'
    WHERE application_id = p_application_id;
END;
$$;


CREATE OR REPLACE PROCEDURE sp_renew_permit(
    p_permit_id       INT,
    p_officer_id      INT,
    p_payment_method  VARCHAR,
    p_transaction_ref VARCHAR
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_permit      permits%ROWTYPE;       
    v_type_id     INT;
    v_fee         NUMERIC(10,2);
    v_payment_id  INT;
    v_start_from  DATE;
    v_new_expiry  DATE;
BEGIN
    IF NOT fn_has_permission(p_officer_id, 'RENEW_PERMIT') THEN
        RAISE EXCEPTION 'Officer % is not allowed to renew permits (supervisors and admins only)',
                        p_officer_id;
    END IF;
    SELECT * INTO v_permit FROM permits WHERE permit_id = p_permit_id FOR UPDATE;
    IF v_permit.permit_id IS NULL THEN
        RAISE EXCEPTION 'Permit % does not exist', p_permit_id;
    ELSIF v_permit.status IN ('SUSPENDED', 'REVOKED') THEN
        RAISE EXCEPTION 'Permit % is % and cannot be renewed',
                        v_permit.permit_number, v_permit.status;
    END IF;
   
    SELECT permit_type_id INTO v_type_id
    FROM applications WHERE application_id = v_permit.application_id;
    v_fee := fn_renewal_fee(p_permit_id);
    
    INSERT INTO payments (application_id, amount, payment_method, transaction_ref, status)
    VALUES (v_permit.application_id, v_fee, p_payment_method, p_transaction_ref, 'COMPLETED')
    RETURNING payment_id INTO v_payment_id;
    
    v_start_from := GREATEST(v_permit.expiry_date, CURRENT_DATE);
    v_new_expiry := fn_calculate_expiry(v_type_id, v_start_from);
   
    INSERT INTO permit_renewals (permit_id, payment_id, old_expiry_date, new_expiry_date, renewed_by)
    VALUES (p_permit_id, v_payment_id, v_permit.expiry_date, v_new_expiry, p_officer_id);
    UPDATE permits
    SET expiry_date = v_new_expiry,
        status      = 'ACTIVE'
    WHERE permit_id = p_permit_id;
END;
$$;



CREATE OR REPLACE FUNCTION trg_fn_set_permit_expiry()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    v_type_id INT;
BEGIN
    IF NEW.expiry_date IS NULL THEN
        SELECT permit_type_id INTO v_type_id
        FROM applications WHERE application_id = NEW.application_id;
        NEW.expiry_date := fn_calculate_expiry(v_type_id, NEW.issue_date);
    END IF;
    RETURN NEW;           
END;
$$;



CREATE TRIGGER trg_set_permit_expiry
BEFORE INSERT ON permits
FOR EACH ROW
EXECUTE FUNCTION trg_fn_set_permit_expiry();



CREATE OR REPLACE FUNCTION trg_fn_check_eligibility()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    v_category       VARCHAR;
    v_type_code      VARCHAR;
    v_applicant_type VARCHAR;
    v_age            INT;
BEGIN
    SELECT category, type_code INTO v_category, v_type_code
    FROM permit_types WHERE permit_type_id = NEW.permit_type_id;
    IF v_category <> 'DRIVING' THEN
        RETURN NEW;        
    END IF;
    SELECT applicant_type INTO v_applicant_type
    FROM applicants WHERE applicant_id = NEW.applicant_id;
    IF v_applicant_type <> 'INDIVIDUAL' THEN
        RAISE EXCEPTION 'Driving permits can only be issued to individuals, not businesses';
    END IF;
    SELECT EXTRACT(YEAR FROM AGE(CURRENT_DATE, date_of_birth))::INT INTO v_age
    FROM individual_applicants WHERE applicant_id = NEW.applicant_id;
    IF v_type_code = 'DL-LRN' AND v_age < 16 THEN
        RAISE EXCEPTION 'Applicant is % years old; a learner permit requires age 16+', v_age;
    ELSIF v_type_code <> 'DL-LRN' AND v_age < 18 THEN
        RAISE EXCEPTION 'Applicant is % years old; a driving licence requires age 18+', v_age;
    END IF;
    RETURN NEW;
END;
$$;


CREATE TRIGGER trg_check_eligibility
BEFORE INSERT ON applications
FOR EACH ROW
EXECUTE FUNCTION trg_fn_check_eligibility();



CREATE OR REPLACE FUNCTION trg_fn_check_status_change()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    IF NEW.status = OLD.status THEN
        RETURN NEW;        
    END IF;
    IF NOT (
           (OLD.status = 'SUBMITTED'    AND NEW.status IN ('UNDER_REVIEW', 'CANCELLED'))
        OR (OLD.status = 'UNDER_REVIEW' AND NEW.status IN ('APPROVED', 'REJECTED', 'CANCELLED'))
        OR (OLD.status = 'APPROVED'     AND NEW.status = 'ISSUED')
    ) THEN
        RAISE EXCEPTION 'Invalid status change: % -> %', OLD.status, NEW.status;
    END IF;
    IF NEW.status = 'UNDER_REVIEW' AND NEW.assigned_officer_id IS NULL THEN
        RAISE EXCEPTION 'Assign an officer before moving the application to UNDER_REVIEW';
    END IF;
    
    IF NEW.status = 'UNDER_REVIEW' AND NOT EXISTS (
           SELECT 1 FROM officers
           WHERE officer_id = NEW.assigned_officer_id
             AND is_active
             AND office_id = NEW.office_id) THEN
        RAISE EXCEPTION 'Officer % is inactive or does not work at this office', NEW.assigned_officer_id;
    END IF;
   
    IF fn_current_officer() IS NOT NULL THEN
        IF NEW.status IN ('APPROVED', 'REJECTED')
           AND NOT fn_has_permission(fn_current_officer(), 'DECIDE_APPLICATION') THEN
            RAISE EXCEPTION 'Only a supervisor or admin can approve or reject applications';
        ELSIF NEW.status = 'CANCELLED'
           AND NOT fn_has_permission(fn_current_officer(), 'CANCEL_APPLICATION') THEN
            RAISE EXCEPTION 'Only a supervisor or admin can cancel applications';
        ELSIF NEW.status = 'UNDER_REVIEW'
           AND NEW.assigned_officer_id <> fn_current_officer()
           AND NOT fn_has_permission(fn_current_officer(), 'ASSIGN_ANY_OFFICER') THEN
            RAISE EXCEPTION 'A reviewer can only assign applications to themselves';
        END IF;
    END IF;
    
    IF NEW.status IN ('APPROVED', 'REJECTED') THEN
        NEW.decided_at := CURRENT_TIMESTAMP;
    END IF;
    RETURN NEW;
END;
$$;


CREATE TRIGGER trg_check_status_change
BEFORE UPDATE OF status ON applications
FOR EACH ROW
EXECUTE FUNCTION trg_fn_check_status_change();


CREATE OR REPLACE FUNCTION trg_fn_log_status_change()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    IF TG_OP = 'INSERT' THEN                 
        INSERT INTO application_status_history
               (application_id, old_status, new_status, changed_by, remarks)
        VALUES (NEW.application_id, NULL, NEW.status,
                COALESCE(fn_current_officer(), NEW.assigned_officer_id),
                'Application received');
    ELSIF NEW.status <> OLD.status THEN       
        INSERT INTO application_status_history
               (application_id, old_status, new_status, changed_by, remarks)
        VALUES (NEW.application_id, OLD.status, NEW.status,
                COALESCE(fn_current_officer(), NEW.assigned_officer_id),
                CASE WHEN NEW.status IN ('APPROVED', 'REJECTED', 'CANCELLED')
                     THEN NEW.decision_notes
                     ELSE 'Status changed to ' || NEW.status
                END);
    END IF;
    RETURN NULL;           
END;
$$;


CREATE TRIGGER trg_log_status_change
AFTER INSERT OR UPDATE OF status ON applications
FOR EACH ROW
EXECUTE FUNCTION trg_fn_log_status_change();


CREATE OR REPLACE FUNCTION trg_fn_check_payment()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    v_status VARCHAR;
BEGIN
    SELECT status INTO v_status
    FROM applications WHERE application_id = NEW.application_id;
    IF v_status IN ('REJECTED', 'CANCELLED') THEN
        RAISE EXCEPTION 'Cannot record a payment: application % is %',
                        NEW.application_id, v_status;
    END IF;
    RETURN NEW;
END;
$$;


CREATE TRIGGER trg_check_payment
BEFORE INSERT ON payments
FOR EACH ROW
EXECUTE FUNCTION trg_fn_check_payment();


CREATE OR REPLACE FUNCTION trg_fn_check_permit_status()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    IF NEW.status = OLD.status THEN
        RETURN NEW;
    END IF;
    IF OLD.status = 'REVOKED' THEN
        RAISE EXCEPTION 'Permit % is REVOKED; a revoked permit cannot be changed', OLD.permit_number;
    END IF;
    IF NEW.status = 'SUSPENDED' AND OLD.status <> 'ACTIVE' THEN
        RAISE EXCEPTION 'Only an ACTIVE permit can be suspended (permit % is %)',
                        OLD.permit_number, OLD.status;
    END IF;
    IF NEW.status = 'EXPIRED' AND NEW.expiry_date >= CURRENT_DATE THEN
        RAISE EXCEPTION 'Permit % has not reached its expiry date yet', OLD.permit_number;
    END IF;
    IF NEW.status = 'ACTIVE' AND NEW.expiry_date < CURRENT_DATE THEN
        RAISE EXCEPTION 'Permit % expired on %; renew it instead of re-activating it',
                        OLD.permit_number, NEW.expiry_date;
    END IF;
    
    
    IF fn_current_officer() IS NOT NULL AND NOT fn_has_permission(fn_current_officer(),
           CASE
               WHEN NEW.status = 'REVOKED'                            THEN 'REVOKE_PERMIT'
               WHEN NEW.status = 'EXPIRED'                            THEN 'RUN_MAINTENANCE'
               WHEN NEW.status = 'ACTIVE' AND OLD.status = 'EXPIRED'  THEN 'RENEW_PERMIT'
               ELSE 'SUSPEND_PERMIT'                     -- suspend or lift a suspension
           END) THEN
        RAISE EXCEPTION 'Your role is not allowed to change permit % to %',
                        OLD.permit_number, NEW.status;
    END IF;
    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_check_permit_status
BEFORE UPDATE OF status ON permits
FOR EACH ROW
EXECUTE FUNCTION trg_fn_check_permit_status();


CREATE OR REPLACE FUNCTION trg_fn_audit()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    v_old     JSONB;
    v_new     JSONB;
    v_changes JSONB := '{}'::JSONB;
    v_key     TEXT;
BEGIN
    IF TG_OP IN ('UPDATE', 'DELETE') THEN
        v_old := to_jsonb(OLD) - 'password_hash' - 'last_login';
    END IF;
    IF TG_OP IN ('INSERT', 'UPDATE') THEN
        v_new := to_jsonb(NEW) - 'password_hash' - 'last_login';
    END IF;
    IF TG_OP = 'UPDATE' THEN
        -- keep only the columns whose value actually changed
        FOR v_key IN SELECT jsonb_object_keys(v_new) LOOP
            IF v_new -> v_key IS DISTINCT FROM v_old -> v_key THEN
                v_changes := v_changes || jsonb_build_object(v_key,
                             jsonb_build_object('old', v_old -> v_key, 'new', v_new -> v_key));
            END IF;
        END LOOP;
        -- read the column through JSONB, because only the officers table has it
        IF (to_jsonb(NEW) ->> 'password_hash') IS DISTINCT FROM (to_jsonb(OLD) ->> 'password_hash') THEN
            v_changes := v_changes || '{"password": "changed"}'::JSONB;
        END IF;
        IF v_changes = '{}'::JSONB THEN
            RETURN NULL;                     
        END IF;
    ELSIF TG_OP = 'INSERT' THEN
        v_changes := v_new;
    ELSE
        v_changes := v_old;
    END IF;
    INSERT INTO audit_log (officer_id, action, table_name, record_id, details)
    VALUES (fn_current_officer(), TG_OP, TG_TABLE_NAME,
            (COALESCE(v_new, v_old) ->> TG_ARGV[0])::INT, v_changes);
    RETURN NULL;
END;
$$;

CREATE TRIGGER trg_audit_permits
AFTER INSERT OR UPDATE OR DELETE ON permits
FOR EACH ROW EXECUTE FUNCTION trg_fn_audit('permit_id');

CREATE TRIGGER trg_audit_payments
AFTER INSERT OR UPDATE OR DELETE ON payments
FOR EACH ROW EXECUTE FUNCTION trg_fn_audit('payment_id');

CREATE TRIGGER trg_audit_officers
AFTER INSERT OR UPDATE OR DELETE ON officers
FOR EACH ROW EXECUTE FUNCTION trg_fn_audit('officer_id');

CREATE TRIGGER trg_audit_permit_types
AFTER INSERT OR UPDATE OR DELETE ON permit_types
FOR EACH ROW EXECUTE FUNCTION trg_fn_audit('permit_type_id');


CREATE OR REPLACE VIEW vw_application_details AS
SELECT
    a.application_id,
    a.application_number,
    fn_applicant_name(a.applicant_id)        AS applicant_name,
    ap.applicant_type,
    t.type_name                              AS permit_type,
    t.category,
    o.office_name,
    off.first_name || ' ' || off.last_name   AS assigned_officer,
    a.status,
    a.submitted_at::DATE                     AS submitted_on,
    a.decided_at::DATE                       AS decided_on,
    t.base_fee                               AS fee,
    fn_is_paid(a.application_id)             AS is_paid
FROM applications a
JOIN applicants      ap  ON ap.applicant_id    = a.applicant_id
JOIN permit_types    t   ON t.permit_type_id   = a.permit_type_id
JOIN issuing_offices o   ON o.office_id        = a.office_id
LEFT JOIN officers   off ON off.officer_id     = a.assigned_officer_id;   



CREATE OR REPLACE VIEW vw_permit_register AS
SELECT
    p.permit_id,
    p.permit_number,
    fn_applicant_name(a.applicant_id)  AS holder,
    t.type_name                        AS permit_type,
    o.office_name,
    p.issue_date,
    p.expiry_date,
    (p.expiry_date - CURRENT_DATE)     AS days_left,
    p.status
FROM permits p
JOIN applications    a ON a.application_id = p.application_id
JOIN permit_types    t ON t.permit_type_id = a.permit_type_id
JOIN issuing_offices o ON o.office_id      = a.office_id;



CREATE OR REPLACE VIEW vw_permits_expiring_soon AS
SELECT permit_number, holder, permit_type, office_name, expiry_date, days_left
FROM vw_permit_register
WHERE status = 'ACTIVE'
  AND days_left BETWEEN 0 AND 30
ORDER BY days_left;



CREATE OR REPLACE VIEW vw_revenue_summary AS
SELECT
    o.office_name,
    t.category,
    COUNT(*)        AS payments_received,
    SUM(pay.amount) AS total_sle
FROM payments pay
JOIN applications    a ON a.application_id = pay.application_id
JOIN permit_types    t ON t.permit_type_id = a.permit_type_id
JOIN issuing_offices o ON o.office_id      = a.office_id
WHERE pay.status = 'COMPLETED'
GROUP BY o.office_name, t.category
ORDER BY o.office_name, t.category;



CREATE OR REPLACE VIEW vw_officer_workload AS
SELECT
    off.staff_number,
    off.first_name || ' ' || off.last_name                         AS officer,
    o.office_name,
    COUNT(a.application_id) FILTER (WHERE a.status = 'UNDER_REVIEW') AS pending_review,
    COUNT(a.application_id) FILTER (WHERE a.status = 'APPROVED')     AS awaiting_issue,
    COUNT(a.application_id) FILTER (WHERE a.status IN ('ISSUED', 'REJECTED')) AS completed
FROM officers off
JOIN issuing_offices o ON o.office_id = off.office_id
LEFT JOIN applications a ON a.assigned_officer_id = off.officer_id
WHERE off.is_active
GROUP BY off.staff_number, off.first_name, off.last_name, o.office_name
ORDER BY pending_review DESC, officer;



CREATE OR REPLACE VIEW vw_recent_activity AS
SELECT 'New applicant' AS activity, fn_applicant_name(applicant_id) AS details,
       registered_at AS happened_at
FROM applicants
UNION ALL
SELECT 'New application', application_number || ' - ' || fn_applicant_name(applicant_id), submitted_at
FROM applications
UNION ALL
SELECT 'Status change', a.application_number || ': ' || COALESCE(h.old_status, '-') || ' -> ' || h.new_status,
       h.changed_at
FROM application_status_history h
JOIN applications a ON a.application_id = h.application_id
UNION ALL
SELECT 'Payment', transaction_ref || ' - SLE ' || amount || ' (' || status || ')', paid_at
FROM payments
UNION ALL
SELECT 'Permit renewed', p.permit_number || ' now expires ' || r.new_expiry_date, r.renewed_at
FROM permit_renewals r
JOIN permits p ON p.permit_id = r.permit_id;



CREATE OR REPLACE VIEW vw_processing_times AS
SELECT
    o.office_name,
    t.category,
    COUNT(*)                                                         AS decided,
    ROUND(AVG(EXTRACT(EPOCH FROM (a.decided_at - a.submitted_at)) / 86400)::NUMERIC, 1) AS avg_days,
    ROUND(MAX(EXTRACT(EPOCH FROM (a.decided_at - a.submitted_at)) / 86400)::NUMERIC, 1) AS slowest_days
FROM applications a
JOIN issuing_offices o ON o.office_id      = a.office_id
JOIN permit_types    t ON t.permit_type_id = a.permit_type_id
WHERE a.decided_at IS NOT NULL
GROUP BY o.office_name, t.category
ORDER BY o.office_name, t.category;



CREATE INDEX idx_applications_status       ON applications (status);

CREATE INDEX idx_applications_applicant    ON applications (applicant_id);
CREATE INDEX idx_applications_officer      ON applications (assigned_officer_id);


CREATE INDEX idx_payments_application      ON payments (application_id);


CREATE INDEX idx_history_application_time  ON application_status_history (application_id, changed_at);


CREATE INDEX idx_individuals_name          ON individual_applicants (last_name, first_name);


CREATE INDEX idx_permits_active_expiry     ON permits (expiry_date) WHERE status = 'ACTIVE';


CREATE INDEX idx_audit_log_time            ON audit_log (logged_at DESC);
CREATE INDEX idx_audit_log_officer         ON audit_log (officer_id);


SELECT 'function/procedure' AS object_type, routine_name AS name
FROM information_schema.routines
WHERE routine_schema = 'public' AND routine_name NOT LIKE 'trg_fn_%'
UNION ALL
SELECT 'trigger', DISTINCT_trigger.trigger_name
FROM (SELECT DISTINCT trigger_name FROM information_schema.triggers
      WHERE trigger_schema = 'public') AS DISTINCT_trigger
UNION ALL
SELECT 'view', table_name FROM information_schema.views WHERE table_schema = 'public'
UNION ALL
SELECT 'index', indexname FROM pg_indexes WHERE schemaname = 'public' AND indexname LIKE 'idx_%'
ORDER BY 1, 2;
