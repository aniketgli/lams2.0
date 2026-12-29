-- =============================================================================================
-- PMS projects: link the PIs that are still only a name to their employee (so B.I. shows next to every PI)
-- =============================================================================================
-- scripts/sql/data/pms_projects_initial.sql linked a PI only when exactly ONE active employee matched the name in
-- the list. Projects whose PI is still only a name (pi_user_id empty) are matched again here, with the same rules
-- (same name; same words in order; known short forms like "K. Ramesh"), against the employees in the portal
-- now (PIs added since the first run are found too). A match sets pi_user_id and keeps the EMPLOYEE'S name.
--   * Changes only projects whose PI is not linked; a linked PI is never changed. Nothing is deleted.
--   * Ambiguous (more than one employee) or no match: the project is not changed and is listed at the end with
--     employees of a similar name, so the PI can be chosen in PMS → Projects → the project → Edit details
--     (the PI must have the PMS PI role in HRMS → User Controls).
-- Safe to run again. Run after a backup.
-- =============================================================================================

DROP TEMPORARY TABLE IF EXISTS tmp_pi_patterns;
DROP TEMPORARY TABLE IF EXISTS tmp_pi_hits;
DROP TEMPORARY TABLE IF EXISTS tmp_pi_first;
DROP TEMPORARY TABLE IF EXISTS tmp_pi_link;
DROP TEMPORARY TABLE IF EXISTS tmp_unlinked;

-- The PI names still not linked (as projects.pi_name).
CREATE TEMPORARY TABLE tmp_unlinked AS
  SELECT DISTINCT pi_name AS list_name FROM projects WHERE pi_user_id IS NULL AND pi_name IS NOT NULL AND TRIM(pi_name) <> '';

-- list_name: as projects.pi_name; pat: as users.name.
CREATE TEMPORARY TABLE tmp_pi_patterns AS
  SELECT p.pi_name AS list_name, 0 AS prio, u.name AS pat FROM projects p JOIN users u ON 1 = 0 WHERE 1 = 0;
INSERT INTO tmp_pi_patterns (list_name, prio, pat) VALUES
  ('Abhijit Das', 1, '%abhijit%das%'),
  ('Abhijit Das', 2, 'a% das%'),
  ('Anukul Nath', 1, '%anukul%nath%'),
  ('Anukul Nath', 2, 'a% nath%'),
  ('Bilal Habib', 1, '%bilal%habib%'),
  ('Bilal Habib', 2, 'b% habib%'),
  ('Bivash Pandav', 1, '%bivash%pandav%'),
  ('Bivash Pandav', 2, '%pandav%'),
  ('Gautam Hirak Talukdar', 1, '%gautam%hirak%talukdar%'),
  ('Gautam Hirak Talukdar', 2, '%talukdar%'),
  ('Gopi', 1, '%gopi%'),
  ('Gopi', 2, '%gopi%'),
  ('Jeyaraj Antony Johnson', 1, '%jeyaraj%antony%johnson%'),
  ('Jeyaraj Antony Johnson', 2, '%johnson%'),
  ('Krishnamurthy Ramesh', 1, '%krishnamurthy%ramesh%'),
  ('Krishnamurthy Ramesh', 2, 'k% ramesh%'),
  ('Lallian Puii Kawlni', 1, '%lallian%puii%kawlni%'),
  ('Lallian Puii Kawlni', 2, '%kawlni%'),
  ('Lallian Puii Kawlni', 3, '%lallian%'),
  ('Nehru Prabhakaran', 1, '%nehru%prabhakaran%'),
  ('Nehru Prabhakaran', 2, '%prabhakaran%'),
  ('Parag Nigam', 1, '%parag%nigam%'),
  ('Parag Nigam', 2, 'p% nigam%'),
  ('Ramani Suresh Kumar', 1, '%ramani%suresh%kumar%'),
  ('Ramani Suresh Kumar', 2, '%suresh kumar%'),
  ('Ramesh Chinnasamy', 1, '%ramesh%chinnasamy%'),
  ('Ramesh Chinnasamy', 2, '%chinnasamy%'),
  ('Ramesh Chinnasamy', 3, 'c% ramesh%'),
  ('Ramesh T', 1, '%ramesh%t%'),
  ('Ramesh T', 2, 't% ramesh%'),
  ('Ramesh T', 3, 'ramesh t%'),
  ('Ritesh Kumar Gautam', 1, '%ritesh%kumar%gautam%'),
  ('Ritesh Kumar Gautam', 2, 'r% gautam%'),
  ('Ruchi Badola', 1, '%ruchi%badola%'),
  ('Ruchi Badola', 2, '%badola%'),
  ('Salvador Lyngdoh', 1, '%salvador%lyngdoh%'),
  ('Salvador Lyngdoh', 2, '%lyngdoh%'),
  ('Samrat Mondol', 1, '%samrat%mondol%'),
  ('Samrat Mondol', 2, '%mondol%'),
  ('Sandeep Kumar Gupta', 1, '%sandeep%kumar%gupta%'),
  ('Sandeep Kumar Gupta', 2, 's% gupta%'),
  ('Sutiratha Dutta', 1, '%sutiratha%dutta%'),
  ('Sutiratha Dutta', 2, '%sut%dutta%'),
  ('Tanveer Ahamed', 1, '%tanveer%ahamed%'),
  ('Tanveer Ahamed', 2, 't% ahamed%'),
  ('Tapendra Saini', 1, '%tapendra%saini%'),
  ('Tapendra Saini', 2, '%tapendra%'),
  ('Vishnupriya Kolipakam', 1, '%vishnupriya%kolipakam%'),
  ('Vishnupriya Kolipakam', 2, '%kolipakam%'),
  ('Abhijit Das', 0, 'abhijit das'),
  ('Anukul Nath', 0, 'anukul nath'),
  ('Bilal Habib', 0, 'bilal habib'),
  ('Bivash Pandav', 0, 'bivash pandav'),
  ('Gautam Hirak Talukdar', 0, 'gautam hirak talukdar'),
  ('Gopi', 0, 'gopi'),
  ('Jeyaraj Antony Johnson', 0, 'jeyaraj antony johnson'),
  ('Krishnamurthy Ramesh', 0, 'krishnamurthy ramesh'),
  ('Lallian Puii Kawlni', 0, 'lallian puii kawlni'),
  ('Nehru Prabhakaran', 0, 'nehru prabhakaran'),
  ('Parag Nigam', 0, 'parag nigam'),
  ('Ramani Suresh Kumar', 0, 'ramani suresh kumar'),
  ('Ramesh Chinnasamy', 0, 'ramesh chinnasamy'),
  ('Ramesh T', 0, 'ramesh t'),
  ('Ritesh Kumar Gautam', 0, 'ritesh kumar gautam'),
  ('Ruchi Badola', 0, 'ruchi badola'),
  ('Salvador Lyngdoh', 0, 'salvador lyngdoh'),
  ('Samrat Mondol', 0, 'samrat mondol'),
  ('Sandeep Kumar Gupta', 0, 'sandeep kumar gupta'),
  ('Sutiratha Dutta', 0, 'sutiratha dutta'),
  ('Tanveer Ahamed', 0, 'tanveer ahamed'),
  ('Tapendra Saini', 0, 'tapendra saini'),
  ('Vishnupriya Kolipakam', 0, 'vishnupriya kolipakam');

