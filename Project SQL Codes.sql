CREATE DATABASE permit_system_db;

CREATE TABLE regions (
    region_id    SERIAL       PRIMARY KEY,
    region_name  VARCHAR(50)  NOT NULL UNIQUE
);


CREATE TABLE districts (
    district_id    SERIAL       PRIMARY KEY,
    district_name  VARCHAR(50)  NOT NULL UNIQUE,
    region_id      INT          NOT NULL
                   REFERENCES regions(region_id)
);


CREATE TABLE issuing_offices (
    office_id    SERIAL        PRIMARY KEY,
    office_name  VARCHAR(100)  NOT NULL UNIQUE,
    district_id  INT           NOT NULL
                 REFERENCES districts(district_id),
    address      VARCHAR(150)  NOT NULL,
    phone        VARCHAR(20)
);


CREATE TABLE permit_types (
    permit_type_id   SERIAL         PRIMARY KEY,
    type_code        VARCHAR(10)    NOT NULL UNIQUE,   
    type_name        VARCHAR(100)   NOT NULL,
    category         VARCHAR(20)    NOT NULL
                     CHECK (category IN ('BUSINESS', 'BUILDING', 'DRIVING')),
    base_fee         NUMERIC(10,2)  NOT NULL CHECK (base_fee >= 0),
    validity_months  INT            NOT NULL CHECK (validity_months > 0),
    description      TEXT
);


CREATE TABLE applicants (
    applicant_id    SERIAL        PRIMARY KEY,
    applicant_type  VARCHAR(10)   NOT NULL
                    CHECK (applicant_type IN ('INDIVIDUAL', 'BUSINESS')),
    email           VARCHAR(100)  UNIQUE,
    phone           VARCHAR(20)   NOT NULL,
    address         VARCHAR(150)  NOT NULL,
    district_id     INT           NOT NULL
                    REFERENCES districts(district_id),
    registered_at   TIMESTAMP     NOT NULL DEFAULT CURRENT_TIMESTAMP
);


CREATE TABLE individual_applicants (
    applicant_id   INT          PRIMARY KEY
                   REFERENCES applicants(applicant_id) ON DELETE CASCADE,
    nin            VARCHAR(20)  NOT NULL UNIQUE,   
    first_name     VARCHAR(50)  NOT NULL,
    last_name      VARCHAR(50)  NOT NULL,
    date_of_birth  DATE         NOT NULL CHECK (date_of_birth < CURRENT_DATE),
    gender         CHAR(1)      NOT NULL CHECK (gender IN ('M', 'F'))
);


CREATE TABLE business_applicants (
    applicant_id         INT           PRIMARY KEY
                         REFERENCES applicants(applicant_id) ON DELETE CASCADE,
    business_name        VARCHAR(120)  NOT NULL,
    registration_number  VARCHAR(30)   NOT NULL UNIQUE,  
    business_sector      VARCHAR(50)   NOT NULL,
    contact_person       VARCHAR(100)  NOT NULL
);


CREATE TABLE officers (
    officer_id    SERIAL        PRIMARY KEY,
    staff_number  VARCHAR(15)   NOT NULL UNIQUE,
    first_name    VARCHAR(50)   NOT NULL,
    last_name     VARCHAR(50)   NOT NULL,
    email         VARCHAR(100)  NOT NULL UNIQUE,
    phone         VARCHAR(20),
    role          VARCHAR(15)   NOT NULL
                  CHECK (role IN ('REVIEWER', 'SUPERVISOR', 'ADMIN')),
    office_id     INT           NOT NULL
                  REFERENCES issuing_offices(office_id),
    is_active     BOOLEAN       NOT NULL DEFAULT TRUE,
    password_hash        VARCHAR(200),
    must_change_password BOOLEAN    NOT NULL DEFAULT TRUE,  
    last_login           TIMESTAMP
);


CREATE TABLE role_permissions (
    role        VARCHAR(15)  NOT NULL
                CHECK (role IN ('REVIEWER', 'SUPERVISOR', 'ADMIN')),
    permission  VARCHAR(40)  NOT NULL,
    PRIMARY KEY (role, permission)          
);


CREATE TABLE applications (
    application_id      SERIAL        PRIMARY KEY,
    application_number  VARCHAR(20)   NOT NULL UNIQUE,     
    applicant_id        INT           NOT NULL
                        REFERENCES applicants(applicant_id),
    permit_type_id      INT           NOT NULL
                        REFERENCES permit_types(permit_type_id),
    office_id           INT           NOT NULL
                        REFERENCES issuing_offices(office_id),
    assigned_officer_id INT
                        REFERENCES officers(officer_id),   
    site_address        VARCHAR(150),   
    purpose             TEXT,
    status              VARCHAR(15)   NOT NULL DEFAULT 'SUBMITTED'
                        CHECK (status IN ('SUBMITTED', 'UNDER_REVIEW', 'APPROVED',
                                          'REJECTED', 'ISSUED', 'CANCELLED')),
    submitted_at        TIMESTAMP     NOT NULL DEFAULT CURRENT_TIMESTAMP,
    decided_at          TIMESTAMP,      -- when approved / rejected
    decision_notes      TEXT,
   
    CHECK (decided_at IS NULL OR decided_at >= submitted_at)
);


CREATE TABLE payments (
    payment_id       SERIAL         PRIMARY KEY,
    application_id   INT            NOT NULL
                     REFERENCES applications(application_id),
    amount           NUMERIC(10,2)  NOT NULL CHECK (amount > 0),
    payment_method   VARCHAR(15)    NOT NULL
                     CHECK (payment_method IN ('CASH', 'ORANGE_MONEY', 'AFRIMONEY',
                                               'BANK_TRANSFER')),
    transaction_ref  VARCHAR(30)    NOT NULL UNIQUE,
    status           VARCHAR(10)    NOT NULL DEFAULT 'PENDING'
                     CHECK (status IN ('PENDING', 'COMPLETED', 'FAILED', 'REFUNDED')),
    paid_at          TIMESTAMP      NOT NULL DEFAULT CURRENT_TIMESTAMP
);


CREATE TABLE permits (
    permit_id       SERIAL       PRIMARY KEY,
    permit_number   VARCHAR(20)  NOT NULL UNIQUE,          
    application_id  INT          NOT NULL UNIQUE
                    REFERENCES applications(application_id),
    issued_by       INT          NOT NULL
                    REFERENCES officers(officer_id),
    issue_date      DATE         NOT NULL DEFAULT CURRENT_DATE,
    expiry_date     DATE         NOT NULL,
    status          VARCHAR(10)  NOT NULL DEFAULT 'ACTIVE'
                    CHECK (status IN ('ACTIVE', 'EXPIRED', 'SUSPENDED', 'REVOKED')),
    CHECK (expiry_date > issue_date)
);


CREATE TABLE application_status_history (
    history_id      SERIAL       PRIMARY KEY,
    application_id  INT          NOT NULL
                    REFERENCES applications(application_id) ON DELETE CASCADE,
    old_status      VARCHAR(15),                 
    new_status      VARCHAR(15)  NOT NULL,
    changed_by      INT          REFERENCES officers(officer_id),
    changed_at      TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
    remarks         TEXT
);


