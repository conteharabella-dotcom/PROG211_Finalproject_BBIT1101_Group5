BEGIN;

ALTER TABLE applications DISABLE TRIGGER trg_log_status_change;
ALTER TABLE payments     DISABLE TRIGGER trg_check_payment;
ALTER TABLE payments     DISABLE TRIGGER trg_audit_payments;
ALTER TABLE permits      DISABLE TRIGGER trg_audit_permits;


INSERT INTO applicants (applicant_type, email, phone, address, district_id, registered_at) 
VALUES
('INDIVIDUAL', 'sallu.koroma@gmail.com',       '+232 76 512 301', '12 Pademba Road, Freetown',        1, '2026-05-04 09:10'),
('INDIVIDUAL', 'yeabu.sesay@gmail.com',        '+232 77 640 228', 'Grafton Junction, Waterloo',       2, '2026-02-23 08:50'),
('INDIVIDUAL', 'alie.mansaray@yahoo.com',      '+232 78 301 557', '9 Azzolini Highway, Makeni',       3, '2026-04-13 10:30'),
('INDIVIDUAL', 'kumba.sam@gmail.com',          '+232 79 118 640', 'Tankoro Road, Koidu',             16, '2026-11-25 09:30'),
('INDIVIDUAL', 'momoh.kallon@gmail.com',       '+232 76 884 019', '27 Mahei Boima Road, Bo',         10, '2025-12-10 11:00'),
('INDIVIDUAL', 'isata.kamara@gmail.com',       '+232 77 205 946', '4 Hangha Road, Kenema',           15, '2026-11-20 10:20'),
('INDIVIDUAL', 'tamba.fillie@gmail.com',       '+232 88 467 302', 'Old Port Road, Port Loko',         9, '2026-08-10 09:45'),
('INDIVIDUAL', 'nancy.george@gmail.com',       '+232 76 930 784', '7 Wilkinson Road, Freetown',       1, '2026-09-15 14:00'),
('INDIVIDUAL', 'osman.bangura03@gmail.com',    '+232 79 552 160', 'Hastings Road, Waterloo',          2, '2026-02-23 09:30'),
('INDIVIDUAL', 'christiana.lebbie@gmail.com',  '+232 77 381 425', '3 Coronation Field Road, Bo',     10, '2026-09-07 09:00'),
('INDIVIDUAL', 'abdul.sesay88@gmail.com',      '+232 76 704 893', 'Hospital Road, Kenema',           15, '2026-11-03 08:40'),
('INDIVIDUAL', 'fatu.kamanda@gmail.com',       '+232 78 615 207', 'Koidu Main Street, Koidu',        16, '2026-01-19 10:15'),
('BUSINESS',   'info@freetownprintworks.sl',   '+232 76 220 450', 'Siaka Stevens Street, Freetown',   1, '2026-07-01 10:00'),
('BUSINESS',   'makenimotors@gmail.com',       '+232 77 903 118', 'Teko Road, Makeni',                3, '2025-09-22 09:20'),
('BUSINESS',   'boriverside.guesthouse@gmail.com','+232 76 345 671', 'Bo-Kenema Highway, Bo',        10, '2026-08-04 12:00'),
('BUSINESS',   'kenemafreshfoods@gmail.com',   '+232 77 860 293', 'Maxwell Khobe Street, Kenema',    15, '2026-03-09 11:10'),
('BUSINESS',   'portlokoblocks@gmail.com',     '+232 78 192 704', 'Lungi Road, Port Loko',            9, '2026-09-02 10:40'),
('BUSINESS',   'info@westsidemedical.sl',      '+232 79 731 806', 'Congo Cross, Freetown',            1, '2026-10-12 09:00'),
('BUSINESS',   'waterloocashew@gmail.com',     '+232 76 457 318', 'Lumpa Road, Waterloo',             2, '2026-05-18 13:30');