-- Any other unlinked name: the same name (0) and the same words in order (1).
INSERT INTO tmp_pi_patterns (list_name, prio, pat)
  SELECT x.list_name, 0, LOWER(TRIM(x.list_name)) FROM tmp_unlinked x;
INSERT INTO tmp_pi_patterns (list_name, prio, pat)
  SELECT x.list_name, 1, CONCAT('%', REPLACE(LOWER(TRIM(x.list_name)), ' ', '%'), '%') FROM tmp_unlinked x;

CREATE TEMPORARY TABLE tmp_pi_hits AS
  SELECT p.list_name, p.prio, COUNT(DISTINCT u.id) AS n, MIN(u.id) AS user_id
    FROM tmp_pi_patterns p
    JOIN users u ON u.is_system = 0 AND LOWER(u.status) = 'active'
     AND TRIM(REPLACE(LOWER(u.name), '.', ' ')) LIKE p.pat
   GROUP BY p.list_name, p.prio;
CREATE TEMPORARY TABLE tmp_pi_first AS SELECT list_name, MIN(prio) AS prio FROM tmp_pi_hits GROUP BY list_name;
CREATE TEMPORARY TABLE tmp_pi_link AS
  SELECT h.list_name, h.n, IF(h.n = 1, h.user_id, NULL) AS user_id
    FROM tmp_pi_hits h JOIN tmp_pi_first f ON f.list_name = h.list_name AND f.prio = h.prio;

SELECT CONCAT('Projects whose PI is not linked: ', COUNT(*)) AS before_fix FROM projects WHERE pi_user_id IS NULL;

UPDATE projects p
  JOIN tmp_pi_link l ON l.list_name = p.pi_name AND l.user_id IS NOT NULL
  JOIN users u ON u.id = l.user_id
   SET p.pi_user_id = u.id, p.pi_name = u.name COLLATE utf8mb4_unicode_ci
 WHERE p.pi_user_id IS NULL;

SELECT CONCAT('Projects whose PI is not linked: ', COUNT(*)) AS after_fix FROM projects WHERE pi_user_id IS NULL;

-- 1. Check these: the PI name and the employee it was linked to now.
SELECT DISTINCT l.list_name AS pi_name, u.biometric_id, u.name AS linked_employee
  FROM tmp_pi_link l JOIN users u ON u.id = l.user_id ORDER BY l.list_name;

-- 2. Still not linked: choose the PI in the project form. Employees with a similar name are listed to help.
SELECT p.code, p.pi_name, IFNULL(l.n, 0) AS employees_matching,
       (SELECT GROUP_CONCAT(CONCAT(u.name, ' (', u.biometric_id, ')') ORDER BY u.name SEPARATOR '; ')
          FROM users u
         WHERE u.is_system = 0 AND LOWER(u.status) = 'active'
           AND LOWER(u.name) LIKE CONCAT('%', LOWER(SUBSTRING_INDEX(TRIM(p.pi_name), ' ', -1)), '%') COLLATE utf8mb4_unicode_ci) AS similar_employees
  FROM projects p LEFT JOIN tmp_pi_link l ON l.list_name = p.pi_name
 WHERE p.pi_user_id IS NULL ORDER BY p.pi_name, p.code;

DROP TEMPORARY TABLE tmp_pi_patterns;
DROP TEMPORARY TABLE tmp_pi_hits;
DROP TEMPORARY TABLE tmp_pi_first;
DROP TEMPORARY TABLE tmp_pi_link;
DROP TEMPORARY TABLE tmp_unlinked;