CREATE TABLE permit_renewals (
    renewal_id       SERIAL     PRIMARY KEY,
    permit_id        INT        NOT NULL
                     REFERENCES permits(permit_id),
    payment_id       INT        NOT NULL UNIQUE
                     REFERENCES payments(payment_id),
    old_expiry_date  DATE       NOT NULL,
    new_expiry_date  DATE       NOT NULL,
    renewed_by       INT        NOT NULL
                     REFERENCES officers(officer_id),
    renewed_at       TIMESTAMP  NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CHECK (new_expiry_date > old_expiry_date)
);

CREATE TABLE audit_log (
    audit_id    SERIAL       PRIMARY KEY,
    officer_id  INT          REFERENCES officers(officer_id),  
    action      VARCHAR(30)  NOT NULL,       
    table_name  VARCHAR(40),
    record_id   INT,
    details     JSONB,
    logged_at   TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP
);

INSERT INTO regions (region_id, region_name) 
VALUES
(1, 'Western Area'),
(2, 'Northern Province'),
(3, 'North West Province'),
(4, 'Southern Province'),
(5, 'Eastern Province');


INSERT INTO districts (district_id, district_name, region_id) 
VALUES
( 1, 'Western Area Urban', 1),
( 2, 'Western Area Rural', 1),
( 3, 'Bombali',            2),
( 4, 'Falaba',             2),
( 5, 'Koinadugu',          2),
( 6, 'Tonkolili',          2),
( 7, 'Kambia',             3),
( 8, 'Karene',             3),
( 9, 'Port Loko',          3),
(10, 'Bo',                 4),
(11, 'Bonthe',             4),
(12, 'Moyamba',            4),
(13, 'Pujehun',            4),
(14, 'Kailahun',           5),
(15, 'Kenema',             5),
(16, 'Kono',               5);


INSERT INTO issuing_offices (office_id, office_name, district_id, address, phone) 
VALUES
(1, 'Freetown Central Licensing Office',  1, '15 Siaka Stevens Street, Freetown', '+232 22 223 410'),
(2, 'Waterloo Licensing Office',          2, 'Main Motor Road, Waterloo',         '+232 76 550 120'),
(3, 'Makeni Regional Licensing Office',   3, 'Azzolini Highway, Makeni',          '+232 77 610 233'),
(4, 'Port Loko Licensing Office',         9, 'Bai Bureh Road, Port Loko',         '+232 78 402 115'),
(5, 'Bo Regional Licensing Office',      10, 'Tikonko Road, Bo',                  '+232 76 830 447'),
(6, 'Kenema Regional Licensing Office',  15, 'Hangha Road, Kenema',               '+232 77 905 318'),
(7, 'Koidu Licensing Office',            16, 'Masingbi Road, Koidu',              '+232 79 214 606');


INSERT INTO permit_types (permit_type_id, type_code, type_name, category, base_fee, validity_months, description) 
VALUES
(1, 'BL-SM',  'Small Business Licence',              'BUSINESS',  500.00, 12, 'Shops, stalls, tailoring, phone repair and other small traders.'),
(2, 'BL-MD',  'Medium Business Licence',             'BUSINESS', 1500.00, 12, 'Businesses with 6 to 50 staff, e.g. pharmacies, auto spares, ICT firms.'),
(3, 'BL-LG',  'Large Enterprise Licence',            'BUSINESS', 5000.00, 12, 'Businesses with more than 50 staff, hotels, logistics and wholesale.'),
(4, 'BP-RES', 'Residential Building Permit',         'BUILDING', 2500.00, 24, 'New houses, extensions and boys'' quarters.'),
(5, 'BP-COM', 'Commercial Building Permit',          'BUILDING', 7500.00, 24, 'Shops, offices, warehouses and multi-storey commercial buildings.'),
(6, 'DL-LRN', 'Learner Driver Permit',               'DRIVING',   150.00,  6, 'Allows a learner to drive under supervision before the road test.'),
(7, 'DL-B',   'Class B Driving Licence (Car)',       'DRIVING',   400.00, 36, 'Private cars and light vehicles up to 3,500 kg.'),
(8, 'DL-C',   'Commercial Driving Licence (Truck/Bus)','DRIVING', 800.00, 24, 'Trucks, buses and poda-podas carrying goods or passengers.');


INSERT INTO applicants (applicant_id, applicant_type, email, phone, address, district_id, registered_at) 
VALUES
( 1, 'INDIVIDUAL', 'mohamed.kamara88@gmail.com', '+232 76 412 305', '12 Kissy Road, Freetown',              1, '2025-01-28 09:12'),
( 2, 'INDIVIDUAL', 'fatmata.sesay@yahoo.com',    '+232 77 284 910', '7 Wilkinson Road, Freetown',           1, '2025-02-14 10:40'),
( 3, 'INDIVIDUAL', 'abconteh@gmail.com',         '+232 78 190 552', '23 Lumley Street, Freetown',           1, '2025-03-03 14:05'),
( 4, 'INDIVIDUAL', NULL,                         '+232 76 905 117', 'Lumpa Village, Waterloo',              2, '2026-11-16 08:50'),
( 5, 'INDIVIDUAL', 'ibrahim.koroma@gmail.com',   '+232 79 330 448', '10 Teko Road, Makeni',                 3, '2025-06-25 11:30'),
( 6, 'INDIVIDUAL', 'aminata.turay@gmail.com',    '+232 77 615 023', '4 Rogbaneh Road, Makeni',              3, '2026-11-10 08:15'),
( 7, 'INDIVIDUAL', NULL,                         '+232 76 220 871', 'Lunsar Road, Port Loko',               9, '2026-07-14 09:00'),
( 8, 'INDIVIDUAL', 'mariama.kanu98@gmail.com',   '+232 88 431 296', '15 Bojon Street, Bo',                 10, '2026-02-04 09:05'),
( 9, 'INDIVIDUAL', 'sahr.fomba@yahoo.com',       '+232 76 774 502', '8 Kainkordu Road, Koidu',             16, '2026-04-07 10:00'),
(10, 'INDIVIDUAL', 'hawa.mansaray@gmail.com',    '+232 77 508 663', '21 Dama Road, Kenema',                15, '2026-04-20 15:45'),
(11, 'INDIVIDUAL', 'j.williams@sierratel.sl',    '+232 30 118 742', '3 Spur Road, Wilberforce, Freetown',   1, '2025-04-02 13:55'),
(12, 'INDIVIDUAL', 'kadiatu.bah01@gmail.com',    '+232 79 862 014', '45 Fourah Bay Road, Freetown',         1, '2026-11-02 09:00'),
(13, 'INDIVIDUAL', 'musakargbo@gmail.com',       '+232 76 093 381', 'Newton Junction, Waterloo',            2, '2025-09-15 12:50'),
(14, 'INDIVIDUAL', NULL,                         '+232 78 547 220', 'Yengema Road, Koidu',                 16, '2025-10-06 09:40'),
(15, 'INDIVIDUAL', 'ramatu.samura@gmail.com',    '+232 77 371 905', 'Magburaka Main Road, Magburaka',       6, '2026-11-05 12:20'),
(16, 'INDIVIDUAL', 'emma.johnson82@yahoo.com',   '+232 76 640 118', '6 Dambara Road, Bo',                  10, '2026-06-01 12:30'),
(17, 'INDIVIDUAL', 'adama.fofanah@gmail.com',    '+232 79 205 773', '18 Regent Road, Lumley, Freetown',     1, '2026-10-28 16:00'),
(18, 'INDIVIDUAL', NULL,                         '+232 77 918 436', 'Combema Road, Kenema',                15, '2026-11-19 10:10'),
(19, 'INDIVIDUAL', 'zainab.barrie05@gmail.com',  '+232 88 702 559', '2 Hill Station Road, Freetown',        1, '2026-07-06 09:45'),
(20, 'INDIVIDUAL', 'lansana.t@gmail.com',        '+232 76 351 840', 'Rokupr Road, Kambia',                  7, '2026-05-11 11:00'),
(21, 'BUSINESS', 'info@lumleyfreshfish.sl',      '+232 76 600 210', 'Lumley Beach Road, Freetown',          1, '2025-01-08 09:30'),
(22, 'BUSINESS', 'sunrisebakery.makeni@gmail.com','+232 77 442 019', '34 Mabanta Road, Makeni',              3, '2025-11-20 15:00'),
(23, 'BUSINESS', 'bounitypharmacy@gmail.com',    '+232 76 813 554', '11 Tikonko Road, Bo',                 10, '2025-03-11 10:30'),
(24, 'BUSINESS', 'sales@kenemavalleyhw.sl',      '+232 77 920 381', 'Blama Road, Kenema',                  15, '2025-05-06 11:45'),
(25, 'BUSINESS', 'hello@aberdeentechhub.sl',     '+232 79 001 446', 'Cape Road, Aberdeen, Freetown',        1, '2026-01-12 09:50'),
(26, 'BUSINESS', 'waterlooagro@gmail.com',       '+232 76 287 609', 'Benguema Road, Waterloo',              2, '2026-03-23 10:15'),
(27, 'BUSINESS', 'salonefashionhouse@gmail.com', '+232 88 615 730', 'Garrison Street, Freetown',            1, '2026-06-22 12:00'),
(28, 'BUSINESS', 'kissyautospares@yahoo.com',    '+232 78 334 102', '88 Kissy Road, Freetown',              1, '2025-12-01 09:00'),
(29, 'BUSINESS', 'bookings@tokehcoastal.sl',     '+232 76 990 245', 'Tokeh Beach, Western Area Rural',      2, '2026-02-16 13:40'),
(30, 'BUSINESS', 'ops@konostarlogistics.sl',     '+232 79 448 917', 'Masingbi Road, Koidu',                16, '2025-06-10 10:10');


