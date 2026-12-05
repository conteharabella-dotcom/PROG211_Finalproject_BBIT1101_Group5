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

  


