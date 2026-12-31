-- =============================================================================================
-- Manuals only: demo data for the user-manual screenshots (GitHub Actions, a throw-away database).
-- Runs after scripts/security/seed.ts. Every name here is invented; nothing touches the live server.
-- =============================================================================================

-- ---- Masters ---------------------------------------------------------------------------------
INSERT IGNORE INTO organization_units (name, code, type, institute, status) VALUES
  ('IT, RS/GIS & AV Cell', 'ITC2', 'Department', 'WII', 'ACTIVE'),
  ('Department of Animal Ecology', 'DAE', 'Department', 'WII', 'ACTIVE'),
  ('Administration Section', 'ADM', 'Department', 'WII', 'ACTIVE'),
  ('Accounts Section', 'ACC', 'Department', 'WII', 'ACTIVE');
INSERT IGNORE INTO designations (name, code, status, employee_type_code) VALUES
  ('Scientist-E', 'SCE', 'ACTIVE', 'permanent'),
  ('Scientist-D', 'SCD', 'ACTIVE', 'permanent'),
  ('Technical Officer', 'TO', 'ACTIVE', 'permanent'),
  ('Section Officer', 'SO', 'ACTIVE', 'permanent'),
  ('Assistant', 'AST', 'ACTIVE', 'permanent'),
  ('Project Associate-I', 'PA1', 'ACTIVE', 'project'),
  ('Project Fellow', 'PF', 'ACTIVE', 'project');
UPDATE shifts SET name = 'General Shift', code = 'GEN' WHERE code = 'CIGEN';

-- ---- People (the seeded test accounts get invented names, departments and designations) -------
UPDATE users SET name = CASE biometric_id
  WHEN '1001' THEN 'Rajesh Verma'    WHEN '1002' THEN 'Sunita Rawat'   WHEN '1003' THEN 'Arvind Negi'
  WHEN '1004' THEN 'Amit Sharma'     WHEN '1005' THEN 'Kiran Thapa'    WHEN '1006' THEN 'Vikram Singh'
  WHEN '1007' THEN 'Neha Pant'   WHEN '1008' THEN 'Meena Joshi'    WHEN '1011' THEN 'Pooja Bisht'
  WHEN '2001' THEN 'Rohit Bhatt'     WHEN '2002' THEN 'Ananya Rao'     WHEN '2003' THEN 'Karan Mehta'
  ELSE name END
WHERE biometric_id IN ('1001','1002','1003','1004','1005','1006','1007','1008','1011','2001','2002','2003');
UPDATE employee_profiles SET org_unit_name = CASE biometric_id
    WHEN '1001' THEN 'Administration Section' WHEN '1002' THEN 'IT, RS/GIS & AV Cell' WHEN '1003' THEN 'IT, RS/GIS & AV Cell'
    WHEN '1004' THEN 'IT, RS/GIS & AV Cell'   WHEN '1005' THEN 'Administration Section' WHEN '1006' THEN 'Department of Animal Ecology'
    WHEN '1007' THEN 'Department of Animal Ecology' WHEN '1008' THEN 'Accounts Section' WHEN '1011' THEN 'Administration Section'
    ELSE org_unit_name END,
  designation_name = CASE biometric_id
    WHEN '1001' THEN 'Section Officer' WHEN '1002' THEN 'Technical Officer' WHEN '1003' THEN 'Scientist-E'
    WHEN '1004' THEN 'Assistant' WHEN '1005' THEN 'Assistant' WHEN '1006' THEN 'Scientist-D'
    WHEN '1007' THEN 'Scientist-E' WHEN '1008' THEN 'Section Officer' WHEN '1011' THEN 'Assistant'
    ELSE designation_name END,
  gender = CASE WHEN biometric_id IN ('1002','1007','1008','1011') THEN 'Female' ELSE gender END,
  suffix = CASE WHEN biometric_id IN ('1003','1006','1007') THEN 'Dr.' WHEN biometric_id IN ('1002','1008','1011') THEN 'Ms.' ELSE suffix END,
  shift_id = (SELECT id FROM shifts WHERE code = 'GEN' LIMIT 1)
WHERE biometric_id IN ('1001','1002','1003','1004','1005','1006','1007','1008','1011');
INSERT IGNORE INTO salutations (code, name, sort_order) VALUES ('Dr.', 'Dr.', 20), ('Ms.', 'Ms.', 30);
INSERT IGNORE INTO genders (code, name, sort_order) VALUES ('Female', 'Female', 20);