INSERT INTO individual_applicants (applicant_id, nin, first_name, last_name, date_of_birth, gender) 
VALUES
( 1, 'SLN19880412001', 'Mohamed',    'Kamara',     '1988-04-12', 'M'),
( 2, 'SLN19950903002', 'Fatmata',    'Sesay',      '1995-09-03', 'F'),
( 3, 'SLN19790122003', 'Abu Bakarr', 'Conteh',     '1979-01-22', 'M'),
( 4, 'SLN20000615004', 'Isatu',      'Bangura',    '2000-06-15', 'F'),
( 5, 'SLN19851130005', 'Ibrahim',    'Koroma',     '1985-11-30', 'M'),
( 6, 'SLN19920218006', 'Aminata',    'Turay',      '1992-02-18', 'F'),
( 7, 'SLN19700707007', 'Alhaji',     'Jalloh',     '1970-07-07', 'M'),
( 8, 'SLN19981201008', 'Mariama',    'Kanu',       '1998-12-01', 'F'),
( 9, 'SLN19830325009', 'Sahr',       'Fomba',      '1983-03-25', 'M'),
(10, 'SLN19900819010', 'Hawa',       'Mansaray',   '1990-08-19', 'F'),
(11, 'SLN19750510011', 'Joseph',     'Williams',   '1975-05-10', 'M'),
(12, 'SLN20011027012', 'Kadiatu',    'Bah',        '2001-10-27', 'F'),
(13, 'SLN19870114013', 'Musa',       'Kargbo',     '1987-01-14', 'M'),
(14, 'SLN19930409014', 'Tamba',      'Lebbie',     '1993-04-09', 'M'),
(15, 'SLN19960721015', 'Ramatu',     'Samura',     '1996-07-21', 'F'),
(16, 'SLN19820916016', 'Emmanuel',   'Johnson',    '1982-09-16', 'M'),
(17, 'SLN19990304017', 'Adama',      'Fofanah',    '1999-03-04', 'F'),
(18, 'SLN19781212018', 'Osman',      'Kallon',     '1978-12-12', 'M'),
(19, 'SLN20050530019', 'Zainab',     'Barrie',     '2005-05-30', 'F'),
(20, 'SLN19891002020', 'Lansana',    'Tarawalie',  '1989-10-02', 'M');


INSERT INTO business_applicants (applicant_id, business_name, registration_number, business_sector, contact_person) 
VALUES
(21, 'Lumley Beach Fresh Fish Ltd',               'BRN-2019-01452', 'Fisheries',              'Patrick Macauley'),
(22, 'Makeni Sunrise Bakery',                     'BRN-2022-03318', 'Food Processing',        'Yeabu Kamara'),
(23, 'Bo Unity Pharmacy',                         'BRN-2020-02210', 'Health & Pharmacy',      'Samuel Kpaka'),
(24, 'Kenema Valley Hardware & Building Supplies','BRN-2018-00987', 'Construction Supplies',  'Mohamed Swaray'),
(25, 'Aberdeen Tech Hub Enterprises',             'BRN-2023-04102', 'ICT Services',           'Christopher Nicol'),
(26, 'Waterloo Agro Processing Co.',              'BRN-2021-02875', 'Agriculture',            'Salamatu Jalloh'),
(27, 'Salone Fashion House',                      'BRN-2024-05011', 'Retail & Fashion',       'Marie Thomas'),
(28, 'Kissy Road Auto Spares',                    'BRN-2017-00654', 'Automotive',             'Abdulai Dumbuya'),
(29, 'Tokeh Coastal Lodge Ltd',                   'BRN-2020-01893', 'Hospitality',            'Zainab Koroma'),
(30, 'Kono Star Logistics',                       'BRN-2022-03790', 'Transport & Logistics',  'Komba Sam');


INSERT INTO officers (officer_id, staff_number, first_name, last_name, email, phone, role, office_id, is_active, password_hash, must_change_password) 
VALUES
( 1, 'OFF-001', 'Abdulai',    'Kamara',   'abdulai.kamara@dplms.sl',    '+232 76 101 001', 'SUPERVISOR', 1, TRUE,
     'pbkdf2_sha256$120000$07425d8de28a9262a7299a6687d9d410$75d5bb8d0dd7a8f40f3d019090b21b34408db774445c86259c2c4a4339482b09', FALSE),
