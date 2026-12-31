/**
 * Manuals only: screenshots of every screen each role uses, for the user manuals (SOPs).
 * Runs in .github/workflows/manual-screenshots.yml against a throw-away portal with invented demo data
 * (scripts/security/seed.ts + scripts/manuals/demo_data.sql). Never against the live server.
 *     PLAYWRIGHT_CORE=/tmp/pw/node_modules/playwright-core/index.mjs OUT_DIR=/tmp/shots bun scripts/manuals/capture.ts
 * Writes OUT_DIR/<persona>/<nn>-<shot>.png and OUT_DIR/index.json (what each picture shows).
 */
import { mkdirSync, writeFileSync } from 'node:fs';
import type { Page } from 'playwright-core';

const BASE = (process.env.SECURITY_TEST_URL || 'http://127.0.0.1:3000').replace(/\/$/, '');
if (!/^http:\/\/(127\.0\.0\.1|localhost)(:\d+)?$/.test(BASE)) { console.error(`Refusing ${BASE}: local test server only.`); process.exit(2); }
const PASSWORD = process.env.SECURITY_TEST_PASSWORD || 'Test@12345';
const CHROME = process.env.CHROME_PATH || '/usr/bin/google-chrome';
const OUT = process.env.OUT_DIR || '/tmp/shots';

interface Shot {
  name: string;
  /** Path after the base, e.g. /hrms/leave. */
  url?: string;
  /** Click a button / tab / text after the page opens. */
  click?: Array<{ role?: 'button' | 'tab' | 'link'; name?: RegExp; text?: RegExp }>;
  /** Close an open dialog before the next shot (Escape). */
  close?: boolean;
  full?: boolean;
  note: string;
}
interface Persona { id: string; email: string; module?: 'hrms' | 'pms'; role?: string; shots: Shot[] }

const HRMS_USER_SHOTS: Shot[] = [
  { name: 'dashboard', url: '/hrms/dashboard', note: 'Dashboard' },
  { name: 'attendance', url: '/hrms/attendance', note: 'Attendance' },
  { name: 'manual-list', url: '/hrms/manual-attendance', note: 'Manual attendance list' },
  { name: 'manual-apply', url: '/hrms/manual-attendance', click: [{ role: 'button', name: /apply manual attendance/i }], close: true, note: 'Apply manual attendance form' },
  { name: 'od-list', url: '/hrms/outdoor-duty', note: 'Outdoor duty list' },
  { name: 'od-apply', url: '/hrms/outdoor-duty', click: [{ role: 'button', name: /apply od/i }], close: true, note: 'Apply OD form' },
  { name: 'leave-list', url: '/hrms/leave', note: 'Leave list' },
  { name: 'leave-apply', url: '/hrms/leave', click: [{ role: 'button', name: /apply leave/i }], close: true, note: 'Apply leave form' },
  { name: 'holidays', url: '/hrms/holidays', note: 'Holiday calendar' },
  { name: 'profile', url: '/hrms/profiles', note: 'My profile' },
];