INSERT INTO individual_applicants (applicant_id, nin, first_name, last_name, date_of_birth, gender)
SELECT a.applicant_id, v.nin, v.first_name, v.last_name, v.dob::DATE, v.gender
FROM (VALUES
    ('sallu.koroma@gmail.com',      'SLN19900314101', 'Sallu',      'Koroma',    '1990-03-14', 'M'),
    ('yeabu.sesay@gmail.com',       'SLN19970821102', 'Yeabu',      'Sesay',     '1997-08-21', 'F'),
    ('alie.mansaray@yahoo.com',     'SLN19841205103', 'Alie',       'Mansaray',  '1984-12-05', 'M'),
    ('kumba.sam@gmail.com',         'SLN20010530104', 'Kumba',      'Sam',       '2001-05-30', 'F'),
    ('momoh.kallon@gmail.com',      'SLN19760917105', 'Momoh',      'Kallon',    '1976-09-17', 'M'),
    ('isata.kamara@gmail.com',      'SLN19930109106', 'Isata',      'Kamara',    '1993-01-09', 'F'),
    ('tamba.fillie@gmail.com',      'SLN19991123107', 'Tamba',      'Fillie',    '1999-11-23', 'M'),
    ('nancy.george@gmail.com',      'SLN19870702108', 'Nancy',      'George',    '1987-07-02', 'F'),
    ('osman.bangura03@gmail.com',   'SLN20030411109', 'Osman',      'Bangura',   '2003-04-11', 'M'),
    ('christiana.lebbie@gmail.com', 'SLN19950227110', 'Christiana', 'Lebbie',    '1995-02-27', 'F'),
    ('abdul.sesay88@gmail.com',     'SLN19881019111', 'Abdul',      'Sesay',     '1988-10-19', 'M'),
    ('fatu.kamanda@gmail.com',      'SLN20001212112', 'Fatu',       'Kamanda',   '2000-12-12', 'F')
) AS v(email, nin, first_name, last_name, dob, gender)
JOIN applicants a ON a.email = v.email;


INSERT INTO business_applicants (applicant_id, business_name, registration_number, business_sector, contact_person)
SELECT a.applicant_id, v.business_name, v.reg_no, v.sector, v.contact
FROM (VALUES
    ('info@freetownprintworks.sl',       'Freetown Print Works Ltd',            'BRN-2021-03104', 'Printing & Publishing',  'Ishmael Cole'),
    ('makenimotors@gmail.com',           'Makeni Motors & Tyres',               'BRN-2019-02261', 'Automotive',             'Alimamy Kamara'),
    ('boriverside.guesthouse@gmail.com', 'Bo Riverside Guest House',            'BRN-2020-04417', 'Hospitality',            'Josephine Sandy'),
    ('kenemafreshfoods@gmail.com',       'Kenema Fresh Foods Market Ltd',       'BRN-2022-05130', 'Food Retail',            'Ansumana Konneh'),
    ('portlokoblocks@gmail.com',         'Port Loko Blocks & Cement Supplies',  'BRN-2023-01876', 'Construction Supplies',  'Foday Kamara'),
    ('info@westsidemedical.sl',          'Westside Medical Clinic',             'BRN-2018-02954', 'Health & Pharmacy',      'Rugiatu Kallon'),
    ('waterloocashew@gmail.com',         'Waterloo Cashew Exporters',           'BRN-2024-00612', 'Agriculture',            'Sheku Turay')
) AS v(email, business_name, reg_no, sector, contact)
JOIN applicants a ON a.email = v.email;


CREATE TEMP TABLE new_apps (
    code           VARCHAR(4)   PRIMARY KEY,
    email          VARCHAR(100) NOT NULL,
    permit_type_id INT          NOT NULL,
    office_id      INT          NOT NULL,
    reviewer       VARCHAR(15),              
    site_address   VARCHAR(150),
    purpose        TEXT,
    status         VARCHAR(15)  NOT NULL,
    submitted_at   TIMESTAMP    NOT NULL,
    decided_at     TIMESTAMP,
    decision_notes TEXT,
    app_number     VARCHAR(20)
) ON COMMIT DROP;