( 2, 'OFF-002', 'Christiana', 'Cole',     'christiana.cole@dplms.sl',   '+232 76 101 002', 'REVIEWER',   1, TRUE,
     'pbkdf2_sha256$120000$c33ab6da27b1d6078ac365cdbe47202b$27d4c80eeccbb528bff72770bab1d352e50e0d3272b6b0c6054a1e49555d86f1', FALSE),
( 3, 'OFF-003', 'Ibrahim',    'Jalloh',   'ibrahim.jalloh@dplms.sl',    '+232 76 101 003', 'REVIEWER',   1, TRUE,
     'pbkdf2_sha256$120000$6766cb146c8b23563f387328015c86f8$6c4baa791067f99bba3eb23e24b7b3b8f7f46f994b7be50be77e34a1f3825cc1', FALSE),
( 4, 'OFF-004', 'Fatmata',    'Kargbo',   'fatmata.kargbo@dplms.sl',    '+232 77 101 004', 'REVIEWER',   2, TRUE,
     'pbkdf2_sha256$120000$e1fca95848982b9228709b2d5958b095$119a0cbca74a44a8495a0f219ba5b57cc507a0acb13f8b788256341160889cbb', FALSE),
( 5, 'OFF-005', 'Sorie',      'Bangura',  'sorie.bangura@dplms.sl',     '+232 77 101 005', 'SUPERVISOR', 3, TRUE,
     'pbkdf2_sha256$120000$054b7dff9e64112b3a3b49157388af21$b6ae81fc27511249dc8284543d1694291b4d0aa5322968ed89bfc9ffba7bf797', FALSE),
( 6, 'OFF-006', 'Hawa',       'Conteh',   'hawa.conteh@dplms.sl',       '+232 78 101 006', 'REVIEWER',   4, TRUE,
     'pbkdf2_sha256$120000$f205ad6161e2374cb839788adb987087$67cef8b59460d9deb4fa8f4a622413711d596bc45a9c759b4a7c5ad5f0634ba0', FALSE),
( 7, 'OFF-007', 'Mariama',    'Lahai',    'mariama.lahai@dplms.sl',     '+232 76 101 007', 'REVIEWER',   5, TRUE,
     'pbkdf2_sha256$120000$bac25d8e3497c1f52d9ca764fd610bb1$9ce7715370a112070559abbc681b3e7750672c5e4ca9e5066f468112102f710a', FALSE),
( 8, 'OFF-008', 'Finda',      'Komba',    'finda.komba@dplms.sl',       '+232 79 101 008', 'REVIEWER',   7, TRUE,
     'pbkdf2_sha256$120000$913314d9c931bf9b76bac591b6e95e01$bf6b37c3d4a0a77aa6373a6b243839466a97536512fbddb55c043a8f2a1596ad', FALSE),
( 9, 'OFF-009', 'Musa',       'Vandi',    'musa.vandi@dplms.sl',        '+232 77 101 009', 'REVIEWER',   6, TRUE,
     'pbkdf2_sha256$120000$f86ccace8c31617c519926dd5efa9700$a055d7d11a12ce61706def60d5d977ba8cdafb1c837daa18eccf83dd9ba14427', FALSE),
(10, 'OFF-010', 'Elizabeth',  'Pratt',    'elizabeth.pratt@dplms.sl',   '+232 76 101 010', 'ADMIN',      1, TRUE,
     'pbkdf2_sha256$120000$e9e4edb03f76dc8c9f58f70b4aa49598$8eaf06ec885480479e0a5cdf6cf8a99da4ebbec6f83edabe65a1212ce9f19f2d', FALSE),
(11, 'OFF-011', 'Joseph',     'Macauley', 'joseph.macauley@dplms.sl',   '+232 76 101 011', 'REVIEWER',   1, FALSE,
     'pbkdf2_sha256$120000$bfef7f1274e4ac02520abab4736e489d$7f8743aa9573804b324e79af681c7a8773603799c13830e946404f286fd224df', FALSE);


INSERT INTO role_permissions (role, permission)
SELECT r.role, p.permission
FROM (VALUES ('REVIEWER'), ('SUPERVISOR'), ('ADMIN')) AS r(role)
CROSS JOIN (VALUES ('REGISTER_APPLICANT'), ('EDIT_APPLICANT'), ('SUBMIT_APPLICATION'),
                   ('REVIEW_APPLICATION'), ('RECORD_PAYMENT'), ('VERIFY_PERMIT'),
                   ('PRINT_CERTIFICATE')) AS p(permission);

INSERT INTO role_permissions (role, permission)
SELECT r.role, p.permission
FROM (VALUES ('SUPERVISOR'), ('ADMIN')) AS r(role)
CROSS JOIN (VALUES ('ASSIGN_ANY_OFFICER'), ('DECIDE_APPLICATION'), ('CANCEL_APPLICATION'),
                   ('CONFIRM_PAYMENT'), ('ISSUE_PERMIT'), ('RENEW_PERMIT'),
                   ('SUSPEND_PERMIT'), ('VIEW_REPORTS')) AS p(permission);

INSERT INTO role_permissions (role, permission) 
VALUES
('ADMIN', 'REVOKE_PERMIT'),
('ADMIN', 'DELETE_RECORDS'),
('ADMIN', 'MANAGE_OFFICERS'),
('ADMIN', 'MANAGE_FEES'),
('ADMIN', 'VIEW_AUDIT_LOG'),
('ADMIN', 'VIEW_ALL_OFFICES'),
('ADMIN', 'RUN_MAINTENANCE');


INSERT INTO applications (application_id, application_number, applicant_id, permit_type_id, office_id,
                          assigned_officer_id, site_address, purpose, status,
                          submitted_at, decided_at, decision_notes) 