const PERSONAS: Persona[] = [
  { id: 'common', email: 'admin@wii.gov.in', shots: [{ name: 'lobby', note: 'Lobby after signing in' }] },
  { id: 'hrms-user', email: 'staff@wii.gov.in', module: 'hrms', role: 'User', shots: HRMS_USER_SHOTS },
  { id: 'hrms-rm', email: 'rm@wii.gov.in', module: 'hrms', role: 'Reporting Manager', shots: [
    { name: 'dashboard', url: '/hrms/dashboard', note: 'Dashboard (Reporting Manager)' },
    { name: 'attendance', url: '/hrms/attendance', note: 'Team attendance' },
    { name: 'manual-list', url: '/hrms/manual-attendance', note: 'Manual attendance to approve' },
    { name: 'od-list', url: '/hrms/outdoor-duty', note: 'OD to approve' },
    { name: 'leave-list', url: '/hrms/leave', note: 'Leave to approve' },
    { name: 'profiles', url: '/hrms/profiles', note: 'Team profiles' },
  ] },
  { id: 'hrms-hod', email: 'hod@wii.gov.in', module: 'hrms', role: 'HoD', shots: [
    { name: 'dashboard', url: '/hrms/dashboard', note: 'Dashboard (HoD)' },
    { name: 'leave-list', url: '/hrms/leave', note: 'Leave forwarded to the HoD' },
    { name: 'manual-list', url: '/hrms/manual-attendance', note: 'Manual attendance (view)' },
    { name: 'attendance', url: '/hrms/attendance', note: 'Attendance of the employees under the HoD' },
    { name: 'profiles', url: '/hrms/profiles', note: 'Profiles' },
  ] },
  { id: 'hrms-admin', email: 'admin@wii.gov.in', module: 'hrms', role: 'Administrator', shots: [
    { name: 'dashboard', url: '/hrms/dashboard', note: 'Dashboard (Administrator)' },
    { name: 'attendance', url: '/hrms/attendance', note: 'Attendance of all employees' },
    { name: 'manual-list', url: '/hrms/manual-attendance', note: 'Manual attendance' },
    { name: 'od-list', url: '/hrms/outdoor-duty', note: 'Outdoor duty' },
    { name: 'leave-list', url: '/hrms/leave', note: 'Leave' },
    { name: 'leave-balance', url: '/hrms/leave-balance', note: 'Leave balance' },
    { name: 'leave-import', url: '/hrms/leave-balance', click: [{ role: 'button', name: /import leave/i }], close: true, note: 'Import leave quotas' },
    { name: 'holidays', url: '/hrms/holidays', note: 'Holiday calendar' },
    { name: 'holiday-add', url: '/hrms/holidays', click: [{ role: 'button', name: /add holiday/i }], close: true, note: 'Add holiday form' },
    { name: 'profiles', url: '/hrms/profiles', note: 'Employee profiles' },
    { name: 'employee-new', url: '/hrms/profiles', click: [{ role: 'button', name: /new employee/i }], close: true, note: 'New employee form' },
    { name: 'employee-import', url: '/hrms/profiles', click: [{ role: 'button', name: /import employees/i }], close: true, note: 'Import employees' },
    { name: 'user-controls', url: '/hrms/user-controls', note: 'User controls' },
    { name: 'role-matrix', url: '/hrms/user-controls', click: [{ text: /Amit Sharma/ }], close: true, note: 'Role matrix of an employee' },
    { name: 'mapping', url: '/hrms/employee-mapping', note: 'Employee mapping' },
    { name: 'master', url: '/hrms/master-settings', note: 'Master settings' },
    { name: 'reports', url: '/hrms/reports', note: 'Reports' },
    { name: 'report-add', url: '/hrms/reports', click: [{ role: 'button', name: /add schedule/i }], close: true, note: 'Add report schedule' },
  ] },
  { id: 'hrms-audit', email: 'audit@wii.gov.in', module: 'hrms', role: 'Auditor', shots: [
    { name: 'dashboard', url: '/hrms/dashboard', note: 'Dashboard (Auditor)' },
    { name: 'attendance', url: '/hrms/attendance', note: 'Attendance' },
    { name: 'leave-list', url: '/hrms/leave', note: 'Leave' },
    { name: 'leave-balance', url: '/hrms/leave-balance', note: 'Leave balance' },
    { name: 'profiles', url: '/hrms/profiles', note: 'Profiles' },
    { name: 'user-controls', url: '/hrms/user-controls', note: 'User controls (read only)' },
    { name: 'master', url: '/hrms/master-settings', note: 'Master settings (read only)' },
    { name: 'reports', url: '/hrms/reports', note: 'Reports' },
  ] },
  { id: 'hrms-lbm', email: 'balance@wii.gov.in', module: 'hrms', role: 'Leave Balance Manager', shots: [
    { name: 'leave-balance', url: '/hrms/leave-balance', note: 'Leave balance' },
    { name: 'leave-import', url: '/hrms/leave-balance', click: [{ role: 'button', name: /import leave/i }], close: true, note: 'Import leave quotas' },
  ] },
  { id: 'hrms-em', email: 'other@wii.gov.in', module: 'hrms', role: 'Employee Manager', shots: [
    { name: 'profiles', url: '/hrms/profiles', note: 'Employee profiles' },
    { name: 'employee-new', url: '/hrms/profiles', click: [{ role: 'button', name: /new employee/i }], close: true, note: 'New employee form' },
    { name: 'employee-import', url: '/hrms/profiles', click: [{ role: 'button', name: /import employees/i }], close: true, note: 'Import employees' },
  ] },
  { id: 'pms-admin', email: 'pmsadmin@wii.gov.in', module: 'pms', role: 'Administrator', shots: [
    { name: 'dashboard', url: '/pms/dashboard', note: 'PMS dashboard (Administrator)' },
    { name: 'projects', url: '/pms/projects', note: 'Projects' },
    { name: 'project-new', url: '/pms/projects', click: [{ role: 'button', name: /new project/i }], close: true, note: 'New project form' },
    { name: 'project-import', url: '/pms/projects', click: [{ role: 'button', name: /import projects/i }], close: true, note: 'Import projects' },
    { name: 'agencies', url: '/pms/projects', click: [{ text: /^Funding Agencies$/ }], note: 'Funding agencies' },
    { name: 'workspace-details', url: '/pms/projects', click: [{ text: /Long-term Monitoring of Tigers/ }], note: 'A project: details & documents' },
    { name: 'workspace-employees', url: '/pms/projects', click: [{ text: /Long-term Monitoring of Tigers/ }, { role: 'tab', name: /^Employees$/ }], note: 'A project: employees' },
    { name: 'workspace-funds', url: '/pms/projects', click: [{ text: /Long-term Monitoring of Tigers/ }, { role: 'tab', name: /^Funds$/ }], note: 'A project: funds' },
    { name: 'workspace-activities', url: '/pms/projects', click: [{ text: /Long-term Monitoring of Tigers/ }, { role: 'tab', name: /^Activities$/ }], note: 'A project: activities' },
    { name: 'employees', url: '/pms/employees', note: 'PMS employees' },
    { name: 'employee-new', url: '/pms/employees', click: [{ role: 'button', name: /new employee/i }], close: true, note: 'New PMS employee form' },
    { name: 'leave-list', url: '/pms/leave', note: 'PMS leave' },
    { name: 'attendance', url: '/pms/attendance', note: 'PMS attendance' },
    { name: 'master', url: '/pms/master-settings', note: 'PMS master settings' },
  ] },
  { id: 'pms-pi', email: 'rm2@wii.gov.in', module: 'pms', role: 'PI', shots: [
    { name: 'projects', url: '/pms/projects', note: 'My projects (PI)' },
    { name: 'workspace-details', url: '/pms/projects', click: [{ text: /Long-term Monitoring of Tigers/ }], note: 'A project: details & documents' },
    { name: 'workspace-employees', url: '/pms/projects', click: [{ text: /Long-term Monitoring of Tigers/ }, { role: 'tab', name: /^Employees$/ }], note: 'Project employees' },
    { name: 'add-employees', url: '/pms/projects', click: [{ text: /Long-term Monitoring of Tigers/ }, { role: 'tab', name: /^Employees$/ }, { role: 'button', name: /add employees/i }], close: true, note: 'Add employees to the project' },
    { name: 'workspace-funds', url: '/pms/projects', click: [{ text: /Long-term Monitoring of Tigers/ }, { role: 'tab', name: /^Funds$/ }], note: 'Project funds' },
    { name: 'fund-add', url: '/pms/projects', click: [{ text: /Long-term Monitoring of Tigers/ }, { role: 'tab', name: /^Funds$/ }, { role: 'button', name: /^Add$/ }], close: true, note: 'Add a budget head' },
    { name: 'workspace-activities', url: '/pms/projects', click: [{ text: /Long-term Monitoring of Tigers/ }, { role: 'tab', name: /^Activities$/ }], note: 'Project activities' },
    { name: 'activity-add', url: '/pms/projects', click: [{ text: /Long-term Monitoring of Tigers/ }, { role: 'tab', name: /^Activities$/ }, { role: 'button', name: /add activity/i }], close: true, note: 'Add an activity' },
    { name: 'details-edit', url: '/pms/projects', click: [{ text: /Long-term Monitoring of Tigers/ }, { role: 'button', name: /edit details/i }], close: true, note: 'Edit project details (PI)' },
  ] },
  { id: 'pms-rm', email: 'rm2@wii.gov.in', module: 'pms', role: 'Reporting Manager', shots: [
    { name: 'dashboard', url: '/pms/dashboard', note: 'PMS dashboard (Reporting Manager)' },
    { name: 'attendance', url: '/pms/attendance', note: 'Team attendance' },
    { name: 'manual-list', url: '/pms/manual-attendance', note: 'Manual attendance to approve' },
    { name: 'leave-list', url: '/pms/leave', note: 'Leave to approve' },
    { name: 'employees', url: '/pms/employees', note: 'Team profiles' },
  ] },
  { id: 'pms-user', email: 'ritika.demo@wii.gov.in', module: 'pms', role: 'User', shots: HRMS_USER_SHOTS.map((s) => ({ ...s, url: s.url?.replace('/hrms/', '/pms/').replace('/pms/profiles', '/pms/employees') })) },
  { id: 'pms-audit', email: 'audit@wii.gov.in', module: 'pms', role: 'Auditor', shots: [
    { name: 'dashboard', url: '/pms/dashboard', note: 'PMS dashboard (Auditor)' },
    { name: 'projects', url: '/pms/projects', note: 'Projects (read only)' },
    { name: 'employees', url: '/pms/employees', note: 'PMS employees' },
    { name: 'leave-balance', url: '/pms/leave-balance', note: 'Leave balance' },
    { name: 'master', url: '/pms/master-settings', note: 'PMS master settings (read only)' },
  ] },
  { id: 'pms-lbm', email: 'balance@wii.gov.in', module: 'pms', role: 'Leave Balance Manager', shots: [
    { name: 'leave-balance', url: '/pms/leave-balance', note: 'PMS leave balance' },
    { name: 'leave-import', url: '/pms/leave-balance', click: [{ role: 'button', name: /import leave/i }], close: true, note: 'Import leave quotas' },
  ] },
  { id: 'pms-em', email: 'other@wii.gov.in', module: 'pms', role: 'Employee Manager', shots: [
    { name: 'employees', url: '/pms/employees', note: 'PMS employees' },
    { name: 'employee-new', url: '/pms/employees', click: [{ role: 'button', name: /new employee/i }], close: true, note: 'New PMS employee form' },
    { name: 'employee-import', url: '/pms/employees', click: [{ role: 'button', name: /import employees/i }], close: true, note: 'Import PMS employees' },
  ] },
];