-- More roles: Employee Manager (HRMS and PMS), PMS roles. Grants by the catalog's own names.
INSERT INTO user_module_roles (biometric_id, module_id, role_id, status, last_updated_by)
SELECT x.bio, r.module_id, r.name, 'active', '1001'
  FROM (SELECT '1005' AS bio, 'hrms' AS m, 'employee_manager' AS a
        UNION ALL SELECT '1005', 'pms', 'employee_manager'
        UNION ALL SELECT '1006', 'pms', 'project_pi'
        UNION ALL SELECT '1006', 'pms', 'reporting_manager'
        UNION ALL SELECT '1008', 'pms', 'audit'
        UNION ALL SELECT '1011', 'pms', 'leave_balance_manager') x
  JOIN role_catalog r ON r.module_id = x.m AND r.access_role = x.a AND r.is_active = 1
 WHERE NOT EXISTS (SELECT 1 FROM user_module_roles g WHERE g.biometric_id = x.bio AND g.module_id = r.module_id AND g.role_id = r.name);

-- A PMS employee (Project Staff) who can sign in: same password as the seeded accounts.
INSERT IGNORE INTO users (biometric_id, name, email, password_hash, status, valid_upto, must_change_password)
  SELECT '3101', 'Ritika Chauhan', 'ritika.demo@wii.gov.in', password_hash, 'active', '2027-12-31', 0 FROM users WHERE biometric_id = '1004';
INSERT IGNORE INTO users (biometric_id, name, email, password_hash, status, valid_upto, must_change_password)
  SELECT '3102', 'Sahil Rana', 'sahil.demo@wii.gov.in', password_hash, 'active', '2027-12-31', 0 FROM users WHERE biometric_id = '1004';
INSERT INTO user_module_roles (biometric_id, module_id, role_id, status, last_updated_by)
SELECT b.bio, r.module_id, r.name, 'active', '1001'
  FROM (SELECT '3101' AS bio UNION ALL SELECT '3102') b JOIN role_catalog r ON r.module_id = 'pms' AND r.access_role = 'general_staff' AND r.is_active = 1
 WHERE NOT EXISTS (SELECT 1 FROM user_module_roles g WHERE g.biometric_id = b.bio AND g.module_id = 'pms');

-- ---- Projects (PMS) ---------------------------------------------------------------------------
INSERT IGNORE INTO funding_agencies (name, code, status) VALUES ('National Tiger Conservation Authority', 'NTCA', 'active'),
  ('Ministry of Environment, Forest and Climate Change', 'MoEFCC', 'active');
INSERT IGNORE INTO projects (name, code, status, stage, category, pi_user_id, pi_name, sanctioned_amount, start_date, end_date, funding_agency_id, department, objectives)
SELECT 'Long-term Monitoring of Tigers and Prey in the Terai Landscape', 'WII-PRJ-0001', 'ACTIVE', 'ongoing', 'external', u.id, u.name, 18500000, '2025-04-01', '2028-03-31',
       (SELECT id FROM funding_agencies WHERE code = 'NTCA'), 'Department of Animal Ecology', 'Camera-trap based estimation of tiger and prey density.' FROM users u WHERE u.biometric_id = '1006';
INSERT IGNORE INTO projects (name, code, status, stage, category, pi_user_id, pi_name, sanctioned_amount, start_date, end_date, funding_agency_id, department)
SELECT 'Status of Wetland Birds of the Upper Ganga Basin', 'WII-PRJ-0002', 'ACTIVE', 'ongoing', 'grant_in_aid', u.id, u.name, 6200000, '2026-01-01', '2027-12-31',
       (SELECT id FROM funding_agencies WHERE code = 'MoEFCC'), 'Department of Animal Ecology' FROM users u WHERE u.biometric_id = '1006';