INSERT INTO new_apps (code, email, permit_type_id, office_id, reviewer, site_address, purpose, status, submitted_at, decided_at, decision_notes) 
VALUES
('N01', 'sallu.koroma@gmail.com',           7, 1, 'OFF-002', NULL,                             'Private car licence',                     'ISSUED', '2026-05-04 09:10', '2026-05-11 10:00', 'Passed road test.'),
('N02', 'info@freetownprintworks.sl',       2, 1, 'OFF-003', 'Siaka Stevens Street, Freetown', 'Commercial printing press',               'ISSUED', '2026-07-01 10:00', '2026-07-09 15:00', 'Premises inspected and approved.'),
('N03', 'yeabu.sesay@gmail.com',            6, 2, 'OFF-004', NULL,                             'Learner permit',                          'ISSUED', '2026-06-05 09:00', '2026-06-08 11:00', 'Eye test passed.'),
('N04', 'momoh.kallon@gmail.com',           1, 5, 'OFF-007', '27 Mahei Boima Road, Bo',        'Mobile phone repair shop',                'ISSUED', '2025-12-10 11:00', '2025-12-18 10:30', 'Approved.'),
('N05', 'boriverside.guesthouse@gmail.com', 3, 5, 'OFF-007', 'Bo-Kenema Highway, Bo',          'Guest house with 60 rooms and restaurant','ISSUED', '2026-08-04 12:00', '2026-08-20 14:00', 'Tourism Board clearance seen.'),
('N06', 'portlokoblocks@gmail.com',         5, 4, 'OFF-006', 'Lungi Road, Port Loko',          'Block factory and warehouse',             'ISSUED', '2026-09-02 10:40', '2026-10-21 12:00', 'Structural engineer report accepted.'),
('N07', 'nancy.george@gmail.com',           4, 1, 'OFF-002', '7 Wilkinson Road, Freetown',     'Four-bedroom family house',               'ISSUED', '2026-09-15 14:00', '2026-11-10 11:15', 'Architectural drawings approved.'),
('N08', 'abdul.sesay88@gmail.com',          8, 6, 'OFF-009', NULL,                             'Bus driver licence',                      'ISSUED', '2026-11-03 08:40', '2026-11-12 13:00', 'Passed commercial road test.'),
('N09', 'info@westsidemedical.sl',          2, 1, 'OFF-003', 'Congo Cross, Freetown',          'Private medical clinic',                  'ISSUED', '2026-11-04 09:30', '2026-11-20 10:00', 'Medical and Dental Council licence seen.'),
('N10', 'osman.bangura03@gmail.com',        6, 2, 'OFF-004', NULL,                             'Learner permit',                          'ISSUED', '2026-02-23 09:30', '2026-02-25 10:00', 'Eye test passed.'),
('N11', 'makenimotors@gmail.com',           1, 3, 'OFF-005', 'Teko Road, Makeni',              'Tyre sales and repair',                   'ISSUED', '2025-09-22 09:20', '2025-09-29 11:00', 'Approved.'),
('N12', 'kenemafreshfoods@gmail.com',       2, 6, 'OFF-009', 'Maxwell Khobe Street, Kenema',   'Food market and cold store',              'ISSUED', '2026-03-09 11:10', '2026-03-17 15:30', 'Health inspection passed.'),
('N13', 'fatu.kamanda@gmail.com',           7, 7, 'OFF-008', NULL,                             'Private car licence',                     'ISSUED', '2026-01-19 10:15', '2026-01-26 09:45', 'Passed road test.'),
('N14', 'alie.mansaray@yahoo.com',          1, 3, 'OFF-005', '9 Azzolini Highway, Makeni',     'Provision shop',                          'ISSUED', '2026-04-13 10:30', '2026-04-20 12:00', 'Approved.'),
('N15', 'waterloocashew@gmail.com',         2, 2, 'OFF-004', 'Lumpa Road, Waterloo',           'Cashew processing and export',            'ISSUED', '2026-05-18 13:30', '2026-05-27 10:20', 'Approved.'),
('N16', 'isata.kamara@gmail.com',           7, 6, 'OFF-009', NULL,                             'Private car licence',                     'APPROVED', '2026-11-20 10:20', '2026-11-27 11:00', 'Passed road test; awaiting permit printing.'),
('N17', 'christiana.lebbie@gmail.com',      1, 5, 'OFF-007', '3 Coronation Field Road, Bo',    'Hair and beauty salon',                   'APPROVED', '2026-11-17 09:15', '2026-11-26 14:30', 'Approved; awaiting permit printing.'),
('N18', 'info@westsidemedical.sl',          5, 1, 'OFF-002', 'Congo Cross, Freetown',          'Clinic extension with two wards',         'APPROVED', '2026-10-12 09:00', '2026-12-01 10:00', 'Plans approved; bank payment still pending.'),
('N19', 'tamba.fillie@gmail.com',           4, 4, 'OFF-006', 'Old Port Road, Port Loko',       'Two-bedroom house',                       'APPROVED', '2026-10-01 11:00', '2026-11-24 15:00', 'Site visit completed.'),
('N20', 'kumba.sam@gmail.com',              6, 7, 'OFF-008', NULL,                             'Learner permit',                          'UNDER_REVIEW', '2026-11-25 09:30', NULL, NULL),
('N21', 'makenimotors@gmail.com',           5, 3, 'OFF-005', 'Teko Road, Makeni',              'Showroom and workshop building',          'UNDER_REVIEW', '2026-11-21 10:00', NULL, NULL),
('N22', 'sallu.koroma@gmail.com',           4, 1, 'OFF-003', '12 Pademba Road, Freetown',      'Add a second floor to the house',         'UNDER_REVIEW', '2026-11-26 13:20', NULL, NULL),
('N23', 'boriverside.guesthouse@gmail.com', 5, 5, 'OFF-007', 'Bo-Kenema Highway, Bo',          'Conference hall extension',               'UNDER_REVIEW', '2026-11-27 11:40', NULL, NULL),
('N24', 'abdul.sesay88@gmail.com',          1, 6, 'OFF-009', 'Hospital Road, Kenema',          'Stationery and printing shop',            'UNDER_REVIEW', '2026-11-28 09:05', NULL, NULL),
('N25', 'yeabu.sesay@gmail.com',            7, 2, 'OFF-004', NULL,                             'Upgrade from learner to Class B',         'UNDER_REVIEW', '2026-11-29 10:10', NULL, NULL),
('N26', 'nancy.george@gmail.com',           7, 1, 'OFF-002', NULL,                             'Private car licence',                     'UNDER_REVIEW', '2026-12-01 08:55', NULL, NULL),
('N27', 'momoh.kallon@gmail.com',           7, 5, NULL, NULL,                                  'Private car licence',                     'SUBMITTED', '2026-12-02 10:15', NULL, NULL),
('N28', 'portlokoblocks@gmail.com',         2, 4, NULL, 'Lungi Road, Port Loko',               'Hardware retail shop',                    'SUBMITTED', '2026-12-03 09:40', NULL, NULL),
('N29', 'kumba.sam@gmail.com',              1, 7, NULL, 'Tankoro Road, Koidu',                 'Tailoring and fashion shop',              'SUBMITTED', '2026-12-03 14:00', NULL, NULL),
('N30', 'osman.bangura03@gmail.com',        7, 2, NULL, NULL,                                  'Private car licence',                     'SUBMITTED', '2026-12-04 09:00', NULL, NULL),
('N31', 'info@freetownprintworks.sl',       5, 1, NULL, 'Siaka Stevens Street, Freetown',      'New three-storey print house',            'SUBMITTED', '2026-12-04 11:30', NULL, NULL),
('N32', 'alie.mansaray@yahoo.com',          8, 3, NULL, NULL,                                  'Truck driver licence',                    'SUBMITTED', '2026-12-05 08:45', NULL, NULL),
('N33', 'christiana.lebbie@gmail.com',      8, 5, 'OFF-007', NULL,                             'Bus driver licence',                      'REJECTED', '2026-09-07 09:00', '2026-09-21 10:30', 'Failed the commercial road test.'),
('N34', 'kenemafreshfoods@gmail.com',       5, 6, 'OFF-009', 'Maxwell Khobe Street, Kenema',   'Second storey on the market building',    'REJECTED', '2026-10-06 10:00', '2026-11-03 12:00', 'Building would block the drainage line; plans not approved.'),
('N35', 'tamba.fillie@gmail.com',           7, 4, 'OFF-006', NULL,                             'Private car licence',                     'REJECTED', '2026-08-10 09:45', '2026-08-14 11:00', 'Medical certificate was not valid.'),
-- ===== CANCELLED (2) =====
('N36', 'fatu.kamanda@gmail.com',           1, 7, 'OFF-008', 'Koidu Main Street, Koidu',       'Cosmetics shop',                          'CANCELLED', '2026-07-20 10:00', NULL, 'Withdrawn by applicant.'),
('N37', 'makenimotors@gmail.com',           2, 3, NULL,      'Teko Road, Makeni',              'Second branch',                           'CANCELLED', '2026-10-15 09:30', NULL, 'Duplicate application; cancelled by supervisor.');