async function settle(page: Page, ms = 1200) {
  await page.waitForLoadState('networkidle', { timeout: 10000 }).catch(() => undefined);
  await page.waitForTimeout(ms);
}

async function signIn(page: Page, email: string) {
  await page.goto(`${BASE}/login`);
  await page.fill('input[placeholder="Enter your email address"]', email);
  await page.fill('input[placeholder="Enter your password"]', PASSWORD);
  await page.click('button[type="submit"]');
  await page.waitForFunction(() => !document.querySelector('input[placeholder="Enter your email address"]'), undefined, { timeout: 15000 });
}

async function main() {
  const { chromium } = await import(process.env.PLAYWRIGHT_CORE || 'playwright-core');
  const browser = await chromium.launch({ executablePath: CHROME, headless: true });
  const index: Array<Record<string, unknown>> = [];
  let problems = 0;

  // The sign-in page, once.
  {
    const ctx = await browser.newContext({ viewport: { width: 1440, height: 900 } });
    const page = await ctx.newPage();
    await page.goto(`${BASE}/login`); await settle(page);
    mkdirSync(`${OUT}/common`, { recursive: true });
    await page.screenshot({ path: `${OUT}/common/00-login.png` });
    index.push({ persona: 'common', file: 'common/00-login.png', note: 'Sign-in page' });
    await page.fill('input[placeholder="Enter your email address"]', 'staff@wii.gov.in');
    await page.fill('input[placeholder="Enter your password"]', 'wrong-password');
    await page.click('button[type="submit"]'); await settle(page, 1500);
    await page.screenshot({ path: `${OUT}/common/01-login-error.png` });
    index.push({ persona: 'common', file: 'common/01-login-error.png', note: 'Sign-in with a wrong password' });
    await ctx.close();
  }

  for (const persona of PERSONAS) {
    const ctx = await browser.newContext({ viewport: { width: 1440, height: 900 } });
    const page = await ctx.newPage();
    const errors: string[] = [];
    page.on('pageerror', (e) => errors.push(e.message));
    mkdirSync(`${OUT}/${persona.id}`, { recursive: true });
    try {
      await signIn(page, persona.email);
    } catch (e) {
      console.log(`FAIL  ${persona.id}: sign-in — ${(e as Error).message}`); problems += 1; await ctx.close(); continue;
    }
    if (persona.module && persona.role) {
      const r = await page.evaluate(async ({ module, role }) => {
        const post = (url: string, body: unknown) => fetch(url, { method: 'POST', headers: { 'Content-Type': 'application/json', Accept: 'application/json' }, body: JSON.stringify(body) });
        const a = await post('/api/access/module', { moduleId: module });
        const b = await post('/api/access/active-role', { moduleId: module, role });
        return `${a.status}/${b.status} ${b.status === 200 ? '' : await b.text()}`;
      }, { module: persona.module, role: persona.role });
      if (!r.startsWith('200/200')) { console.log(`FAIL  ${persona.id}: role ${persona.role} — ${r}`); problems += 1; }
      // Also switch in the page itself, the way a user does (the role menu under the name, top right).
      try {
        await page.goto(`${BASE}/${persona.module}`); await settle(page);
        const menu = page.getByRole('button', { name: /Open role menu/ }).first();
        const label = await menu.getAttribute('aria-label', { timeout: 8000 });
        if (!label?.includes(`, ${persona.role}.`)) {
          await menu.click({ timeout: 8000 });
          await page.getByRole('menuitemradio', { name: new RegExp(`^${persona.role}$`) }).first().click({ timeout: 8000 });
          await settle(page, 1200);
        }
        const now = await page.getByRole('button', { name: /Open role menu/ }).first().getAttribute('aria-label');
        console.log(`role  ${persona.id}: ${now}`);
        if (!now?.includes(`, ${persona.role}.`)) { console.log(`FAIL  ${persona.id}: role in the page is not ${persona.role}`); problems += 1; }
      } catch (e) {
        console.log(`FAIL  ${persona.id}: role menu — ${(e as Error).message.split('\n')[0]}`); problems += 1;
      }
    } else {
      await page.goto(`${BASE}/`); await settle(page);
    }
    let n = 1;
    for (const shot of persona.shots) {
      const file = `${persona.id}/${String(n).padStart(2, '0')}-${shot.name}.png`;
      n += 1;
      try {
        if (shot.url) { await page.goto(`${BASE}${shot.url}`); await settle(page); }
        for (const c of shot.click ?? []) {
          const target = c.text ? page.getByText(c.text).first() : page.getByRole(c.role ?? 'button', { name: c.name }).first();
          await target.click({ timeout: 8000 });
          await settle(page, 900);
        }
        await page.screenshot({ path: `${OUT}/${file}`, fullPage: shot.full ?? false });
        index.push({ persona: persona.id, file, note: shot.note, url: page.url().replace(BASE, '') });
        console.log(`ok    ${file}`);
        if (shot.close) { await page.keyboard.press('Escape'); await page.waitForTimeout(300); }
      } catch (e) {
        problems += 1;
        console.log(`FAIL  ${file} — ${(e as Error).message.split('\n').slice(0, 6).join(' / ')}`);
        await page.screenshot({ path: `${OUT}/${file.replace('.png', '-FAILED.png')}` }).catch(() => undefined);
      }
    }
    if (errors.length) console.log(`WARN  ${persona.id}: page errors — ${errors.slice(0, 3).join(' | ')}`);
    await ctx.close();
  }
  writeFileSync(`${OUT}/index.json`, JSON.stringify(index, null, 2));
  await browser.close();
  console.log(`${index.length} screenshots, ${problems} problem(s)`);
}

main().catch((e) => { console.error(e); process.exit(1); });