INSERT IGNORE INTO projects (name, code, status, stage, category, pi_name, start_date, end_date)
VALUES ('Human-Elephant Conflict Mitigation Plan for the Shivalik Elephant Reserve', 'WII-PRJ-0003', 'ACTIVE', 'proposed', 'consultancy', 'Vikram Singh', NULL, NULL);
UPDATE projects SET pi_user_id = (SELECT id FROM users WHERE biometric_id = '1006'), pi_name = 'Vikram Singh' WHERE code = 'WII-PRJ-0003';
INSERT IGNORE INTO projects (name, code, status, stage, category, pi_user_id, pi_name, sanctioned_amount, start_date, end_date, funding_agency_id, department)
SELECT 'Snow Leopard Population Assessment in the Western Himalaya', 'WII-PRJ-0004', 'ACTIVE', 'extended', 'external', u.id, u.name, 9400000, '2023-07-01', '2027-06-30',
       (SELECT id FROM funding_agencies WHERE code = 'MoEFCC'), 'Department of Endangered Species Management' FROM users u WHERE u.biometric_id = '1006';
INSERT IGNORE INTO employee_types (code, name, sort_order, form_layout) VALUES ('project', 'Project Staff', 30, 'researcher');
UPDATE employee_types SET module = 'PMS' WHERE code IN ('project', 'contractual', 'msc');
INSERT IGNORE INTO employee_profiles (biometric_id, suffix, project_name, designation_name, employment_type, joining_date, phone, institute, gender, reporting_manager_id, shift_id)
SELECT b.bio, b.suf, 'Long-term Monitoring of Tigers and Prey in the Terai Landscape', b.des, 'project', '2025-06-02', b.ph, 'WII', b.g,
       (SELECT id FROM users WHERE biometric_id = '1006'), (SELECT id FROM shifts WHERE code = 'GEN' LIMIT 1)
  FROM (SELECT '3101' AS bio, 'Ms.' AS suf, 'Project Associate-I' AS des, '9800031010' AS ph, 'Female' AS g
        UNION ALL SELECT '3102', 'Mr.', 'Project Fellow', '9800031020', 'Male') b;

-- ---- Leave: a group with the common leaves, balances for the year ----------------------------
INSERT IGNORE INTO leave_groups (code, name, leave_year, status) VALUES ('PERM', 'Permanent', 'CY', 'active'), ('CL30', 'Project Staff CL30', 'CY', 'active');
INSERT IGNORE INTO leave_group_types (group_id, leave_type_id)
SELECT g.id, t.id FROM leave_groups g JOIN leave_types t ON t.code IN ('CL', 'EL', 'HPL', 'RH', 'SCL', 'C-OFF') WHERE g.code = 'PERM';
INSERT IGNORE INTO leave_group_types (group_id, leave_type_id)
SELECT g.id, t.id FROM leave_groups g JOIN leave_types t ON t.code IN ('CL30', 'UL') WHERE g.code = 'CL30';
UPDATE employee_profiles SET leave_group = 'PERM' WHERE biometric_id IN ('1001','1002','1003','1004','1005','1006','1007','1008','1011');
UPDATE employee_profiles SET leave_group = 'CL30' WHERE biometric_id IN ('3101','3102');
INSERT IGNORE INTO leave_balances (user_id, leave_type_id, cycle_year, cycle_type, total, as_of)
SELECT u.id, t.id, y.yr, 'CY', CASE t.code WHEN 'CL' THEN 8 WHEN 'EL' THEN 30 WHEN 'HPL' THEN 20 WHEN 'RH' THEN 2 WHEN 'CL30' THEN 30 ELSE 0 END, CONCAT(y.yr, '-01-01')
  FROM users u JOIN employee_profiles p ON p.biometric_id = u.biometric_id
  JOIN leave_groups g ON g.code = p.leave_group JOIN leave_group_types gt ON gt.group_id = g.id JOIN leave_types t ON t.id = gt.leave_type_id
  JOIN (SELECT YEAR(CURDATE()) AS yr UNION ALL SELECT YEAR(CURDATE()) + 1) y
 WHERE t.code IN ('CL', 'EL', 'HPL', 'RH', 'CL30');

-- ---- Holidays ---------------------------------------------------------------------------------
INSERT IGNORE INTO holidays (holiday_date, name, type, category, description) VALUES
  ('2026-12-25', 'Christmas Day', 'Gazetted', 'National', NULL),
  ('2027-01-26', 'Republic Day', 'Gazetted', 'National', NULL),
  ('2027-03-04', 'Holi', 'Gazetted', 'Festival', NULL),
  ('2027-03-22', 'World Water Day', 'Official Event', 'Observance', 'Office open'),
  ('2027-01-14', 'Makar Sankranti', 'Restricted', 'Festival', NULL),
  ('2027-02-16', 'Basant Panchami', 'Restricted', 'Festival', NULL);

