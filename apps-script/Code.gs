const SPREADSHEET_ID = '13_cQCpTBC2hO4iS1mDPnb4Q3id38KdAL';
const PREFIX = 'Alafiyah_';
const COLLECTIONS = ['products', 'patients', 'suppliers', 'invoices', 'cash', 'salesDraft'];

function doGet(e) {
  const action = (e && e.parameter && e.parameter.action) || 'load';
  if (action !== 'load') return respond_({ ok: false, error: 'Unknown action' }, e);
  try {
    const data = readDatabase_();
    return respond_({ ok: true, found: data !== null, data: data || null }, e);
  } catch (err) {
    return respond_({ ok: false, error: String(err) }, e);
  }
}

function doPost(e) {
  try {
    const p = (e && e.parameter) || {};
    if (p.action !== 'save' || !p.payload) throw new Error('Missing save payload');
    const data = JSON.parse(p.payload);
    if (!data || typeof data !== 'object' || !data.settings) throw new Error('Invalid database format');

    const lock = LockService.getScriptLock();
    lock.waitLock(20000);
    try {
      const ss = SpreadsheetApp.openById(SPREADSHEET_ID);
      writeObject_(ss, PREFIX + 'Settings', data.settings);
      writeObject_(ss, PREFIX + 'Meta', { version: data.version || 1, lastInvoice: data.lastInvoice || 0 });
      COLLECTIONS.forEach(name => {
        const rows = Array.isArray(data[name]) ? data[name] : [];
        writeCollection_(ss, PREFIX + name, rows);
      });
      SpreadsheetApp.flush();
    } finally {
      lock.releaseLock();
    }
    return respond_({ ok: true, saved: true, updatedAt: new Date().toISOString() }, e);
  } catch (err) {
    return respond_({ ok: false, error: String(err) }, e);
  }
}

function readDatabase_() {
  const ss = SpreadsheetApp.openById(SPREADSHEET_ID);
  const settingsSheet = ss.getSheetByName(PREFIX + 'Settings');
  if (!settingsSheet || !settingsSheet.getRange(2, 1).getValue()) return null;

  const data = {
    version: 1,
    settings: JSON.parse(settingsSheet.getRange(2, 1).getValue()),
    products: [],
    patients: [],
    suppliers: [],
    invoices: [],
    cash: [],
    salesDraft: [],
    lastInvoice: 0
  };

  const metaSheet = ss.getSheetByName(PREFIX + 'Meta');
  if (metaSheet && metaSheet.getLastRow() >= 2) {
    const meta = JSON.parse(metaSheet.getRange(2, 1).getValue() || '{}');
    data.version = meta.version || 1;
    data.lastInvoice = meta.lastInvoice || 0;
  }

  COLLECTIONS.forEach(name => {
    const sheet = ss.getSheetByName(PREFIX + name);
    if (!sheet || sheet.getLastRow() < 2) return;
    const values = sheet.getRange(2, 1, sheet.getLastRow() - 1, 1).getValues();
    data[name] = values.map(row => JSON.parse(row[0])).filter(Boolean);
  });
  return data;
}

function writeObject_(ss, name, value) {
  const sheet = ss.getSheetByName(name) || ss.insertSheet(name);
  sheet.clearContents();
  sheet.getRange(1, 1, 2, 1).setValues([['json'], [JSON.stringify(value || {})]]);
}

function writeCollection_(ss, name, records) {
  const sheet = ss.getSheetByName(name) || ss.insertSheet(name);
  sheet.clearContents();
  const values = [['record_json'], ...records.map(item => [JSON.stringify(item)])];
  sheet.getRange(1, 1, values.length, 1).setValues(values);
}

function respond_(obj, e) {
  const callback = e && e.parameter && e.parameter.callback;
  if (callback) {
    if (!/^[A-Za-z_$][0-9A-Za-z_$]*$/.test(callback)) {
      return ContentService.createTextOutput('Invalid callback').setMimeType(ContentService.MimeType.TEXT);
    }
    return ContentService.createTextOutput(callback + '(' + JSON.stringify(obj) + ');')
      .setMimeType(ContentService.MimeType.JAVASCRIPT);
  }
  return ContentService.createTextOutput(JSON.stringify(obj))
    .setMimeType(ContentService.MimeType.JSON);
}

// Run once from the Apps Script editor to verify access to the chosen spreadsheet.
function testSpreadsheetConnection() {
  const ss = SpreadsheetApp.openById(SPREADSHEET_ID);
  Logger.log('Connected to: ' + ss.getName());
}