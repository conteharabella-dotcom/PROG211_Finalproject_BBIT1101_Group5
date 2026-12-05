DROP TABLE IF EXISTS audit_log                  CASCADE;
DROP TABLE IF EXISTS role_permissions           CASCADE;
DROP TABLE IF EXISTS permit_renewals            CASCADE;
DROP TABLE IF EXISTS application_status_history CASCADE;
DROP TABLE IF EXISTS permits                    CASCADE;
DROP TABLE IF EXISTS payments                   CASCADE;
DROP TABLE IF EXISTS applications               CASCADE;
DROP TABLE IF EXISTS officers                   CASCADE;
DROP TABLE IF EXISTS business_applicants        CASCADE;
DROP TABLE IF EXISTS individual_applicants      CASCADE;
DROP TABLE IF EXISTS applicants                 CASCADE;
DROP TABLE IF EXISTS permit_types               CASCADE;
DROP TABLE IF EXISTS issuing_offices            CASCADE;
DROP TABLE IF EXISTS districts                  CASCADE;
DROP TABLE IF EXISTS regions                    CASCADE;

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