UPDATE new_apps n
SET app_number = x.app_number
FROM (
    SELECT t.code,
           'APP-' || t.yr || '-' || LPAD((
               COALESCE((SELECT MAX(SPLIT_PART(a.application_number, '-', 3)::INT)
                         FROM applications a
                         WHERE a.application_number LIKE 'APP-' || t.yr || '-%'), 0)
               + ROW_NUMBER() OVER (PARTITION BY t.yr ORDER BY t.submitted_at))::TEXT, 4, '0') AS app_number
    FROM (SELECT code, submitted_at, TO_CHAR(submitted_at, 'YYYY') AS yr FROM new_apps) AS t
) AS x
WHERE x.code = n.code;


INSERT INTO applications (application_number, applicant_id, permit_type_id, office_id,
                          assigned_officer_id, site_address, purpose, status,
                          submitted_at, decided_at, decision_notes)
SELECT n.app_number, a.applicant_id, n.permit_type_id, n.office_id,
       o.officer_id, n.site_address, n.purpose, n.status,
       n.submitted_at, n.decided_at, n.decision_notes
FROM new_apps n
JOIN applicants a     ON a.email = n.email
LEFT JOIN officers o  ON o.staff_number = n.reviewer
ORDER BY n.submitted_at;


INSERT INTO payments (application_id, amount, payment_method, transaction_ref, status, paid_at)
SELECT a.application_id, pt.base_fee, v.method,
       CASE v.method WHEN 'CASH' THEN 'CSH' WHEN 'ORANGE_MONEY' THEN 'OM'
                     WHEN 'AFRIMONEY' THEN 'AM' ELSE 'BT' END
       || '-' || TO_CHAR(n.submitted_at + v.minutes * INTERVAL '1 minute', 'YYMMDD') || '-' || v.pay_code,
       v.status,
       n.submitted_at + v.minutes * INTERVAL '1 minute'