VALUES
( 1, 'APP-2025-0001', 21, 2, 1,  2, 'Lumley Beach Road, Freetown',  'Fish wholesale and cold room',          'ISSUED',   '2025-01-08 09:30', '2025-01-15 14:00', 'Premises inspected and approved.'),
( 2, 'APP-2025-0002',  1, 7, 1,  3, NULL,                           'Private car licence',                   'ISSUED',   '2025-02-03 09:20', '2025-02-10 11:00', 'Passed road test.'),
( 3, 'APP-2025-0003', 23, 1, 5,  7, '11 Tikonko Road, Bo',          'Community pharmacy',                    'ISSUED',   '2025-03-11 10:30', '2025-03-20 10:15', 'Pharmacy Board certificate seen.'),
( 4, 'APP-2025-0004', 11, 4, 1,  2, '3 Spur Road, Wilberforce',     'Two-storey family house',               'ISSUED',   '2025-04-02 13:55', '2025-04-25 12:30', 'Architectural drawings approved.'),
( 5, 'APP-2025-0005', 24, 5, 6,  9, 'Blama Road, Kenema',           'Warehouse extension',                   'ISSUED',   '2025-05-06 11:45', '2025-06-02 15:00', 'Structural engineer report accepted.'),
( 6, 'APP-2025-0006', 30, 3, 7,  8, 'Masingbi Road, Koidu',         'Haulage and logistics depot',           'ISSUED',   '2025-06-10 10:10', '2025-06-18 09:40', 'Fleet documents verified.'),
( 7, 'APP-2025-0007',  5, 8, 3,  5, NULL,                           'Poda-poda driver licence',              'ISSUED',   '2025-07-01 08:40', '2025-07-08 13:20', 'Passed commercial road test.'),
( 8, 'APP-2025-0008', 13, 6, 2,  4, NULL,                           'Learner permit',                        'ISSUED',   '2025-09-15 12:50', '2025-09-17 10:00', 'Eye test passed.'),
( 9, 'APP-2025-0009', 14, 6, 7,  8, NULL,                           'Learner permit',                        'REJECTED', '2025-10-06 09:40', '2025-10-07 11:30', 'Incomplete documents: no medical certificate.'),
(10, 'APP-2025-0010', 22, 1, 3,  5, '34 Mabanta Road, Makeni',      'Bakery and retail outlet',              'ISSUED',   '2025-11-20 15:00', '2025-11-28 10:45', 'Health and hygiene inspection passed.'),
(11, 'APP-2025-0011', 28, 2, 1,  3, '88 Kissy Road, Freetown',      'Vehicle spare parts shop',              'ISSUED',   '2025-12-01 09:00', '2025-12-09 14:10', 'Approved.'),
(12, 'APP-2026-0001', 25, 2, 1,  2, 'Cape Road, Aberdeen, Freetown','ICT training and co-working space',     'ISSUED',   '2026-01-12 09:50', '2026-01-20 11:00', 'Approved.'),
(13, 'APP-2026-0002',  8, 1, 5,  7, '15 Bojon Street, Bo',          'Tailoring shop',                        'ISSUED',   '2026-02-04 09:05', '2026-02-11 12:00', 'Approved.'),
(14, 'APP-2026-0003', 29, 3, 2,  4, 'Tokeh Beach, Western Area Rural','Beach lodge with 40 rooms',           'ISSUED',   '2026-02-16 13:40', '2026-03-02 10:30', 'Tourism Board clearance seen.'),
(15, 'APP-2026-0004', 13, 7, 2,  4, NULL,                           'Upgrade from learner to Class B',       'ISSUED',   '2026-03-02 08:30', '2026-03-09 14:00', 'Passed road test.'),
(16, 'APP-2026-0005', 26, 4, 2,  4, 'Benguema Road, Waterloo',      'Staff housing block',                   'CANCELLED','2026-03-23 10:15', NULL,               'Withdrawn by applicant.'),
(17, 'APP-2026-0006',  9, 7, 7,  8, NULL,                           'Private car licence',                   'ISSUED',   '2026-04-07 10:00', '2026-04-14 11:20', 'Passed road test.'),
(18, 'APP-2026-0007', 10, 4, 6,  9, '21 Dama Road, Kenema',         'Three-bedroom bungalow',                'ISSUED',   '2026-04-20 15:45', '2026-05-18 09:30', 'Site visit completed.'),
(19, 'APP-2026-0008', 26, 2, 2,  4, 'Benguema Road, Waterloo',      'Cassava and palm oil processing',       'ISSUED',   '2026-05-05 08:50', '2026-05-13 15:00', 'Approved.'),
(20, 'APP-2026-0009', 20, 8, 4,  6, NULL,                           'Truck driver licence',                  'REJECTED', '2026-05-11 11:00', '2026-05-25 10:00', 'Applicant failed the commercial road test.'),
(21, 'APP-2026-0010', 16, 8, 5,  7, NULL,                           'Bus driver licence',                    'ISSUED',   '2026-06-01 12:30', '2026-06-08 13:45', 'Passed commercial road test.'),
(22, 'APP-2026-0011', 28, 5, 1,  1, '88 Kissy Road, Freetown',      'Add two floors above the shop',         'REJECTED', '2026-06-15 10:30', '2026-07-20 12:00', 'Site is within the road reserve; plans not approved.'),
(23, 'APP-2026-0012', 27, 1, 1,  3, 'Garrison Street, Freetown',    'Clothing boutique',                     'ISSUED',   '2026-06-22 12:00', '2026-06-29 10:30', 'Approved.'),
(24, 'APP-2026-0013', 19, 6, 1,  2, NULL,                           'Learner permit',                        'ISSUED',   '2026-07-06 09:45', '2026-07-08 09:15', 'Eye test passed.'),
(25, 'APP-2026-0014',  7, 4, 4,  6, 'Lunsar Road, Port Loko',       'Family compound',                       'ISSUED',   '2026-07-14 09:00', '2026-08-10 11:40', 'Site visit completed.'),
(26, 'APP-2026-0015',  2, 7, 1,  3, NULL,                           'Private car licence',                   'ISSUED',   '2026-08-03 14:20', '2026-08-10 10:00', 'Passed road test.'),
(27, 'APP-2026-0016', 20, 1, 4,  6, 'Rokupr Road, Kambia',          'Mini-mart',                             'ISSUED',   '2026-08-17 10:05', '2026-08-24 14:30', 'Approved.'),
(28, 'APP-2026-0017',  3, 5, 1,  1, '23 Lumley Street, Freetown',   'Three-storey shop and office block',    'APPROVED', '2026-09-14 11:20', '2026-11-12 15:00', 'Approved; awaiting permit printing.'),
(29, 'APP-2026-0018', 21, 5, 1,  2, 'Lumley Beach Road, Freetown',  'Cold storage facility',                 'APPROVED', '2026-10-05 09:45', '2026-11-16 10:30', 'Approved; awaiting permit printing.'),
(30, 'APP-2026-0019', 17, 4, 1,  2, '18 Regent Road, Lumley',       'Boys'' quarters extension',             'UNDER_REVIEW','2026-10-28 16:00', NULL,            NULL),
(31, 'APP-2026-0020', 12, 7, 1,  3, NULL,                           'Private car licence',                   'UNDER_REVIEW','2026-11-02 09:00', NULL,            NULL),
(32, 'APP-2026-0021', 15, 1, 3,  5, 'Magburaka Main Road, Magburaka','Phone accessories shop',               'UNDER_REVIEW','2026-11-05 12:20', NULL,            NULL),
(33, 'APP-2026-0022', 24, 3, 6,  9, 'Blama Road, Kenema',           'Upgrade to large enterprise',           'UNDER_REVIEW','2026-11-09 14:40', NULL,            NULL),
(34, 'APP-2026-0023',  6, 6, 3,  5, NULL,                           'Learner permit',                        'APPROVED', '2026-11-10 08:15', '2026-11-17 09:00', 'Eye test passed; awaiting permit printing.'),
(35, 'APP-2026-0024',  4, 6, 2, NULL, NULL,                         'Learner permit',                        'SUBMITTED','2026-11-16 08:50', NULL,               NULL),
(36, 'APP-2026-0025', 14, 1, 7, NULL, 'Yengema Road, Koidu',        'Mining tools and equipment shop',       'SUBMITTED','2026-11-18 16:50', NULL,               NULL),
(37, 'APP-2026-0026', 18, 7, 6, NULL, NULL,                         'Private car licence',                   'SUBMITTED','2026-11-19 10:10', NULL,               NULL),
(38, 'APP-2026-0027', 25, 5, 1, NULL, 'Cape Road, Aberdeen, Freetown','New tech hub office building',        'SUBMITTED','2026-11-19 13:00', NULL,               NULL);