-- ---- Punches: the last 30 days, working days; one missing evening punch (for Manual Attendance) ---
SET @missing := (SELECT MAX(dt) FROM (
  SELECT DATE_SUB(CURDATE(), INTERVAL 3 DAY) AS dt UNION ALL SELECT DATE_SUB(CURDATE(), INTERVAL 4 DAY) UNION ALL SELECT DATE_SUB(CURDATE(), INTERVAL 5 DAY)
  UNION ALL SELECT DATE_SUB(CURDATE(), INTERVAL 6 DAY) UNION ALL SELECT DATE_SUB(CURDATE(), INTERVAL 7 DAY)) w WHERE DAYOFWEEK(dt) NOT IN (1, 7));
DROP TEMPORARY TABLE IF EXISTS tmp_days;
CREATE TEMPORARY TABLE tmp_days (dt DATE PRIMARY KEY);
INSERT INTO tmp_days (dt)
  WITH RECURSIVE n AS (SELECT 1 AS k UNION ALL SELECT k + 1 FROM n WHERE k < 30)
  SELECT DATE_SUB(CURDATE(), INTERVAL k DAY) FROM n WHERE DAYOFWEEK(DATE_SUB(CURDATE(), INTERVAL k DAY)) NOT IN (1, 7);
DROP TEMPORARY TABLE IF EXISTS tmp_people;
CREATE TEMPORARY TABLE tmp_people (bio VARCHAR(20) PRIMARY KEY);
INSERT INTO tmp_people VALUES ('1001'), ('1002'), ('1003'), ('1004'), ('1005'), ('1006'), ('1007'), ('1011'), ('3101'), ('3102');
INSERT INTO Attendance (EmployeeCode, LogDateTime, LogDate, LogTime, Direction, DeviceName)
SELECT e.bio, TIMESTAMP(d.dt, CAST(CONCAT('09:2', MOD(CAST(e.bio AS UNSIGNED) + DAY(d.dt), 10), ':00') AS TIME)), d.dt,
       CAST(CONCAT('09:2', MOD(CAST(e.bio AS UNSIGNED) + DAY(d.dt), 10), ':00') AS TIME), 'IN', 'Main Gate'
  FROM tmp_people e CROSS JOIN tmp_days d;
INSERT INTO Attendance (EmployeeCode, LogDateTime, LogDate, LogTime, Direction, DeviceName)
SELECT e.bio, TIMESTAMP(d.dt, CAST(CONCAT('18:0', MOD(CAST(e.bio AS UNSIGNED) + DAY(d.dt) + 3, 10), ':00') AS TIME)), d.dt,
       CAST(CONCAT('18:0', MOD(CAST(e.bio AS UNSIGNED) + DAY(d.dt) + 3, 10), ':00') AS TIME), 'OUT', 'Main Gate'
  FROM tmp_people e CROSS JOIN tmp_days d
 WHERE NOT (e.bio IN ('1004', '3101') AND d.dt = @missing);

-- ---- Pending applications (for the approval screens) -----------------------------------------
UPDATE manual_attendance_requests SET user_id = (SELECT id FROM users WHERE biometric_id = '1004'), applied_by = (SELECT id FROM users WHERE biometric_id = '1004'),
       reason = 'Biometric machine was not working in the evening', att_date = DATE_SUB(CURDATE(), INTERVAL 12 DAY)
 WHERE user_id = (SELECT id FROM users WHERE biometric_id = '2001');
UPDATE outdoor_duty_requests SET user_id = (SELECT id FROM users WHERE biometric_id = '1004'), applied_by = (SELECT id FROM users WHERE biometric_id = '1004'),
       location = 'Rajaji National Park', purpose = 'Field survey with the camera-trap team',
       start_date = DATE_ADD(CURDATE(), INTERVAL 2 DAY), end_date = DATE_ADD(CURDATE(), INTERVAL 3 DAY), days_count = 2
 WHERE user_id = (SELECT id FROM users WHERE biometric_id = '2002');

-- ---- Organization name shown in the side bar ---------------------------------------------------
INSERT INTO organization_settings (id, org_name) VALUES ('default', 'Wildlife Institute of India')
  ON DUPLICATE KEY UPDATE org_name = 'Wildlife Institute of India';