FROM (VALUES
    ('N01', 'N01A', 'ORANGE_MONEY',  'COMPLETED',  30),
    ('N02', 'N02A', 'BANK_TRANSFER', 'COMPLETED',  60),
    ('N03', 'N03A', 'CASH',          'COMPLETED',  15),
    ('N04', 'N04A', 'AFRIMONEY',     'COMPLETED',  45),
    ('N05', 'N05A', 'BANK_TRANSFER', 'FAILED',     40),     
    ('N05', 'N05B', 'BANK_TRANSFER', 'COMPLETED', 1500),    
    ('N06', 'N06A', 'BANK_TRANSFER', 'COMPLETED',  90),
    ('N07', 'N07A', 'ORANGE_MONEY',  'COMPLETED',  20),
    ('N08', 'N08A', 'CASH',          'COMPLETED',  25),
    ('N09', 'N09A', 'BANK_TRANSFER', 'COMPLETED', 120),
    ('N10', 'N10A', 'ORANGE_MONEY',  'COMPLETED',  10),
    ('N11', 'N11A', 'CASH',          'COMPLETED',  35),
    ('N12', 'N12A', 'AFRIMONEY',     'COMPLETED',  50),
    ('N13', 'N13A', 'ORANGE_MONEY',  'COMPLETED',  15),
    ('N14', 'N14A', 'CASH',          'COMPLETED',  20),
    ('N15', 'N15A', 'AFRIMONEY',     'COMPLETED',  40),
    ('N16', 'N16A', 'ORANGE_MONEY',  'COMPLETED',  20),
    ('N17', 'N17A', 'AFRIMONEY',     'COMPLETED',  30),
    ('N18', 'N18A', 'BANK_TRANSFER', 'PENDING',   300),     
    ('N19', 'N19A', 'CASH',          'COMPLETED',  25),
    ('N20', 'N20A', 'CASH',          'COMPLETED',  10),
    ('N21', 'N21A', 'BANK_TRANSFER', 'COMPLETED',  60),
    ('N22', 'N22A', 'ORANGE_MONEY',  'PENDING',    15),
    ('N23', 'N23A', 'BANK_TRANSFER', 'COMPLETED',  80),
    ('N25', 'N25A', 'AFRIMONEY',     'COMPLETED',  20),
    ('N26', 'N26A', 'ORANGE_MONEY',  'FAILED',     10),
    ('N27', 'N27A', 'CASH',          'COMPLETED',  15),
    ('N28', 'N28A', 'ORANGE_MONEY',  'COMPLETED',  30),
    ('N31', 'N31A', 'BANK_TRANSFER', 'PENDING',    45),
    ('N33', 'N33A', 'AFRIMONEY',     'COMPLETED',  30),
    ('N34', 'N34A', 'BANK_TRANSFER', 'REFUNDED',   60),     
    ('N35', 'N35A', 'ORANGE_MONEY',  'FAILED',     15),
    ('N36', 'N36A', 'CASH',          'REFUNDED',   20),
    ('N24', 'N24A', 'CASH',          'COMPLETED', 240),
    ('N29', 'N29A', 'AFRIMONEY',     'FAILED',     20)
) AS v(code, pay_code, method, status, minutes)
JOIN new_apps n      ON n.code = v.code
JOIN applications a  ON a.application_number = n.app_number
JOIN permit_types pt ON pt.permit_type_id = n.permit_type_id;