INSERT INTO payments (payment_id, application_id, amount, payment_method, transaction_ref, status, paid_at) 
VALUES
( 1,  1, 1500.00, 'BANK_TRANSFER', 'BT-25010811',      'COMPLETED', '2025-01-08 10:15'),
( 2,  2,  400.00, 'ORANGE_MONEY',  'OM-250203-4471',   'COMPLETED', '2025-02-03 09:40'),
( 3,  3,  500.00, 'CASH',          'CSH-BO-25-0031',   'COMPLETED', '2025-03-11 11:05'),
( 4,  4, 2500.00, 'BANK_TRANSFER', 'BT-25040277',      'COMPLETED', '2025-04-02 14:20'),
( 5,  5, 7500.00, 'BANK_TRANSFER', 'BT-25050619',      'COMPLETED', '2025-05-06 12:00'),
( 6,  6, 5000.00, 'BANK_TRANSFER', 'BT-25061042',      'COMPLETED', '2025-06-10 10:30'),
( 7,  7,  800.00, 'AFRIMONEY',     'AM-250701-8812',   'COMPLETED', '2025-07-01 08:55'),
( 8,  8,  150.00, 'ORANGE_MONEY',  'OM-250915-1029',   'COMPLETED', '2025-09-15 13:10'),
( 9,  9,  150.00, 'CASH',          'CSH-KD-25-0144',   'COMPLETED', '2025-10-06 10:00'),
(10, 10,  500.00, 'ORANGE_MONEY',  'OM-251120-5530',   'COMPLETED', '2025-11-20 15:45'),
(11, 11, 1500.00, 'AFRIMONEY',     'AM-251201-3307',   'COMPLETED', '2025-12-01 09:20'),
(12,  1, 1500.00, 'BANK_TRANSFER', 'BT-26011005',      'COMPLETED', '2026-01-10 11:00'),  -- renewal of permit 1
(13, 12, 1500.00, 'BANK_TRANSFER', 'BT-26011233',      'COMPLETED', '2026-01-12 10:10'),
(14, 13,  500.00, 'CASH',          'CSH-BO-26-0012',   'COMPLETED', '2026-02-04 09:30'),
(15, 14, 5000.00, 'BANK_TRANSFER', 'BT-26021688',      'COMPLETED', '2026-02-16 14:00'),
(16, 15,  400.00, 'ORANGE_MONEY',  'OM-260302-7718',   'COMPLETED', '2026-03-02 08:45'),
(17, 17,  400.00, 'AFRIMONEY',     'AM-260407-2290',   'COMPLETED', '2026-04-07 10:25'),
(18, 18, 2500.00, 'ORANGE_MONEY',  'OM-260420-6604',   'COMPLETED', '2026-04-20 16:10'),
(19, 19, 1500.00, 'ORANGE_MONEY',  'OM-260505-0091',   'FAILED',    '2026-05-05 09:00'),  -- first try failed
(20, 19, 1500.00, 'ORANGE_MONEY',  'OM-260505-0107',   'COMPLETED', '2026-05-05 09:12'),  -- second try worked
(21, 20,  800.00, 'CASH',          'CSH-PL-26-0058',   'COMPLETED', '2026-05-11 11:30'),
(22, 21,  800.00, 'AFRIMONEY',     'AM-260601-4415',   'COMPLETED', '2026-06-01 13:00'),
(23, 22, 7500.00, 'BANK_TRANSFER', 'BT-26061541',      'REFUNDED',  '2026-06-15 10:45'),  -- application rejected
(24,  6, 5000.00, 'BANK_TRANSFER', 'BT-26061577',      'COMPLETED', '2026-06-15 15:20'),  -- renewal of permit 6
(25, 23,  500.00, 'ORANGE_MONEY',  'OM-260622-3350',   'COMPLETED', '2026-06-22 12:15'),
(26, 24,  150.00, 'ORANGE_MONEY',  'OM-260706-9021',   'COMPLETED', '2026-07-06 10:05'),
(27, 25, 2500.00, 'CASH',          'CSH-PL-26-0081',   'COMPLETED', '2026-07-14 09:50'),
(28, 26,  400.00, 'AFRIMONEY',     'AM-260803-5126',   'COMPLETED', '2026-08-03 14:35'),
(29, 27,  500.00, 'CASH',          'CSH-PL-26-0097',   'COMPLETED', '2026-08-17 10:20'),
(30, 28, 7500.00, 'BANK_TRANSFER', 'BT-26091402',      'COMPLETED', '2026-09-14 11:40'),
(31, 29, 7500.00, 'BANK_TRANSFER', 'BT-26100533',      'COMPLETED', '2026-10-05 10:00'),
(32, 30, 2500.00, 'ORANGE_MONEY',  'OM-261028-1184',   'COMPLETED', '2026-10-28 16:30'),
(33, 31,  400.00, 'ORANGE_MONEY',  'OM-261102-2077',   'COMPLETED', '2026-11-02 09:15'),
(34, 32,  500.00, 'AFRIMONEY',     'AM-261105-6630',   'COMPLETED', '2026-11-05 12:40'),
(35, 33, 5000.00, 'BANK_TRANSFER', 'BT-26110991',      'PENDING',   '2026-11-09 15:00'),
(36, 34,  150.00, 'ORANGE_MONEY',  'OM-261110-4402',   'COMPLETED', '2026-11-10 08:30'),
(37, 36,  500.00, 'AFRIMONEY',     'AM-261118-7765',   'FAILED',    '2026-11-18 17:05'),
(38, 38, 7500.00, 'BANK_TRANSFER', 'BT-26111948',      'PENDING',   '2026-11-19 13:25');


INSERT INTO permits (permit_id, permit_number, application_id, issued_by, issue_date, expiry_date, status) 
VALUES
( 1, 'BL-2025-00001',  1,  2, '2025-01-17', '2027-01-17', 'ACTIVE'),     
( 2, 'DL-2025-00001',  2,  3, '2025-02-12', '2028-02-12', 'ACTIVE'),
( 3, 'BL-2025-00002',  3,  7, '2025-03-21', '2026-03-21', 'EXPIRED'),    
( 4, 'BP-2025-00001',  4,  1, '2025-04-28', '2027-04-28', 'ACTIVE'),
( 5, 'BP-2025-00002',  5,  9, '2025-06-04', '2027-06-04', 'ACTIVE'),
( 6, 'BL-2025-00003',  6,  8, '2025-06-20', '2027-06-20', 'ACTIVE'),    
( 7, 'DL-2025-00002',  7,  5, '2025-07-09', '2027-07-09', 'ACTIVE'),
( 8, 'DL-2025-00003',  8,  4, '2025-09-18', '2026-03-18', 'EXPIRED'),    
( 9, 'BL-2025-00004', 10,  5, '2025-12-02', '2026-12-02', 'ACTIVE'),     
(10, 'BL-2025-00005', 11,  3, '2025-12-10', '2026-12-10', 'ACTIVE'),     
(11, 'BL-2026-00001', 12,  2, '2026-01-21', '2027-01-21', 'ACTIVE'),
(12, 'BL-2026-00002', 13,  7, '2026-02-12', '2027-02-12', 'ACTIVE'),
(13, 'BL-2026-00003', 14,  4, '2026-03-03', '2027-03-03', 'ACTIVE'),
(14, 'DL-2026-00001', 15,  4, '2026-03-10', '2029-03-10', 'ACTIVE'),
(15, 'DL-2026-00002', 17,  8, '2026-04-15', '2029-04-15', 'ACTIVE'),
(16, 'BP-2026-00001', 18,  9, '2026-05-19', '2028-05-19', 'ACTIVE'),
(17, 'BL-2026-00004', 19,  4, '2026-05-14', '2027-05-14', 'ACTIVE'),
(18, 'DL-2026-00003', 21,  7, '2026-06-09', '2028-06-09', 'ACTIVE'),
(19, 'BL-2026-00005', 23,  3, '2026-06-30', '2027-06-30', 'SUSPENDED'),  
(20, 'DL-2026-00004', 24,  2, '2026-07-09', '2027-01-09', 'ACTIVE'),
(21, 'BP-2026-00002', 25,  6, '2026-08-11', '2028-08-11', 'ACTIVE'),
(22, 'DL-2026-00005', 26,  3, '2026-08-11', '2029-08-11', 'ACTIVE'),
(23, 'BL-2026-00006', 27,  6, '2026-08-25', '2027-08-25', 'REVOKED');   


