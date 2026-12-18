import 'package:sqflite/sqflite.dart';

class MigrationV1 {
  static Future<void> createSchema(Database db) async {
    final batch = db.batch();

    // ==================== الأمان ====================
    batch.execute('''
      CREATE TABLE roles (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL UNIQUE,
        description TEXT
      )
    ''');

    batch.execute('''
      CREATE TABLE users (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        username TEXT NOT NULL UNIQUE,
        password_hash TEXT NOT NULL,
        salt TEXT NOT NULL,
        full_name TEXT NOT NULL,
        phone TEXT,
        role_id INTEGER NOT NULL REFERENCES roles(id),
        is_active INTEGER NOT NULL DEFAULT 1,
        created_at TEXT NOT NULL DEFAULT (datetime('now'))
      )
    ''');

    batch.execute('''
      CREATE TABLE permissions (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        code TEXT NOT NULL UNIQUE,
        description TEXT
      )
    ''');

    batch.execute('''
      CREATE TABLE role_permissions (
        role_id INTEGER NOT NULL REFERENCES roles(id) ON DELETE CASCADE,
        permission_id INTEGER NOT NULL REFERENCES permissions(id) ON DELETE CASCADE,
        PRIMARY KEY (role_id, permission_id)
      )
    ''');

    batch.execute('''
      CREATE TABLE audit_log (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id INTEGER REFERENCES users(id),
        action TEXT NOT NULL,
        entity TEXT,
        entity_id INTEGER,
        details TEXT,
        created_at TEXT NOT NULL DEFAULT (datetime('now'))
      )
    ''');

    // ==================== العملاء ====================
    batch.execute('''
      CREATE TABLE areas (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL UNIQUE
      )
    ''');

    batch.execute('''
      CREATE TABLE customers (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        code TEXT UNIQUE,
        name TEXT NOT NULL,
        phone TEXT,
        address TEXT,
        area_id INTEGER REFERENCES areas(id),
        opening_balance REAL NOT NULL DEFAULT 0,
        balance REAL NOT NULL DEFAULT 0,
        is_active INTEGER NOT NULL DEFAULT 1,
        created_at TEXT NOT NULL DEFAULT (datetime('now'))
      )
    ''');

    batch.execute('''
      CREATE TABLE customer_meters (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        customer_id INTEGER NOT NULL REFERENCES customers(id) ON DELETE CASCADE,
        meter_number TEXT UNIQUE,
        last_reading REAL NOT NULL DEFAULT 0,
        is_active INTEGER NOT NULL DEFAULT 1
      )
    ''');

    batch.execute('''
      CREATE TABLE meter_readings (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        meter_id INTEGER NOT NULL REFERENCES customer_meters(id),
        reading_date TEXT NOT NULL,
        previous_reading REAL,
        current_reading REAL NOT NULL,
        consumption REAL NOT NULL,
        invoice_id INTEGER,
        recorded_by INTEGER REFERENCES users(id)
      )
    ''');

    // ==================== الخدمات والأسعار ====================
    batch.execute('''
      CREATE TABLE service_types (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL UNIQUE,
        is_active INTEGER NOT NULL DEFAULT 1
      )
    ''');

    batch.execute('''
      CREATE TABLE price_list (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        service_type_id INTEGER REFERENCES service_types(id),
        area_id INTEGER REFERENCES areas(id),
        price_per_1000l REAL NOT NULL,
        effective_from TEXT NOT NULL,
        effective_to TEXT,
        created_by INTEGER REFERENCES users(id)
      )
    ''');

    // ==================== الفواتير ====================
    batch.execute('''
      CREATE TABLE invoices (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        invoice_number TEXT NOT NULL UNIQUE,
        customer_id INTEGER NOT NULL REFERENCES customers(id),
        area_id INTEGER REFERENCES areas(id),
        service_type_id INTEGER REFERENCES service_types(id),
        quantity_liters REAL NOT NULL,
        unit_price_per_1000l REAL NOT NULL,
        subtotal REAL NOT NULL,
        discount REAL NOT NULL DEFAULT 0,
        total REAL NOT NULL,
        paid_amount REAL NOT NULL DEFAULT 0,
        remaining REAL NOT NULL,
        status TEXT NOT NULL DEFAULT 'issued',
        issued_by INTEGER NOT NULL REFERENCES users(id),
        issue_date TEXT NOT NULL,
        due_date TEXT,
        notes TEXT,
        reversed_by_invoice_id INTEGER,
        created_at TEXT NOT NULL DEFAULT (datetime('now'))
      )
    ''');

    batch.execute('''
      CREATE TABLE invoice_items (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        invoice_id INTEGER NOT NULL REFERENCES invoices(id) ON DELETE CASCADE,
        description TEXT,
        quantity REAL,
        unit_price REAL,
        total REAL
      )
    ''');

    // ==================== الدفع ====================
    batch.execute('''
      CREATE TABLE payments (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        receipt_number TEXT UNIQUE,
        customer_id INTEGER NOT NULL REFERENCES customers(id),
        invoice_id INTEGER REFERENCES invoices(id),
        amount REAL NOT NULL,
        payment_method TEXT NOT NULL DEFAULT 'cash',
        payment_date TEXT NOT NULL,
        received_by INTEGER REFERENCES users(id),
        notes TEXT,
        status TEXT NOT NULL DEFAULT 'posted',
        created_at TEXT NOT NULL DEFAULT (datetime('now'))
      )
    ''');

    batch.execute('''
      CREATE TABLE invoice_payments (
        invoice_id INTEGER NOT NULL REFERENCES invoices(id),
        payment_id INTEGER NOT NULL REFERENCES payments(id),
        amount REAL NOT NULL,
        PRIMARY KEY (invoice_id, payment_id)
      )
    ''');

    // ==================== الموظفون ====================
    batch.execute('''
      CREATE TABLE employees (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id INTEGER REFERENCES users(id),
        code TEXT UNIQUE,
        full_name TEXT NOT NULL,
        phone TEXT,
        job_title TEXT,
        base_salary REAL NOT NULL DEFAULT 0,
        hire_date TEXT,
        is_active INTEGER NOT NULL DEFAULT 1,
        created_at TEXT NOT NULL DEFAULT (datetime('now'))
      )
    ''');

    batch.execute('''
      CREATE TABLE salaries (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        employee_id INTEGER NOT NULL REFERENCES employees(id),
        month TEXT NOT NULL,
        base_amount REAL NOT NULL,
        allowances REAL NOT NULL DEFAULT 0,
        deductions REAL NOT NULL DEFAULT 0,
        net_amount REAL NOT NULL,
        status TEXT NOT NULL DEFAULT 'pending',
        journal_entry_id INTEGER
      )
    ''');

    batch.execute('''
      CREATE TABLE salary_payments (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        salary_id INTEGER NOT NULL REFERENCES salaries(id),
        amount REAL NOT NULL,
        payment_date TEXT NOT NULL,
        paid_by INTEGER REFERENCES users(id),
        journal_entry_id INTEGER
      )
    ''');

    batch.execute('''
      CREATE TABLE advances (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        employee_id INTEGER NOT NULL REFERENCES employees(id),
        amount REAL NOT NULL,
        reason TEXT,
        issue_date TEXT NOT NULL,
        status TEXT NOT NULL DEFAULT 'open',
        journal_entry_id INTEGER
      )
    ''');

    batch.execute('''
      CREATE TABLE advance_payments (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        advance_id INTEGER NOT NULL REFERENCES advances(id),
        amount REAL NOT NULL,
        payment_date TEXT NOT NULL,
        received_by INTEGER REFERENCES users(id),
        journal_entry_id INTEGER
      )
    ''');

    batch.execute('''
      CREATE TABLE custodies (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        employee_id INTEGER NOT NULL REFERENCES employees(id),
        description TEXT NOT NULL,
        amount REAL NOT NULL,
        issue_date TEXT NOT NULL,
        status TEXT NOT NULL DEFAULT 'open'
      )
    ''');

    // ==================== الشريك والتوزيع ====================
    batch.execute('''
      CREATE TABLE partners (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        phone TEXT,
        share_note TEXT,
        is_active INTEGER NOT NULL DEFAULT 1
      )
    ''');

    batch.execute('''
      CREATE TABLE distribution_rules (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        service_type_id INTEGER REFERENCES service_types(id),
        area_id INTEGER REFERENCES areas(id),
        priority INTEGER NOT NULL DEFAULT 0,
        effective_from TEXT NOT NULL,
        effective_to TEXT,
        is_active INTEGER NOT NULL DEFAULT 1,
        created_by INTEGER REFERENCES users(id)
      )
    ''');

    batch.execute('''
      CREATE TABLE distribution_rule_items (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        rule_id INTEGER NOT NULL REFERENCES distribution_rules(id) ON DELETE CASCADE,
        beneficiary_type TEXT NOT NULL,
        beneficiary_id INTEGER NOT NULL,
        calculation_type TEXT NOT NULL,
        value REAL NOT NULL,
        priority INTEGER NOT NULL DEFAULT 0
      )
    ''');

    batch.execute('''
      CREATE TABLE invoice_allocations (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        invoice_id INTEGER NOT NULL REFERENCES invoices(id),
        rule_id INTEGER REFERENCES distribution_rules(id),
        rule_item_id INTEGER REFERENCES distribution_rule_items(id),
        beneficiary_type TEXT NOT NULL,
        beneficiary_id INTEGER NOT NULL,
        quantity_liters REAL NOT NULL,
        amount REAL NOT NULL,
        is_posted INTEGER NOT NULL DEFAULT 0,
        posted_at TEXT,
        journal_entry_id INTEGER,
        is_reversed INTEGER NOT NULL DEFAULT 0,
        reversed_by_entry_id INTEGER
      )
    ''');

    batch.execute('''
      CREATE TABLE employee_earnings (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        employee_id INTEGER NOT NULL REFERENCES employees(id),
        source_type TEXT NOT NULL,
        source_id INTEGER,
        earned_amount REAL NOT NULL,
        paid_amount REAL NOT NULL DEFAULT 0,
        remaining REAL NOT NULL,
        status TEXT NOT NULL DEFAULT 'open',
        created_at TEXT NOT NULL DEFAULT (datetime('now')),
        journal_entry_id INTEGER
      )
    ''');

    batch.execute('''
      CREATE TABLE partner_earnings (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        partner_id INTEGER NOT NULL REFERENCES partners(id),
        source_type TEXT NOT NULL,
        source_id INTEGER,
        earned_amount REAL NOT NULL,
        paid_amount REAL NOT NULL DEFAULT 0,
        remaining REAL NOT NULL,
        status TEXT NOT NULL DEFAULT 'open',
        created_at TEXT NOT NULL DEFAULT (datetime('now')),
        journal_entry_id INTEGER
      )
    ''');

    batch.execute('''
      CREATE TABLE operating_funds (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        fund_type TEXT NOT NULL,
        balance REAL NOT NULL DEFAULT 0,
        is_active INTEGER NOT NULL DEFAULT 1
      )
    ''');

    batch.execute('''
      CREATE TABLE fund_transactions (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        fund_id INTEGER NOT NULL REFERENCES operating_funds(id),
        tx_type TEXT NOT NULL,
        amount REAL NOT NULL,
        source_type TEXT,
        source_id INTEGER,
        balance_after REAL,
        journal_entry_id INTEGER,
        created_at TEXT NOT NULL DEFAULT (datetime('now'))
      )
    ''');

    batch.execute('''
      CREATE TABLE payouts (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        payout_number TEXT UNIQUE,
        beneficiary_type TEXT NOT NULL,
        beneficiary_id INTEGER NOT NULL,
        total_amount REAL NOT NULL,
        payout_date TEXT NOT NULL,
        paid_by INTEGER REFERENCES users(id),
        notes TEXT,
        status TEXT NOT NULL DEFAULT 'posted',
        journal_entry_id INTEGER
      )
    ''');

    batch.execute('''
      CREATE TABLE payout_items (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        payout_id INTEGER NOT NULL REFERENCES payouts(id) ON DELETE CASCADE,
        earning_type TEXT NOT NULL,
        earning_id INTEGER NOT NULL,
        amount REAL NOT NULL
      )
    ''');

    // ==================== المحاسبة ====================
    batch.execute('''
      CREATE TABLE chart_of_accounts (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        code TEXT NOT NULL UNIQUE,
        name TEXT NOT NULL,
        account_type TEXT NOT NULL,
        parent_id INTEGER REFERENCES chart_of_accounts(id),
        is_system INTEGER NOT NULL DEFAULT 0,
        is_active INTEGER NOT NULL DEFAULT 1
      )
    ''');

    batch.execute('''
      CREATE TABLE journal_entries (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        entry_number TEXT UNIQUE,
        entry_date TEXT NOT NULL,
        description TEXT,
        reference_type TEXT,
        reference_id INTEGER,
        user_id INTEGER REFERENCES users(id),
        is_posted INTEGER NOT NULL DEFAULT 1,
        posted_at TEXT,
        is_reversed INTEGER NOT NULL DEFAULT 0,
        reversed_by_entry_id INTEGER,
        created_at TEXT NOT NULL DEFAULT (datetime('now'))
      )
    ''');

    batch.execute('''
      CREATE TABLE journal_entry_lines (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        entry_id INTEGER NOT NULL REFERENCES journal_entries(id) ON DELETE CASCADE,
        account_id INTEGER NOT NULL REFERENCES chart_of_accounts(id),
        debit REAL NOT NULL DEFAULT 0,
        credit REAL NOT NULL DEFAULT 0,
        description TEXT,
        CHECK (debit >= 0 AND credit >= 0),
        CHECK (debit = 0 OR credit = 0)
      )
    ''');

    // ==================== المصروفات والإيرادات والصندوق ====================
    batch.execute('''
      CREATE TABLE expenses (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        expense_number TEXT UNIQUE,
        description TEXT NOT NULL,
        amount REAL NOT NULL,
        expense_date TEXT NOT NULL,
        account_id INTEGER REFERENCES chart_of_accounts(id),
        paid_from TEXT NOT NULL DEFAULT 'cash',
        created_by INTEGER REFERENCES users(id),
        journal_entry_id INTEGER,
        created_at TEXT NOT NULL DEFAULT (datetime('now'))
      )
    ''');

    batch.execute('''
      CREATE TABLE revenues (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        revenue_number TEXT UNIQUE,
        description TEXT NOT NULL,
        amount REAL NOT NULL,
        revenue_date TEXT NOT NULL,
        account_id INTEGER REFERENCES chart_of_accounts(id),
        received_in TEXT NOT NULL DEFAULT 'cash',
        created_by INTEGER REFERENCES users(id),
        journal_entry_id INTEGER,
        created_at TEXT NOT NULL DEFAULT (datetime('now'))
      )
    ''');

    batch.execute('''
      CREATE TABLE cashbox_transactions (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        tx_type TEXT NOT NULL,
        amount REAL NOT NULL,
        balance_after REAL,
        reference_type TEXT,
        reference_id INTEGER,
        journal_entry_id INTEGER,
        description TEXT,
        created_at TEXT NOT NULL DEFAULT (datetime('now'))
      )
    ''');

    // ==================== النظام ====================
    batch.execute('''
      CREATE TABLE app_settings (
        key TEXT PRIMARY KEY,
        value TEXT NOT NULL,
        updated_at TEXT NOT NULL DEFAULT (datetime('now'))
      )
    ''');

    batch.execute('''
      CREATE TABLE backup_log (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        file_path TEXT NOT NULL,
        size_bytes INTEGER,
        created_by INTEGER REFERENCES users(id),
        created_at TEXT NOT NULL DEFAULT (datetime('now'))
      )
    ''');

    // ==================== الفهارس ====================
    batch.execute('CREATE INDEX idx_users_role ON users(role_id)');
    batch.execute('CREATE INDEX idx_invoices_customer ON invoices(customer_id)');
    batch.execute('CREATE INDEX idx_invoices_status ON invoices(status)');
    batch.execute('CREATE INDEX idx_invoices_date ON invoices(issue_date)');
    batch.execute('CREATE INDEX idx_payments_customer ON payments(customer_id)');
    batch.execute('CREATE INDEX idx_payments_invoice ON payments(invoice_id)');
    batch.execute('CREATE INDEX idx_allocations_inv ON invoice_allocations(invoice_id)');
    batch.execute('CREATE INDEX idx_allocations_ben ON invoice_allocations(beneficiary_type, beneficiary_id)');
    batch.execute('CREATE INDEX idx_emp_earn_emp ON employee_earnings(employee_id, status)');
    batch.execute('CREATE INDEX idx_partner_earn ON partner_earnings(partner_id, status)');
    batch.execute('CREATE INDEX idx_fund_tx ON fund_transactions(fund_id)');
    batch.execute('CREATE INDEX idx_je_ref ON journal_entries(reference_type, reference_id)');
    batch.execute('CREATE INDEX idx_jel_account ON journal_entry_lines(account_id)');
    batch.execute('CREATE INDEX idx_jel_entry ON journal_entry_lines(entry_id)');
    batch.execute('CREATE INDEX idx_cash_tx_date ON cashbox_transactions(created_at)');

    await batch.commit(noResult: true);
  }
}