INSERT INTO permits (permit_number, application_id, issued_by, issue_date, status)
SELECT LEFT(pt.type_code, 2) || '-' || TO_CHAR(v.issue_date::DATE, 'YYYY') || '-' || LPAD((
           COALESCE((SELECT MAX(SPLIT_PART(p.permit_number, '-', 3)::INT)
                     FROM permits p
                     WHERE p.permit_number LIKE LEFT(pt.type_code, 2) || '-' || TO_CHAR(v.issue_date::DATE, 'YYYY') || '-%'), 0)
           + ROW_NUMBER() OVER (PARTITION BY LEFT(pt.type_code, 2), TO_CHAR(v.issue_date::DATE, 'YYYY')
                                ORDER BY v.issue_date))::TEXT, 5, '0'),
       a.application_id,
       o.officer_id,
       v.issue_date::DATE,
       v.status
FROM (VALUES
    ('N01', '2026-05-12', 'ACTIVE'),
    ('N02', '2026-07-10', 'ACTIVE'),
    ('N03', '2026-06-10', 'ACTIVE'),     
    ('N04', '2025-12-20', 'ACTIVE'),      
    ('N05', '2026-08-24', 'ACTIVE'),
    ('N06', '2026-10-23', 'ACTIVE'),
    ('N07', '2026-11-13', 'ACTIVE'),
    ('N08', '2026-12-01', 'ACTIVE'),
    ('N09', '2026-12-02', 'ACTIVE'),      
    ('N10', '2026-03-01', 'EXPIRED'),     
    ('N11', '2025-10-01', 'EXPIRED'),     
    ('N12', '2026-03-20', 'SUSPENDED'),
    ('N13', '2026-01-28', 'SUSPENDED'),
    ('N14', '2026-04-22', 'REVOKED'),
    ('N15', '2026-05-29', 'REVOKED')
) AS v(code, issue_date, status)
JOIN new_apps n      ON n.code = v.code
JOIN applications a  ON a.application_number = n.app_number
JOIN permit_types pt ON pt.permit_type_id = n.permit_type_id
JOIN officers o      ON o.staff_number = CASE n.office_id WHEN 1 THEN 'OFF-001'
                                                          WHEN 3 THEN 'OFF-005'
                                                          ELSE 'OFF-010' END;