INSERT INTO permit_renewals (renewal_id, permit_id, payment_id, old_expiry_date, new_expiry_date, renewed_by, renewed_at) 
VALUES
(1, 1, 12, '2026-01-17', '2027-01-17', 2, '2026-01-10 11:30'),
(2, 6, 24, '2026-06-20', '2027-06-20', 8, '2026-06-15 15:45');


INSERT INTO application_status_history (application_id, old_status, new_status, changed_by, changed_at, remarks)
SELECT application_id, old_status, new_status, changed_by, changed_at, remarks
FROM (
    
    SELECT application_id, NULL AS old_status, 'SUBMITTED' AS new_status,
           NULL::INT AS changed_by, submitted_at AS changed_at,
           'Application received' AS remarks
    FROM applications
    UNION ALL
    
    SELECT application_id, 'SUBMITTED', 'UNDER_REVIEW',
           assigned_officer_id, submitted_at + INTERVAL '4 hours',
           'Assigned to officer for review'
    FROM applications
    WHERE assigned_officer_id IS NOT NULL
    UNION ALL
    
    SELECT application_id, 'UNDER_REVIEW',
           CASE WHEN status = 'REJECTED' THEN 'REJECTED' ELSE 'APPROVED' END,
           assigned_officer_id, decided_at, decision_notes
    FROM applications
    WHERE status IN ('APPROVED', 'ISSUED', 'REJECTED')
    UNION ALL
    
    SELECT a.application_id, 'APPROVED', 'ISSUED',
           p.issued_by, p.issue_date + INTERVAL '10 hours',
           'Permit ' || p.permit_number || ' issued'
    FROM applications a
    JOIN permits p ON p.application_id = a.application_id
    UNION ALL
    
    SELECT application_id, 'UNDER_REVIEW', 'CANCELLED',
           assigned_officer_id, submitted_at + INTERVAL '5 days',
           decision_notes
    FROM applications
    WHERE status = 'CANCELLED'
) AS steps
ORDER BY changed_at;


SELECT setval(pg_get_serial_sequence('regions',          'region_id'),      (SELECT MAX(region_id)      FROM regions));
SELECT setval(pg_get_serial_sequence('districts',        'district_id'),    (SELECT MAX(district_id)    FROM districts));
SELECT setval(pg_get_serial_sequence('issuing_offices',  'office_id'),      (SELECT MAX(office_id)      FROM issuing_offices));
SELECT setval(pg_get_serial_sequence('permit_types',     'permit_type_id'), (SELECT MAX(permit_type_id) FROM permit_types));
SELECT setval(pg_get_serial_sequence('applicants',       'applicant_id'),   (SELECT MAX(applicant_id)   FROM applicants));
SELECT setval(pg_get_serial_sequence('officers',         'officer_id'),     (SELECT MAX(officer_id)     FROM officers));
SELECT setval(pg_get_serial_sequence('applications',     'application_id'), (SELECT MAX(application_id) FROM applications));
SELECT setval(pg_get_serial_sequence('payments',         'payment_id'),     (SELECT MAX(payment_id)     FROM payments));
SELECT setval(pg_get_serial_sequence('permits',          'permit_id'),      (SELECT MAX(permit_id)      FROM permits));
SELECT setval(pg_get_serial_sequence('permit_renewals',  'renewal_id'),     (SELECT MAX(renewal_id)     FROM permit_renewals));

  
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


DO $$ BEGIN RAISE NOTICE '================================================================'; END $$;
DO $$ BEGIN RAISE NOTICE ' DEMO START  (all changes will be rolled back at the end)'; END $$;
DO $$ BEGIN RAISE NOTICE '================================================================'; END $$;

BEGIN;



DO $$ BEGIN RAISE NOTICE ; END $$;
SELECT type_code, type_name, category, base_fee AS fee_sle, validity_months
FROM permit_types
ORDER BY category, base_fee;

DO $$ BEGIN RAISE NOTICE ; END $$;
SELECT i.first_name, i.last_name, d.district_name, a.phone
FROM individual_applicants i
JOIN applicants a ON a.applicant_id = i.applicant_id
JOIN districts  d ON d.district_id  = a.district_id
JOIN regions    r ON r.region_id    = d.region_id
WHERE r.region_name = 'Western Area'
ORDER BY i.last_name;

DO $$ BEGIN RAISE NOTICE ; END $$;
SELECT status, COUNT(*) AS total
FROM applications
GROUP BY status
ORDER BY total DESC;

DO $$ BEGIN RAISE NOTICE ; END $$;
SELECT o.office_name, SUM(p.amount) AS total_collected_sle
FROM payments p
JOIN applications    a ON a.application_id = p.application_id
JOIN issuing_offices o ON o.office_id      = a.office_id
WHERE p.status = 'COMPLETED'
GROUP BY o.office_name
HAVING SUM(p.amount) > 10000
ORDER BY total_collected_sle DESC;

DO $$ BEGIN RAISE NOTICE ; END $$;
SELECT fn_applicant_name(ap.applicant_id) AS applicant, ap.applicant_type
FROM applicants ap
WHERE ap.applicant_id NOT IN (
    SELECT a.applicant_id
    FROM applications a
    JOIN permits p ON p.application_id = a.application_id
)
ORDER BY applicant;



DO $$ BEGIN RAISE NOTICE ; END $$;
SELECT application_number, applicant_name, permit_type, office_name, assigned_officer, status, is_paid
FROM vw_application_details
WHERE status IN ('SUBMITTED', 'UNDER_REVIEW')
ORDER BY application_number;

DO $$ BEGIN RAISE NOTICE ; END $$;
SELECT * FROM vw_permits_expiring_soon;

DO $$ BEGIN RAISE NOTICE ; END $$;
SELECT * FROM vw_revenue_summary;

DO $$ BEGIN RAISE NOTICE ; END $$;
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



DO $$ BEGIN RAISE NOTICE ; END $$;
SAVEPOINT before_mistake;

DELETE FROM permit_renewals;
DELETE FROM payments;
SELECT COUNT(*) AS payments_after_delete FROM payments;      -- 0

ROLLBACK TO SAVEPOINT before_mistake;
SELECT COUNT(*) AS payments_after_rollback FROM payments;    -- back again

DO $$ BEGIN RAISE NOTICE; END $$;
SELECT COUNT(*) AS payments_before FROM payments;
DO $$ BEGIN
    CALL sp_renew_permit(1, 1, 'BANK_TRANSFER', 'BT-25010811');
EXCEPTION WHEN OTHERS THEN
    RAISE NOTICE 'Renewal failed and was fully undone: %', SQLERRM;
END $$;
SELECT COUNT(*) AS payments_after FROM payments;
SELECT permit_number, expiry_date FROM permits WHERE permit_id = 1;   -- unchanged



DO $$ BEGIN RAISE NOTIC; END $$;
SET LOCAL enable_seqscan = off;   
EXPLAIN SELECT * FROM individual_applicants WHERE nin = 'SLN19880412001';

DO $$ BEGIN RAISE NOTICE; END $$;
EXPLAIN SELECT permit_number FROM permits
WHERE status = 'ACTIVE' AND expiry_date < CURRENT_DATE + 30;


ROLLBACK;  

DO $$ BEGIN RAISE NOTICE '================================================================'; END $$;
DO $$ BEGIN RAISE NOTICE ' DEMO END - all changes rolled back, database is unchanged'; END $$;
DO $$ BEGIN RAISE NOTICE '================================================================'; END $$;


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


SELECT relname AS table_name, n_live_tup AS approx_rows
FROM pg_stat_user_tables
ORDER BY relname;


SELECT conname AS constraint_name,
       CASE contype WHEN 'p' THEN 'PRIMARY KEY' WHEN 'f' THEN 'FOREIGN KEY'
                    WHEN 'u' THEN 'UNIQUE'      WHEN 'c' THEN 'CHECK' END AS type,
       pg_get_constraintdef(oid) AS definition
FROM pg_constraint
WHERE conrelid = 'applications'::regclass
ORDER BY type;


SELECT i.first_name || ' ' || i.last_name AS applicant, d.district_name, r.region_name
FROM individual_applicants i
JOIN applicants a ON a.applicant_id = i.applicant_id
JOIN districts  d ON d.district_id  = a.district_id
JOIN regions    r ON r.region_id    = d.region_id
ORDER BY r.region_name, applicant;


SELECT o.office_name, COUNT(*) AS payments, SUM(p.amount) AS total_sle
FROM payments p
JOIN applications    a ON a.application_id = p.application_id
JOIN issuing_offices o ON o.office_id      = a.office_id
WHERE p.status = 'COMPLETED'
GROUP BY o.office_name
HAVING SUM(p.amount) > 10000
ORDER BY total_sle DESC;


SELECT fn_applicant_name(applicant_id) AS applicant, applicant_type
FROM applicants
WHERE applicant_id NOT IN (SELECT a.applicant_id
                           FROM applications a JOIN permits p USING (application_id))
ORDER BY applicant;


CALL sp_register_individual('SLN19880412001', 'Copy', 'Person', '1990-01-01', 'M',
     '+232 76 999 999', NULL, 'Freetown', 1, NULL);


SELECT fn_applicant_name(22)                     AS business_name,
       fn_calculate_expiry(7, CURRENT_DATE)      AS class_b_expires,
       fn_is_paid(33)                            AS app_33_is_paid,
       fn_next_application_number()              AS next_application_no;


BEGIN;
CALL sp_register_individual('SLN20040505123', 'Mabinty', 'Conteh', '2004-05-05', 'F',
     '+232 77 123 456', NULL, '9 Circular Road, Freetown', 1, NULL);
INSERT INTO applications (applicant_id, permit_type_id, office_id, purpose)
SELECT applicant_id, 7, 1, 'Private car' FROM individual_applicants WHERE nin = 'SLN20040505123';
UPDATE applications SET assigned_officer_id = 3, status = 'UNDER_REVIEW'
WHERE applicant_id = (SELECT applicant_id FROM individual_applicants WHERE nin = 'SLN20040505123');
INSERT INTO payments (application_id, amount, payment_method, transaction_ref, status)
SELECT application_id, 400, 'ORANGE_MONEY', 'OM-LIVE-DEMO-1', 'COMPLETED' FROM applications
WHERE applicant_id = (SELECT applicant_id FROM individual_applicants WHERE nin = 'SLN20040505123');
UPDATE applications SET status = 'APPROVED', decision_notes = 'Passed road test.'
WHERE applicant_id = (SELECT applicant_id FROM individual_applicants WHERE nin = 'SLN20040505123');
DO $$
DECLARE
    v_app_id INT;
    v_number VARCHAR;
BEGIN
    SELECT application_id INTO v_app_id FROM applications
    WHERE applicant_id = (SELECT applicant_id FROM individual_applicants WHERE nin = 'SLN20040505123');
    CALL sp_issue_permit(v_app_id, 1, v_number);     
    RAISE NOTICE 'Permit issued: %', v_number;
END $$;

SELECT permit_number, holder, issue_date, expiry_date, status
FROM vw_permit_register WHERE holder = 'Mabinty Conteh';
-- the history: every row was written by trigger trg_log_status_change
SELECT old_status, new_status, remarks FROM application_status_history
WHERE application_id = (SELECT application_id FROM applications WHERE applicant_id =
      (SELECT applicant_id FROM individual_applicants WHERE nin = 'SLN20040505123'))
ORDER BY history_id;
ROLLBACK;


INSERT INTO applications (applicant_id, permit_type_id, office_id) VALUES (22, 7, 3);


UPDATE applications SET status = 'SUBMITTED' WHERE application_id = 2;


CALL sp_issue_permit(33, 10, NULL);


UPDATE permits SET status = 'ACTIVE' WHERE permit_id = 23;



SELECT * FROM vw_application_details WHERE status IN ('SUBMITTED', 'UNDER_REVIEW');
SELECT * FROM vw_permits_expiring_soon;
SELECT * FROM vw_revenue_summary;
SELECT * FROM vw_officer_workload;


SELECT tablename, indexname, indexdef
FROM pg_indexes WHERE schemaname = 'public' AND indexname LIKE 'idx_%'
ORDER BY tablename;

EXPLAIN SELECT * FROM individual_applicants WHERE nin = 'SLN19880412001';


BEGIN;
SELECT COUNT(*) AS payments_before FROM payments;
DELETE FROM permit_renewals;
DELETE FROM payments;                       
SELECT COUNT(*) AS payments_after_mistake FROM payments;
ROLLBACK;                                   
SELECT COUNT(*) AS payments_after_rollback FROM payments;



SELECT permit_number, expiry_date FROM permits WHERE permit_id = 1;
CALL sp_renew_permit(1, 1, 'BANK_TRANSFER', 'BT-25010811');      
SELECT permit_number, expiry_date FROM permits WHERE permit_id = 1;   


SELECT * FROM vw_recent_activity ORDER BY happened_at DESC LIMIT 10;