INSERT INTO application_status_history (application_id, old_status, new_status, changed_by, changed_at, remarks)
SELECT application_id, old_status, new_status, changed_by, changed_at, remarks
FROM (
    WITH x AS (
        SELECT a.application_id, a.status, a.submitted_at, a.decided_at, a.decision_notes,
               a.assigned_officer_id,
               (SELECT officer_id FROM officers
                WHERE staff_number = CASE a.office_id WHEN 1 THEN 'OFF-001'
                                                      WHEN 3 THEN 'OFF-005'
                                                      ELSE 'OFF-010' END) AS decider
        FROM applications a
        JOIN new_apps n ON n.app_number = a.application_number
    )
    
    SELECT application_id, NULL AS old_status, 'SUBMITTED' AS new_status,
           NULL::INT AS changed_by, submitted_at AS changed_at, 'Application received' AS remarks
    FROM x
    UNION ALL
    
    SELECT application_id, 'SUBMITTED', 'UNDER_REVIEW', assigned_officer_id,
           submitted_at + INTERVAL '4 hours', 'Status changed to UNDER_REVIEW'
    FROM x WHERE assigned_officer_id IS NOT NULL
    UNION ALL
    
    SELECT application_id, 'UNDER_REVIEW',
           CASE WHEN status = 'REJECTED' THEN 'REJECTED' ELSE 'APPROVED' END,
           decider, decided_at, decision_notes
    FROM x WHERE status IN ('APPROVED', 'ISSUED', 'REJECTED')
    UNION ALL
   
    SELECT x.application_id, 'APPROVED', 'ISSUED', p.issued_by,
           p.issue_date + INTERVAL '10 hours', 'Permit ' || p.permit_number || ' issued'
    FROM x JOIN permits p ON p.application_id = x.application_id
    UNION ALL

    SELECT application_id,
           CASE WHEN assigned_officer_id IS NULL THEN 'SUBMITTED' ELSE 'UNDER_REVIEW' END,
           'CANCELLED', decider, submitted_at + INTERVAL '5 days', decision_notes
    FROM x WHERE status = 'CANCELLED'
) AS steps
ORDER BY changed_at;


ALTER TABLE applications ENABLE TRIGGER trg_log_status_change;
ALTER TABLE payments     ENABLE TRIGGER trg_check_payment;
ALTER TABLE payments     ENABLE TRIGGER trg_audit_payments;
ALTER TABLE permits      ENABLE TRIGGER trg_audit_permits;

COMMIT;


SELECT 'Application' AS record, status, COUNT(*) AS total FROM applications GROUP BY status
UNION ALL
SELECT 'Permit', status, COUNT(*) FROM permits GROUP BY status
UNION ALL
SELECT 'Payment', status, COUNT(*) FROM payments GROUP BY status
ORDER BY record, status;
